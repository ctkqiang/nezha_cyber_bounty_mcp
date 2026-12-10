---
name: ai-report-writing-guardrails
title: AI 报告写作护栏
description: 防止常见的 AI 报告陷阱 —— 漏洞混合、夸大的威胁模型与通用化语言。用你过去最好的报告训练 Claude，产出简洁、技术化的提交材料。基于 Critical Thinking Bug Bounty Podcast 第 166 集。
platforms: [all]
severity_hint: 按实际影响评估（原难度：intermediate）
tags: [report-writing, ai-reports, bug-bounty-reports, threat-modeling, quality-control, hackerone, bugcrowd]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/methodology/ai-report-writing-guardrails/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# AI 报告写作护栏

## 使用场景
- 当使用 Claude 或任何 LLM 起草漏洞赏金漏洞报告时。
- 在提交给 HackerOne/Bugcrowd 之前审查 AI 生成的报告时。
- 当 AI 报告因质量问题被标记为 N/A、信息性或重复时。
- 当教会 Claude 你的个人写作风格以产出更好的报告时。

## 前置条件
- 3-5 份你过去最好的漏洞赏金报告（快速通过分诊且赏金丰厚的那种）
- 已为目标项目配置好的 Claude Code CLI
- 理解 CVSS 4.0 评分

## 核心问题：AI 报告会让你被封禁

> **"AI 会把 2-3 个独立漏洞混进一份报告。项目经理非常讨厌这一点。
> 而且威胁建模很薄弱 —— 它把付费墙绕过称为'完整的安全退化'。"**
> — Critical Thinking Podcast, Ep. 166

### AI 报告的三大致命罪状

| 罪状 | 会发生什么 | 示例 |
|-----|-------------|---------|
| **Bug Blending（漏洞混合）** | AI 把 2-3 个独立漏洞混进 1 份报告 | "在仪表盘发现 XSS、CSRF 和 IDOR" → 应为 3 份独立报告 |
| **Inflated Threat Model（夸大的威胁模型）** | AI 夸大影响，超出技术现实 | 付费墙绕过 → "所有金融系统的完整安全退化" |
| **AI Voice Detection（AI 语气检测）** | 分诊团队识别出 LLM 语言并降级 | "It's worth noting"、"This vulnerability poses a significant risk"、"Certainly" |

**结果：** 报告被标为 N/A，你的声誉分数下降，可能被警告或封禁。

## 工作流程

### 阶段 1：漏洞混合检查

在提交任何 AI 报告之前，应用 **One Bug = One Report（一个漏洞 = 一份报告）** 规则：

```markdown
## 漏洞混合检查清单
对每份 AI 生成的报告，询问：

1. 描述了多少条不同的攻击流？
   - 如果 > 1 → 拆分为独立报告
   
2. 每个 CWE 是否映射到同一根因？
   - 不同 CWE = 不同报告（CWE-79 XSS ≠ CWE-352 CSRF）
   
3. 每个发现能否被独立复现？
   - 能 → 独立报告
   - 若为链式（A 使能 B）→ 一份报告并清晰说明链条

4. 删除包含 "Additionally"、"Furthermore"、"Moreover" 且
   引入不同漏洞类别的句子
```

**修改前（AI 输出 —— 漏洞混合）：**
```
## 漏洞报告：用户仪表盘中的多个安全问题

位于 /dashboard 的用户仪表盘通过 bio 字段存在存储型 XSS
漏洞。此外，同一端点易受 CSRF 攻击，因为缺少
反 CSRF 令牌。而且，API 端点 /api/v2/users/{id}
存在 IDOR 漏洞……
```

**修改后（已修正 —— 每份报告一个漏洞）：**
```
## 报告 1：/dashboard Bio 字段中的存储型 XSS 可导致会话劫持
[仅 XSS 详情 —— CWE-79]

## 报告 2：/dashboard/settings 上的 CSRF 可导致资料接管
[仅 CSRF 详情 —— CWE-352]

## 报告 3：/api/v2/users/{id} 中的 IDOR 暴露所有用户记录
[仅 IDOR 详情 —— CWE-639]
```

