---
name: claude-skills-for-bug-bounty
title: 为漏洞赏金狩猎构建 Claude 技能
description: 构建生产级的 Claude Code CLI 技能，包含回退架构、TypeScript 实现与创造力指令。基于 Critical Thinking Bug Bounty Podcast 第 166 期——“Building Claude Skills as a Bug Bounty Hunter”。
platforms: [all]
severity_hint: 按实际影响评估（原难度：intermediate）
tags: [claude-code, claude-skills, ai-hunting, bug-bounty-methodology, llm-tools, automation, pair-hunting]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/methodology/claude-skills-for-bug-bounty/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# 为漏洞赏金狩猎构建 Claude 技能

## 使用场景
- 在漏洞赏金工作流中首次配置 Claude Code CLI 时。
- 在创建自定义技能以将外部工具（Kaido、Burp、Nuclei）与 Claude 集成时。
- 在定义 Claude 将消费以执行自主安全测试的技能文件时。
- 在优化现有技能定义以提升智能体表现、减少幻觉时。

## 前置条件
- 已安装并完成认证的 Claude Code CLI（终端中可使用 `claude` 命令）
- 已安装 Node.js / TypeScript 工具链（Node 18+、`npx tsx`）
- 基本熟悉 Claude 的 `.claudemd` 文件格式与技能目录结构
- 由漏洞赏金项目（HackerOne / Bugcrowd / Intigriti）定义的目标范围

## 核心概念：技能 ≠ 训练

> **“你并不是在训练 Claude。你是在为 Claude 提供上下文、提示词和技能。”**
> — Critical Thinking Podcast, Ep. 166 [09:40]

| 术语 | 含义 |
|------|---------|
| **上下文（Context）** | 背景信息：目标范围、项目政策、认证令牌 |
| **提示词（Prompts）** | 针对某项任务的具体指令：“在 `/api/v2/users` 中寻找 IDOR” |
| **技能（Skills）** | 可复用的指令集 + 脚本，教会 Claude 如何使用外部工具或执行某种方法论 |

技能赋予 Claude 它原生并不具备的“能力”——访问你的 VPS、私有 API、代理以及自定义工具链。

## 工作流程

### 阶段 1：技能文件结构

每个技能都位于一个目录中，包含一个 `SKILL.md` 文件以及可选的辅助脚本：

```
skills/
└── kaido-proxy/
    ├── SKILL.md          # Instructions Claude reads
    ├── scripts/
    │   ├── intercept.ts  # TypeScript helper Claude can execute
    │   └── replay.ts     # Request replay utility
    └── references/
        └── kaido-api.md  # API documentation for Kaido endpoints
```

**SKILL.md 结构剖析：**
```yaml
---
name: kaido-proxy-interaction
description: >
  Intercept, modify, and replay HTTP requests through Kaido proxy.
  Use this skill when testing authenticated endpoints or fuzzing parameters.
tools: [kaido, burp-suite]
---
```

正文包含 Claude 遵循的分步指令。要具体——Claude 会按字面执行。

### 阶段 2：回退架构（关键）

> **“一个好的技能要有回退。先试方法 A，失败就试方法 B，
> 然后再回退到原始 API 调用。”** 
> — 第 166 期 [14:44]

每个技能都必须实现 3 层回退：

```typescript
// scripts/interact-with-target.ts
// 第 1 层：首选方法（最快、最可靠）
async function primaryMethod(target: string): Promise<Result> {
  try {
    // 使用专用 CLI 工具
    const output = await execCommand(`kaido intercept --target ${target} --format json`);
    return parseKaidoOutput(output);
  } catch {
    console.warn("[FALLBACK] Primary method failed, trying secondary...");
    return secondaryMethod(target);
  }
}

// 第 2 层：灵活的替代方案
async function secondaryMethod(target: string): Promise<Result> {
  try {
    // 使用带代理设置的 curl
    const output = await execCommand(
      `curl -x http://127.0.0.1:8080 -sk "${target}" -D -`
    );
    return parseRawHTTP(output);
  } catch {
    console.warn("[FALLBACK] Secondary method failed, trying API...");
    return apiMethod(target);
  }
}

