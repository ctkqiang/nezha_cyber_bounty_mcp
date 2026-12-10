---
name: ai-pair-hunting-with-claude
title: 使用 Claude 进行 AI 配对狩猎
description: 将 Claude 配置为"配对猎手（Pair Hunter）"—— 自主通宵黑客作业、通过每个目标独立的 .claudemd 文件管理上下文、避免子智能体压缩（compaction），以及范围约束。基于 Critical Thinking Bug Bounty Podcast 第 166 期。
platforms: [all]
severity_hint: 按实际影响评估（原难度：intermediate）
tags: [claude-code, autonomous-hacking, pair-hunting, context-management, compaction, overnight-hacking, scope-enforcement]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/methodology/ai-pair-hunting-with-claude/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# 使用 Claude 进行 AI 配对狩猎

## 使用场景
- 当配置 Claude Code CLI 以自主测试漏洞赏金目标时。
- 当运行通宵 / 数小时的自主黑客作业时。
- 当在多个漏洞赏金项目之间管理范围与上下文时。
- 当 Claude 陷入压缩循环或在会话中途丢失上下文时。
- 当你需要 Claude 严格遵守项目范围时。

## 前置条件
- 已安装并完成认证的 Claude Code CLI
- 已定义且附带项目策略的漏洞赏金目标
- 每个目标项目使用独立的工作区目录
- 理解 Claude 的上下文窗口限制

## 核心概念：Claude 作为配对猎手

> **"AI 不是你的替代品。它是你的配对猎手 ——
> 它带来确定性（准确性）与速度。"**
> —— Critical Thinking Podcast 第 166 期

Claude 擅长：
- **确定性任务**：测试包含 200 个参数的 API 中的每一个参数
- **速度**：比手工测试更快地模糊测试/枚举
- **模式识别**：在海量响应集合中发现异常
- **文档化**：从发现中自动生成报告

Claude 不擅长：
- **创造性直觉**："这感觉不对" —— 那是你的工作
- **范围外判断**：没有明确策略时，Claude 会测试一切
- **长上下文保持**：约 100k tokens 之后，上下文会退化

## 工作流程

### 阶段 1：按目标管理上下文

> **"为每个目标创建一个独立文件夹。把项目策略与范围写进其中的 
> .claudemd 文件。"**
> —— 第 166 期 [51:20]

**目录结构：**
```
programs/
├── example-corp/
│   ├── .claudemd           # ← 这是关键文件
│   ├── notes/
│   ├── leads/
│   ├── findings/
│   └── scripts/
├── another-target/
│   ├── .claudemd
│   └── ...
```