### 阶段 2：威胁模型现实检查

AI 倾向于夸大影响。用以下过滤器检查每一份 AI 报告：

```markdown
## 威胁模型验证清单

1. ❓ "攻击者究竟能窃取/修改/破坏什么？"
   - ❌ "完整的安全退化" → 毫无意义
   - ✅ "无需认证即可读取 420 万个用户邮箱地址" → 具体

2. ❓ "攻击者需要什么前置条件？"
   - ❌ 假设零前置条件 → 不现实
   - ✅ "需要已认证的低权限账户" → 诚实

3. ❓ "CVSS 分数是否站得住脚？"
   - 测试：你会向安全工程师论证这个分数吗？
   - 常见的 AI 夸大：把外观性问题评为高危（7.0+）
   
4. ❓ "'影响'章节是否至少包含一个真实数字？"
   - ❌ "影响许多用户" → 无用
   - ✅ "影响该端点上的 12,847 个活跃账户" → 可信

5. ❓ "修复建议是通用的还是具体的？"
   - ❌ "实施正确的输入校验" → 什么也没说明
   - ✅ "在 UserController.js 第 42 行添加参数化查询" → 可操作
```

**AI 输出（夸大）：**
```
影响：该漏洞构成重大安全风险，
可能导致应用及其底层基础设施
被完全攻陷。
```

**修正后（现实）：**
```
影响：未认证攻击者可通过递增用户 ID 参数
读取任意注册用户的邮箱、姓名和电话号码。
已在 5 个 ID 上测试 —— 均返回数据。
根据对 ID=12847 的响应，估计受影响用户约 12K。
```

### 阶段 3：用你最好的报告训练 Claude

> **"把你过去最好的报告作为示例交给 Claude。告诉它：严格简洁，
> 严格技术化。"**
> — 第 166 集

创建一份报告训练文件，让 Claude 在写作前阅读：

```markdown
# .claude/report-style-guide.md

## 我的报告写作规则（Claude 必须遵守）

### 语气
- 第一人称、主动语态："I discovered"、"I tested"，而不是 "It was found"
- 零营销语言。不要用 "significant"、"robust"、"comprehensive"
- 每个章节最多 3 句（Summary、Impact、Remediation）

### 结构（HackerOne 格式）
1. 标题：[VulnType] in [Endpoint] Allows [Impact]
2. 严重程度：CVSS 4.0 及向量字符串
3. 摘要：最多 2-3 句
4. 复现步骤：编号、确定性、可复制粘贴
5. PoC：可用的 curl/脚本 —— 零占位符
6. 影响：一段话，至少包含一个真实数字
7. 修复：修改前后代码，而非通用建议

### 绝对不要写：
- "It's worth noting..."
- "This vulnerability poses a significant..."
- "Certainly..."
- "In conclusion..."
- "The implications are far-reaching..."
- 任何超过 25 个词的句子

### 示例报告（我的风格）：
[在此粘贴你最好的 2-3 份报告供 Claude 学习]
```

**给 Claude 的报告生成提示词：**
```
先阅读 .claude/report-style-guide.md。

为我在 findings/idor-user-profiles.md 中发现的 IDOR 漏洞
撰写一份 HackerOne 报告。

规则：
- 每份报告只写一个漏洞。不要混合多个缺陷。
- 根据实际影响核对你的 CVSS 分数。
- 删除所有听起来像 AI 的语言。
- 报告总长度控制在 400 词以内。
- PoC 必须是可复制粘贴的 curl 命令。
```

### 阶段 4：提交前质量门禁

在点击提交之前，对每份报告运行此自动化检查：

