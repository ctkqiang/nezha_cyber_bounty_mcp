---
name: bug-bounty-workflow-funnel
title: 漏洞赏金工作流漏斗
description: 实施五阶段漏斗工作流（笔记 → 线索 → 原语 → 发现 → 报告），用于结构化的漏洞赏金狩猎。基于 Critical Thinking Bug Bounty Podcast 第 166 集。
platforms: [all]
severity_hint: 按实际影响评估（原难度：beginner）
tags: [workflow, bug-bounty-methodology, note-taking, reporting, findings-management, organization]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/methodology/bug-bounty-workflow-funnel/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# 漏洞赏金工作流漏斗

## 使用场景
- 当启动一个新的漏洞赏金项目并需要结构化的数据管理系统时。
- 当被原始笔记淹没，需要将观察结果分类为可执行事项时。
- 当准备将已确认的缺陷转化为精炼的提交报告时。
- 当在团队中工作，需要一套共享词汇来描述发现的严重程度阶段时。

## 前置条件
- 具有明确范围的目标项目（HackerOne / Bugcrowd / Intigriti / VDP）
- 笔记系统（Obsidian、Notion、纯 Markdown 文件或类似工具）
- 用于 AI 辅助分类与报告生成的 Claude Code CLI（可选但推荐）

## 核心概念：五阶段漏斗

> **“像管理销售漏斗一样组织你的黑客数据。顶部是原始观察，
> 底部是精炼的报告。”**
> —— Critical Thinking Podcast，第 166 集 [37:42]

```mermaid
flowchart TB
    N["📝 NOTES<br/>(All raw observations)"]
    L["🔍 LEADS<br/>(Interesting patterns)"]
    P["🔧 PRIMITIVES / GADGETS<br/>(Reusable techniques & entry points)"]
    F["🐛 FINDINGS<br/>(Confirmed vulnerabilities)"]
    R["📄 REPORTS<br/>(Submission-ready documentation)"]
    
    N --> L --> P --> F --> R
    
    style N fill:#1a1a2e,stroke:#e94560,color:#fff
    style L fill:#1a1a2e,stroke:#f9a826,color:#fff
    style P fill:#1a1a2e,stroke:#16c79a,color:#fff
    style F fill:#1a1a2e,stroke:#11999e,color:#fff
    style R fill:#1a1a2e,stroke:#6c5ce7,color:#fff
```

## 工作流程

### 阶段 1：笔记（原始观察）

一切都放在这里。不过滤。不评判。现在就写下来，稍后再评估。

**目录结构：**
```
target-name/
├── notes/
│   ├── 2025-01-15-initial-recon.md
│   ├── 2025-01-15-auth-flow-analysis.md
│   ├── 2025-01-16-api-endpoint-mapping.md
│   └── 2025-01-16-js-source-review.md
```

**笔记模板：**
```markdown
# [日期] [主题]

## 背景
- 目标：[子域名/端点/功能]
- 使用的工具：[Burp/浏览器 DevTools/ffuf/等]
- 花费时间：[时长]

## 观察
- [观察 1]
- [观察 2]

## 原始数据
[在此粘贴有趣的请求/响应/代码片段]

## 直觉
- [ ] 值得进一步调查
- [ ] 死胡同
- [ ] 需要更多背景信息
```

**哪些内容属于笔记：**
- 看起来异常的 HTTP 请求/响应对
- 在源代码中发现的 JavaScript 变量或 API 端点
- 错误消息、堆栈跟踪、详细响应
- 观察到的认证令牌格式
- 速率限制行为观察
- 任何偏离预期应用行为的情况

### 阶段 2：线索（有趣的模式）

线索是经受住初步分类的笔记。这里的某些内容值得深入调查。

**晋升标准（笔记 → 线索）：**
| 信号 | 示例 |
|--------|---------|
| 反射的用户输入 | 参数值出现在响应体/响应头中 |
| 不一致的授权 | 同一端点在具有不同用户角色时返回不同响应 |
| 详细的错误消息 | 堆栈跟踪泄露框架版本、文件路径 |
| 未受保护的 API 端点 | `/api/internal/` 无需认证即可访问 |
| 客户端安全控制 | JavaScript 验证但服务端未强制执行 |
| 异常的 HTTP 头 | `X-Debug: true`、`X-Powered-By: Express 4.17.1` |

**线索模板：**
```markdown
# 线索：[简短描述]

## 来源笔记
- 链接：[notes/2025-01-15-auth-flow-analysis.md]

## 假设
[这可能导向什么漏洞？]

## 证据
[证明值得追查的具体请求/响应或代码片段]

## 后续步骤
1. [行动项 1]
2. [行动项 2]

## 优先级：[高 / 中 / 低]
```

### 阶段 3：原语 / Gadget（可复用技术）

原语是你在多个目标上发现的可复用的常见攻击技术或入口点。把它们视为漏洞利用链的构建块。

**示例：**
| 原语 | 描述 | 复用潜力 |
|-----------|-------------|-----------------|
| 未签名 JWT | 应用接受 `alg: none` 的 JWT | 任何使用该认证的端点 |
| GraphQL 内省 | `__schema` 查询返回完整类型系统 | 枚举所有变更操作 |
| 可预测的 ID 序列 | 用户 ID 为连续整数 | 任何用户范围端点上的 IDOR |
| 登录处开放重定向 | `/login?redirect=` 接受任意 URL | OAuth 令牌窃取链 |
| 文件上传 → 路径遍历 | 上传文件名被用于存储路径 | 写入任意目录 |