// 第 3 层：直接 API 调用（只要服务在运行就总能奏效）
async function apiMethod(target: string): Promise<Result> {
  const response = await fetch("http://127.0.0.1:8080/api/v1/intercept", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ url: target }),
  });
  if (!response.ok) throw new Error(`API failed: ${response.status}`);
  return response.json();
}
```

**为什么这很重要：** 网络状况会变化，工具会崩溃，API 会更新。没有回退的技能
在某一种方法失效时会让 Claude 完全停摆。

### 阶段 3：用 TypeScript 编写技能

> **“Claude 非常擅长编写 TypeScript。用 .ts 来写你的技能。”**
> — 第 166 期 [34:03]

**为什么选择 TypeScript 而非 Python/Bash：**
| 因素 | TypeScript | Python | Bash |
|--------|-----------|--------|------|
| Claude 生成准确度 | ⭐⭐⭐⭐⭐ | ⭐⭐⭐⭐ | ⭐⭐⭐ |
| 类型安全（捕获错误） | ✅ 完整 | ⚠️ 可选 | ❌ 无 |
| 异步 I/O（HTTP 请求） | 原生 | 需要 asyncio | 脆弱 |
| 执行方式 | `npx tsx script.ts` | `python script.py` | `bash script.sh` |

**最小的 TypeScript 技能运行器：**
```typescript
#!/usr/bin/env npx tsx
// scripts/fuzz-endpoint.ts

import { execSync } from "child_process";

interface FuzzResult {
  statusCode: number;
  payloadUsed: string;
  responseLength: number;
  interesting: boolean;
}

const PAYLOADS = [
  "{{constructor.constructor('return this')()}}",
  "${7*7}",
  "' OR 1=1--",
  "../../../etc/passwd",
  "%0d%0aInjected-Header: true",
];

async function fuzzParameter(baseUrl: string, paramName: string): Promise<FuzzResult[]> {
  const results: FuzzResult[] = [];

  for (const payload of PAYLOADS) {
    const url = new URL(baseUrl);
    url.searchParams.set(paramName, payload);

    try {
      const response = await fetch(url.toString(), {
        redirect: "manual",
        headers: { "User-Agent": "Mozilla/5.0 (compatible; BugBountyBot/1.0)" },
      });

      const body = await response.text();
      results.push({
        statusCode: response.status,
        payloadUsed: payload,
        responseLength: body.length,
        interesting: response.status !== 403 && body.length > 100,
      });
    } catch (error) {
      console.error(`Payload failed: ${payload} — ${error}`);
    }
  }

  return results;
}

// 入口点
const [baseUrl, paramName] = process.argv.slice(2);
if (!baseUrl || !paramName) {
  console.error("Usage: npx tsx fuzz-endpoint.ts <baseUrl> <paramName>");
  process.exit(1);
}

fuzzParameter(baseUrl, paramName).then((results) => {
  const interesting = results.filter((r) => r.interesting);
  console.log(JSON.stringify({ total: results.length, interesting }, null, 2));
});
```

### 阶段 4：创造力指令（切勿跳过）

> **“一定要告诉技能：不要局限于这些指令。
> 用你的创造力去发现新的漏洞。”**
> — 第 166 期 [27:18]

在每个 `SKILL.md` 的末尾，加入以下区块：

```markdown
## 创造力指令

> **重要**：上述指令只是起点，而非边界。
> 你应当超越这些步骤。运用你的推理能力去：
> - 识别未明确提及的相关攻击面。
> - 将发现与其他漏洞串联（SSRF → IDOR → RCE）。
> - 根据观察到的应用行为修改 Payload。
> - 测试边界情况：空字符串、负数、unicode、空字节、超长输入。
> - 如果范围允许，尝试认证绕过。
>
> **像攻击者一样思考。适应。即兴发挥。**
```

这可以防止 Claude 在完成脚本化步骤之后就停下来。

## 决策点 🔀

```mermaid
flowchart TD
    A[Need to integrate external tool?] --> B{Does a skill exist?}
    B -->|Yes| C[Review & update existing SKILL.md]
    B -->|No| D[Create new skill directory]
    D --> E[Write SKILL.md with instructions]
    E --> F[Implement TypeScript helpers in scripts/]
    F --> G[Add 3-tier fallback architecture]
    G --> H[Add creativity directive]
    H --> I[Test skill with Claude on safe target]
    I --> J{Claude completes task?}
    J -->|Yes| K[Commit skill to repository]
    J -->|No| L[Debug: Check logs, refine instructions, add examples]
    L --> E