```typescript
// scripts/report-quality-check.ts
#!/usr/bin/env npx tsx

import { readFileSync } from "fs";

const AI_PHRASES = [
  "it's worth noting", "it is worth noting",
  "significant risk", "significant security",
  "poses a significant", "far-reaching",
  "certainly", "furthermore", "moreover",
  "comprehensive compromise", "complete degradation",
  "robust security", "critical importance",
  "in conclusion", "to summarize",
  "it should be noted", "importantly",
];

const QUALITY_CHECKS = {
  hasSingleCWE: (text: string) => {
    const cweMatches = text.match(/CWE-\d+/g) || [];
    const uniqueCWEs = [...new Set(cweMatches)];
    return { pass: uniqueCWEs.length <= 1, detail: `Found CWEs: ${uniqueCWEs.join(", ") || "none"}` };
  },
  hasConcreteImpact: (text: string) => {
    const hasNumbers = /\d{2,}/.test(text.split("Impact")[1] || "");
    return { pass: hasNumbers, detail: hasNumbers ? "Impact has specific numbers" : "Impact lacks concrete numbers" };
  },
  noAILanguage: (text: string) => {
    const lower = text.toLowerCase();
    const found = AI_PHRASES.filter((p) => lower.includes(p));
    return { pass: found.length === 0, detail: found.length ? `AI phrases: ${found.join(", ")}` : "Clean" };
  },
  hasWorkingPoC: (text: string) => {
    const hasCurl = text.includes("curl ") || text.includes("fetch(") || text.includes("POST ");
    return { pass: hasCurl, detail: hasCurl ? "PoC command found" : "Missing executable PoC" };
  },
  noBugBlending: (text: string) => {
    const blendWords = ["additionally", "furthermore", "also discovered", "another vulnerability"];
    const lower = text.toLowerCase();
    const found = blendWords.filter((w) => lower.includes(w));
    return { pass: found.length === 0, detail: found.length ? `Possible blending: ${found.join(", ")}` : "Single focus" };
  },
};

const reportPath = process.argv[2];
if (!reportPath) { console.error("Usage: npx tsx report-quality-check.ts <report.md>"); process.exit(1); }

const content = readFileSync(reportPath, "utf-8");
console.log(`\nReport Quality Check: ${reportPath}\n${"=".repeat(50)}`);

let failures = 0;
for (const [name, check] of Object.entries(QUALITY_CHECKS)) {
  const result = check(content);
  const icon = result.pass ? "✅" : "❌";
  if (!result.pass) failures++;
  console.log(`${icon} ${name}: ${result.detail}`);
}

console.log(`\n${failures === 0 ? "✅ READY TO SUBMIT" : `❌ ${failures} issue(s) — fix before submitting`}`);
```

## 决策点 🔀

```mermaid
flowchart TD
    A[AI 生成了一份报告] --> B{运行质量门禁}
    B --> C{是否存在漏洞混合？}
    C -->|是| D[拆分为独立报告]
    C -->|否| E{是否检测到 AI 语言？}
    E -->|是| F[用你的语气重写]
    E -->|否| G{影响是否夸大？}
    G -->|是| H[补充真实数字，降低 CVSS]
    G -->|否| I{PoC 是否可用？}
    I -->|是| J[✅ 提交报告]
    I -->|否| K[先修复 PoC]
    D --> B
    F --> B
    H --> B
    K --> B
```

## 创造力指引

> **重要**：用你成功提交的报告建立个人报告模板库。
> 用**你的**语气训练 Claude，而不是通用模板。
> 把质量门禁自动化进你的 CI 流水线。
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
- 来源：[Critical Thinking Ep. 166](http://www.youtube.com/watch?v=qTX9u-EsjmM)
- HackerOne 报告指南：[https://docs.hackerone.com/](https://docs.hackerone.com/)
- CVSS 4.0 计算器：[https://www.first.org/cvss/calculator/4.0](https://www.first.org/cvss/calculator/4.0)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/methodology/ai-report-writing-guardrails/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