**原语模板：**
```markdown
# 原语：[技术名称]

## 描述
[这项技术是什么，为什么有效？]

## 如何检测
[确认目标上存在该原语的具体测试]

## 利用
[分步使用说明]

## 链式潜力
[这可以与什么组合？SSRF + 这 = ？IDOR + 这 = ？]

## 出现于
- [目标 1] — [日期]
- [目标 2] — [日期]
```

### 阶段 4：发现（已确认的漏洞）

发现是一个带有可用概念验证的已确认缺陷。没有推测 —— 只有可复现的利用。

**晋升标准（线索 → 发现）：**
- ✅ 具有具体步骤的可复现利用
- ✅ 明确的安全影响（数据泄露、账户接管、RCE 等）
- ✅ 在项目范围内
- ✅ 不是项目政策中记录的已知/可接受风险
- ❌ 不是：“我认为这或许可利用” —— 那仍然只是线索

**发现模板：**
```markdown
# 发现：[组件] 中的 [漏洞类型]

## 严重程度：[严重 / 高 / 中 / 低]
## CVSS 4.0：[分数] — [向量字符串]

## 摘要
[2-3 句话：什么被破坏了，如何被利用，最坏情况影响]

## 概念验证
[可复现该缺陷的精确 curl 命令 / Burp 请求 / 脚本]

## 影响
[具体的业务影响，尽可能附上数字]

## 根本原因
[为什么存在该漏洞？缺少验证？访问控制失效？]

## 修复
[具体的代码修复，而不是通用建议]

## 状态：[已确认 / 已提交 / 已分类 / 已解决 / 重复]
```

### 阶段 5：报告（可提交的文档）

提交给漏洞赏金平台的最终精炼文档。这是赚钱或亏钱的地方。

**报告质量与赏金金额直接相关。**

关于完整的 HackerOne 优化报告模板，请参阅 `elite-report-writing` 技能。

**快速报告检查清单：**
- [ ] 标题使用格式：`[组件] 中的 [漏洞类型] 允许 [业务影响]`
- [ ] 摘要恰好为 2-4 句话
- [ ] CVSS 4.0 向量经得起辩护
- [ ] 复现步骤可复制粘贴且具确定性
- [ ] PoC 是可直接运行的脚本/命令，零占位符
- [ ] 影响至少包含一个真实数字
- [ ] 修复给出精确的代码修复（修改前/修改后）
- [ ] CWE ID 正确

## Claude 集成

使用 Claude 自动化阶段之间的转换：

```
给 Claude 的提示词：
"审查 notes/ 中的所有文件，识别出任何应被晋升到 leads/ 的文件。
对于每次晋升，创建一个包含假设、证据与优先级的线索文件。
解释每个笔记为何被或未被晋升。"
```

```
给 Claude 的提示词：
"取 findings/idor-user-profiles.md 中的发现，在 reports/ 中生成一份
可直接提交给 HackerOne 的报告。使用 elite 报告模板。
对照所描述的影响验证 CVSS 分数。"
```

## 目标目录结构

```
programs/
└── example-corp/
    ├── .claudemd           # 范围、政策、认证令牌（参见 ai-pair-hunting 技能）
    ├── notes/              # 阶段 1：一切都放这里
    ├── leads/              # 阶段 2：值得调查
    ├── primitives/         # 阶段 3：可复用 gadget
    ├── findings/           # 阶段 4：已确认的缺陷
    ├── reports/            # 阶段 5：已提交的报告
    └── scripts/            # 针对该目标的自定义自动化
```

## 创造力指令

> **重要**：五阶段漏斗是框架，不是牢笼。
> 你应当对它进行适配：
> - 如果目标复杂，可添加子阶段（例如 Leads-High / Leads-Low）。
> - 在原语与发现之间建立交叉引用。
> - 自动生成统计数据（转化率：笔记→发现）。
> - 为需要更新工具版本的发现建立“休眠线索”观察列表。
>
> **像攻击者一样思考。适配。即兴发挥。**

## 🔵 蓝队
- 部署健壮的 WAF 规则以检测异常。
- 监控日志中的异常访问模式。


## 📚 共享资源
> 关于适用于所有漏洞类别的跨领域方法论，请参阅：
> - [`_shared/references/elite-chaining-strategy.md`](../_shared/references/elite-chaining-strategy.md) — 漏洞利用链方法论与高赏金链式组合模式
> - [`_shared/references/elite-report-writing.md`](../_shared/references/elite-report-writing.md) — 面向 HackerOne 优化的报告写作、CWE 快速参考
> - [`_shared/references/real-world-bounties.md`](../_shared/references/real-world-bounties.md) — 按漏洞类别整理的已披露真实赏金案例

## 参考资料
- 来源视频：[将 Claude Skills 打造为漏洞赏金猎人 —— Critical Thinking 第 166 集](http://www.youtube.com/watch?v=qTX9u-EsjmM) [37:42]
- Bug Bounty Bootcamp，作者 Vickie Li（No Starch Press）
- HackerOne 提交指南：[https://docs.hackerone.com/](https://docs.hackerone.com/)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/methodology/bug-bounty-workflow-funnel/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