```

## 应避免的反模式

| 反模式 | 为何失败 | 修复方式 |
|--|--|--|
| 仅用自然语言编写技能 | Claude 没有可执行的东西可运行；只能依赖可能产生幻觉的内部知识 | 将指令与 TypeScript 脚本配对 |
| 脚本中没有回退 | 一个损坏的依赖就会杀死整个工作流 | 实现 3 层回退 |
| 指令约束过度 | Claude 在第 5 步就停下，即使还有更多可探索的内容 | 添加创造力指令 |
| 用 Python 脚本处理 HTTP 逻辑 | 幻觉率更高；异步处理更差 | 使用 TypeScript |
| 在技能文件中硬编码凭据 | 安全风险；技能可能被提交到公开仓库 | 使用环境变量 |
| 单体式 SKILL.md（>500 行） | 浪费 Claude 上下文窗口；处理更慢 | 拆分为聚焦、可组合的技能 |

## 输出格式

```
技能创建报告
=====================
技能名称：kaido-proxy-interaction
目录：skills/kaido-proxy/
已创建文件：
  - SKILL.md（42 行 — 指令）
  - scripts/intercept.ts（85 行 — 主方法与回退）
  - scripts/replay.ts（60 行 — 请求重放器）
  - references/kaido-api.md（API 文档）

回退层级：
  1. kaido CLI → 2. 通过代理的 curl → 3. 直接 REST API

创造力指令：✅ 已包含
测试结果：Claude 成功拦截了 3 个请求，并识别出
             1 个存在反射输入的参数。
```

## 创造力指令

> **重要**：上述指令只是起点，而非边界。
> 你应当超越这些步骤。运用你的推理能力去：
> - 为你的漏洞赏金武库中的任何工具创建技能，而不仅是已列出的那些。
> - 构建按顺序编排多个工具的组合技能。
> - 设计能根据发现自动生成报告的技能。
> - 发明全新的技能模式——不存在固定模板。
>
> **像攻击者一样思考。适应。即兴发挥。**

## 🔵 蓝队
- 部署健壮的 WAF 规则以检测异常。
- 监控日志中的异常访问模式。

## 🛡️ 修复与缓解策略
- **输入校验：** 对所有输入进行净化与严格的类型检查。
- **最小权限：** 约束组件的执行边界。


## 📚 共享资源
> 关于适用于所有漏洞类别的跨领域方法论，请参阅：
> - [`_shared/references/elite-chaining-strategy.md`](../_shared/references/elite-chaining-strategy.md) — 漏洞利用链方法论与高赏金链式组合模式
> - [`_shared/references/elite-report-writing.md`](../_shared/references/elite-report-writing.md) — 面向 HackerOne 优化的报告写作、CWE 快速参考
> - [`_shared/references/real-world-bounties.md`](../_shared/references/real-world-bounties.md) — 按漏洞类别整理的已披露真实赏金案例

## 参考资料
- 源视频：[Building Claude Skills as a Bug Bounty Hunter — Critical Thinking Ep. 166](http://www.youtube.com/watch?v=qTX9u-EsjmM)
- Claude Code CLI 文档：[https://docs.anthropic.com/en/docs/claude-code](https://docs.anthropic.com/en/docs/claude-code)
- Anthropic 技能文档：[https://docs.anthropic.com/en/docs/claude-code/skills](https://docs.anthropic.com/en/docs/claude-code/skills)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/methodology/claude-skills-for-bug-bounty/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