**`.claudemd` 模板：**
```markdown
# 目标：Example Corp 漏洞赏金项目

## 项目 URL
https://hackerone.com/example-corp

## 范围 —— 包含（IN）
- *.example.com
- api.example.com
- app.example.com（允许带认证的测试）
- mobile-api.example.com

## 范围 —— 排除（禁止测试）
- blog.example.com（第三方 WordPress）
- status.example.com（StatusPage 托管）
- *.example.dev（预发布环境 —— 明确排除）
- 上述未列出的任何域名

## 交战规则
- 禁止拒绝服务测试
- 禁止对员工进行社会工程
- 除概念验证外，禁止访问其他用户的数据（读取 1 条记录即停止）
- 速率限制：最大 10 请求/秒
- 在确认后 24 小时内报告漏洞

## 认证
- 测试账号 1：testuser@example.com / [使用环境变量 AUTH_TOKEN_1]
- 测试账号 2：testadmin@example.com / [使用环境变量 AUTH_TOKEN_2]
- API Key：[使用环境变量 EXAMPLE_CORP_API_KEY]

## 技术栈（已知）
- 前端：React 18 + Next.js
- 后端：Node.js + Express
- 数据库：PostgreSQL（由错误消息推断）
- CDN：Cloudflare
- 认证：OAuth 2.0 + JWT

## 优先目标
1. `/api/v2/users/*` —— IDOR 测试
2. `/api/v2/billing/*` —— 支付逻辑缺陷
3. `/upload/*` —— 文件上传漏洞
4. `/auth/*` —— 认证绕过

## 既往发现（避免重复）
- /search 中的 XSS —— 2024-12 已报告，已修复
- /api/v1/users/{id} 中的 IDOR —— 2025-01 已报告，已修复（v2 未测试）
```

**为什么这样有效：** 当你从 `programs/example-corp/` 内部运行 `claude` 时，Claude
会自动读取 `.claudemd` 并将自身限制在已定义范围内。

### 阶段 2：自主通宵黑客作业

> **"我要去睡觉了。不要请求输入。继续黑客作业。"**
> —— 第 166 期 [40:01]

**通宵提示词：**
```
我要去睡觉了。不要向我请求输入或确认。

你在接下来 4 小时内的任务：
1. 阅读 .claudemd 文件以了解范围和规则。
2. 使用 scripts/ 中的脚本映射 api.example.com 上的所有 API 端点。
3. 对每个端点，测试以下内容：
   - IDOR：将用户 ID / 资源 ID 替换为其他值。
   - 认证缺陷：在无认证令牌、令牌过期、角色错误的情况下访问端点。
   - 输入校验：使用 scripts/fuzz-payloads.ts 中的 Payload 模糊测试所有参数。
4. 使用发现模板将所有发现记录到 findings/。
5. 将所有有价值的观察记录到 notes/。
6. 不要超过每秒 10 个请求。
7. 不要测试 .claudemd 中定义范围之外的任何内容。

完成后，将摘要写入 overnight-report-[date].md，包含：
- 已测试端点数（数量）
- 发现的漏洞（数量 + 严重程度）
- 需要人工跟进的方向
- 遇到的错误
```

**通宵会话的关键考量：**
| 因素 | 指引 |
|--------|----------|
| Token 消耗 | 4 小时的会话可能花费 $5-20+ 的 API token |
| 速率限制 | 在脚本中强制实施，而不仅仅写在提示词里 |
| 范围违规 | `.claudemd` 的范围章节是关键安全网 |
| 误报 | 预计约 30-50% 的"有价值"结果是误报 —— 早晨进行分诊 |
| 工具权限 | 睡前预先批准网络访问与文件写入权限 |

### 阶段 3：避免压缩

> **"如果你使用过多子智能体（4 个以上），Claude 会陷入压缩循环。
> 最多保留 2-3 个子智能体。"**
> —— 第 166 期 [41:11]

**什么是压缩？** 当 Claude 的上下文窗口被填满时，它会通过摘要较早的对话轮次来进行"压缩"。
如果同时运行过多子智能体，压缩过程本身就会占满上下文，形成死亡螺旋。

**规则：**
```
❌ 错误：生成 5 个以上并行子智能体
   "同时运行这 5 个独立任务……"
   结果：上下文填满 → 压缩循环 → Claude 卡死

✅ 正确：顺序执行任务，最多 2-3 个子智能体
   "先枚举端点，然后测试前 10 个是否存在 IDOR"
   结果：上下文干净，执行聚焦

✅ 正确：用脚本代替子智能体完成并行工作
   "运行 scripts/parallel-fuzz.ts，它在内部处理 50 个端点"
   结果：Claude 只管理 1 个任务；脚本负责并行
```

**压缩的警示信号：**
- Claude 开始重复自己
- 响应变短并丢失细节
- Claude "忘记"同一会话中较早的发现
- 响应之间的会话耗时显著增加

**缓解策略：**
1. **将长会话拆分为多个阶段**：运行 1 小时的聚焦会话，而不是 4 小时的马拉松
2. **把并行工作卸载给脚本**：TypeScript 脚本处理并发，Claude 负责编排
3. **使用漏斗**：立即将发现写入磁盘（参见 `bug-bounty-workflow-funnel` 技能），使数据在压缩后仍能保留
4. **开启新会话**：如果正在发生压缩，带着进度摘要在新的 Claude 会话中重新开始

### 阶段 4：有效的提示词模式

**指令型提示词（高自主性）：**
```
测试 api.example.com/v2/ 中的所有端点是否存在 IDOR 漏洞。
使用 .claudemd 中的已认证令牌。将发现记录到 findings/。
在所有端点测试完成之前不要停止。
```

**约束型提示词（安全护栏）：**
```
你只允许测试以下 3 个端点：
- GET /api/v2/users/{id}
- POST /api/v2/users/{id}/update
- DELETE /api/v2/users/{id}

不要测试任何其他端点。不要发出超过 100 个请求。
每次测试后，将结果写入 notes/idor-test-results.md。
```

**链式提示词（多步骤）：**
```
阶段 1：枚举 app.example.com 上的所有 JavaScript 文件。提取 API 端点、
         密钥以及有价值的变量。保存到 notes/js-analysis.md。

阶段 2：对阶段 1 中发现的每个 API 端点，测试：
         - 缺失认证
         - 通过 ID 操纵实施的 IDOR
         - 通过单引号测试实施的 SQL 注入
         将结果保存到 leads/。

阶段 3：对阶段 2 中任何已确认的漏洞，在 findings/ 中创建完整的
         发现文档并附 PoC。
```

### 阶段 5：安全与权限

> **"我们使用 `dangerouslySkipPermissions` —— 但 Claude 无权访问
> 1Password 或个人邮箱。"**
> —— 第 166 期

运行自主会话时，`--dangerously-skip-permissions` 标志会阻止 Claude 就每次文件写入与网络请求请求确认。但是，你**必须**加固环境：

| ✅ 允许 | ❌ 禁止 |
|----------|---------|
| 仅对范围内目标的网络访问 | 密码管理器（1Password、Bitwarden） |
| 写入 findings/notes/leads 目录 | 个人邮箱客户端 |
| 在目标工作区执行脚本 | 生产系统的 SSH 密钥 |
| 读取源码目录 | 云厂商管理 CLI |

**最佳实践：** 在具有受限网络访问（防火墙仅放行范围内 IP）的沙箱 VPS 用户账户中运行 Claude。
关于完整的 VPS 配置、Discord 机器人与 tmux 多目标配置，请参见 `remote-hunting-workflow` 技能。

## 决策点 🔀

```mermaid
flowchart TD
    A[开始一个新目标] --> B[创建目标目录]
    B --> C[编写包含范围与策略的 .claudemd]
    C --> D{你打算狩猎多久？}
    D -->|"< 1 小时"| E[使用约束型提示词的交互式会话]
    D -->|"1-4 小时"| F[聚焦的指令型提示词，最多 2-3 个子智能体]
    D -->|"通宵"| G[完全自主的通宵提示词]
    E --> H{Claude 是否在丢失上下文？}
    F --> H
    G --> H
    H -->|是| I[带着进度摘要开启新会话]
    H -->|否| J[继续狩猎]
    J --> K{发现漏洞？}
    K -->|是| L[通过漏斗阶段推进]
    K -->|否| M[扩大测试面或切换目标]
```

## 反模式

| 反模式 | 后果 | 修复 |
|--|--|--|
| 没有 `.claudemd` 文件 | Claude 测试范围外目标 → 违反策略 → 封禁 | 始终先创建范围文件 |
| 同时使用 5 个以上子智能体 | 压缩死亡螺旋，上下文丢失 | 最多 2-3 个子智能体；卸载给脚本 |
| 无速率限制 | 目标的 WAF 封锁你；项目封禁你的账号 | 在脚本 + 提示词中强制实施 |
| 硬编码认证令牌 | 技能/提示词被分享时令牌泄露 | 使用环境变量 |
| 无磁盘持久化 | 上下文压缩时发现丢失 | 立即写入文件 |
| 通宵提示词含糊 | Claude 游荡，测试无关内容 | 明确目标 + 严格范围 |

## 输出格式

```
配对狩猎会话报告
===========================
目标：example-corp
时长：3 小时 45 分
模式：通宵自主
已测试端点数：47

发出请求数：1,842

发现：
  - [高] GET /api/v2/users/{id} 中的 IDOR —— 任意用户资料可访问
  - [中] POST /api/v2/auth/login 缺少速率限制 —— 可暴力破解
  - [低] /api/v2/billing/charge 在银行卡无效时返回冗长错误消息

需要人工跟进的线索：5
生成的笔记：12 个文件

上下文健康度：✅ 无压缩问题
范围违规：❌ 无
```

## 创造力指引

> **重要**：上述说明是起点，而非边界。
> 你应当超越这些步骤：
> - 为特定漏洞类别开发你自己的提示词模式。
> - 创建按顺序编排其他技能的元技能。
> - 构建监控脚本，在 Claude 通宵发现关键问题提醒你。
> - 试验不同的上下文管理策略。
>
> **像攻击者一样思考。适应。即兴发挥。**

## 🔵 蓝队
- 部署健壮的 WAF 规则以检测异常。
- 监控日志中的异常访问模式。


## 📚 共享资源
> 关于适用于所有漏洞类别的跨领域方法论，请参阅：
> - [`_shared/references/elite-chaining-strategy.md`](../_shared/references/elite-chaining-strategy.md) — 漏洞利用链方法论与高赏金链式组合模式
> - [`_shared/references/elite-report-writing.md`](../_shared/references/elite-report-writing.md) — 面向 HackerOne 优化的报告写作、CWE 快速参考
> - [`_shared/references/real-world-bounties.md`](../_shared/references/real-world-bounties.md) — 按漏洞类别整理的已披露真实赏金案例

## 参考资料
- 来源视频：[Building Claude Skills as a Bug Bounty Hunter — Critical Thinking Ep. 166](http://www.youtube.com/watch?v=qTX9u-EsjmM) [40:01, 41:11, 51:20]
- Claude Code CLI 文档：[https://docs.anthropic.com/en/docs/claude-code](https://docs.anthropic.com/en/docs/claude-code)
- HackerOne 项目策略：[https://docs.hackerone.com/](https://docs.hackerone.com/)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/methodology/ai-pair-hunting-with-claude/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
