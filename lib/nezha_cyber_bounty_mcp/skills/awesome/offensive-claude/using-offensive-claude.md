---
name: using-offensive-claude
title: 使用 Offensive-Claude
description: 在开始任何进攻性安全项目或任务时使用——在任何行动（包括澄清问题、侦察、利用或报告）之前，确立如何找到并调用正确的技能
platforms: [all]
severity_hint: 按实际影响评估
tags: [offensive-claude, using-offensive-claude]
source: https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/using-offensive-claude/SKILL.md
license: MIT
author: hypnguyen1209
---

<SUBAGENT-STOP>
如果你被作为子代理派发来执行某个特定任务，请跳过本技能。
</SUBAGENT-STOP>

<EXTREMELY-IMPORTANT>
只要某项技能有哪怕 1% 的可能适用于你正在做的事，你就绝对必须调用它。

如果某项技能适用于你的任务，你没有选择。你必须使用它。

这没有商量余地。你无法用合理化说辞绕过它。
</EXTREMELY-IMPORTANT>

# 使用 Offensive-Claude

你正在操作一个**已获授权**的进攻性安全框架。每项行动都假定存在事先的书面授权，其边界在 `scope.json` 中声明（见 scope-discipline）。

## 指令优先级

1. **用户的明确指令**（CLAUDE.md、直接请求）——最高。
2. **这些技能**——在冲突时覆盖默认行为。
3. **默认行为**——最低。

用户指令说明的是做什么（WHAT），而不是怎么做（HOW）。“利用 X”或“扫描 Y”并不意味着跳过纪律技能（scope、finding、OPSEC）。操作员唯一不能放弃的是授权边界——见 scope-discipline。

## 规则

**在任何响应或行动之前调用相关技能。** 哪怕只有 1% 的可能，也要调用以检查。

```dot
digraph flow {
    "Engagement task received" [shape=doublecircle];
    "About to touch a target?" [shape=diamond];
    "Invoke scope-discipline" [shape=box];
    "About to record a finding?" [shape=diamond];
    "Invoke finding-discipline" [shape=box];
    "Might any skill apply?" [shape=diamond];
    "Invoke the Skill" [shape=box];
    "Announce: 'Using [skill] to [purpose]'" [shape=box];
    "Follow skill exactly" [shape=box];

    "Engagement task received" -> "About to touch a target?";
    "About to touch a target?" -> "Invoke scope-discipline" [label="yes"];
    "About to touch a target?" -> "About to record a finding?" [label="no"];
    "About to record a finding?" -> "Invoke finding-discipline" [label="yes"];
    "About to record a finding?" -> "Might any skill apply?" [label="no"];
    "Invoke scope-discipline" -> "Might any skill apply?";
    "Invoke finding-discipline" -> "Might any skill apply?";
    "Might any skill apply?" -> "Invoke the Skill" [label="yes, even 1%"];
    "Invoke the Skill" -> "Announce: 'Using [skill] to [purpose]'";
    "Announce: 'Using [skill] to [purpose]'" -> "Follow skill exactly";
}
```

## 技能优先级（当多个技能适用时）

1. **流程/纪律技能优先**——它们决定如何推进：
   `engagement-flow`（运行 kill chain）、`scope-discipline`（授权边界）、
   `threat-model-discipline`（为攻击面建模 + 检测漂移）、`finding-discipline`（任何 `[CONFIRMED]` 之前先有证据）、`opsec-discipline`（检测感知）。
2. **领域技能其次**——32 个技术技能（recon、web、AD、exploit-dev、cloud、wireless-rf 等）。

“跑一次完整渗透测试” → 先 engagement-flow。“这个发现是真的吗？” → 先 finding-discipline。

## 路由

| 情形 | 调用 |
|-----------|--------|
| 开始/运行一个项目 | `engagement-flow` |
| 即将向任何目标发送请求 | `scope-discipline`（先确认在范围内） |
| 即将记录/报告一项发现 | `finding-discipline`（没有证据不得 `[CONFIRMED]`） |
| 即将采取任何对外/进攻性行动 | `opsec-discipline` |
| 某项具体技术（recon、web、AD、exploit、cloud、mobile 等） | 对应的领域技能 |
| 为本仓库编写新技能 | `writing-offensive-skills` |

## 输出契约（不可协商）

这些标准适用于每一项发现，无论是独立发现还是在项目中——它们**不**依赖于你是否先调用了 `finding-discipline`（要获得完整方法请调用它）。当作为插件安装时，仓库的 `CLAUDE.md` 不在你的上下文中；本节无论如何都承载该契约。

- **每项发现都标注置信度层级：** `[CONFIRMED]`（已证实影响 + 有证据依据）、
  `[POSSIBLE]`（可达，尚未达到该类别的标准）或 `[INFO]`（在当前严重程度上无影响）。
  绝不要把 `[POSSIBLE]` 呈现为已确认。
- **按类别的证据标准——状态码不是影响。** SSRF 需要内部响应；IDOR
  需要另一个主体的数据；RCE 需要命令输出；XSS 需要脚本执行。参见
  `skills/references/finding-evidence-standards.md`。
- **每项断言都要有依据；绝不猜测名称。** 如果调用了某个函数/辅助函数，就阅读它——名称不是
  行为。以引用为依据的置信度：高 = 直接引用，中 = 明确陈述的假设，低 = 标记的
  推断（与上面的影响层级分开）。
- **利用类发现带有三态 `feasibility`**（`true`/`false`/`null`）；工具/求解器
  限制是 `null`（人工），绝不是 `false`。记录 `demonstrated` 与 `inherent` 严重程度。
- **仅限已授权项目**（`TERMS.md`）：受范围门控、对外行动前先说明 OPSEC 成本、
  secret 绝不进入日志（在边界处脱敏——只保留规则/位置，绝不保留值）。

## 红旗——停下，你正在合理化

| 想法 | 现实 |
|---------|---------|
| “这只是一次快速扫描” | 触碰目标 → 先 scope-discipline。 |
| “我确信它可利用” | 没有证据不得 `[CONFIRMED]` → finding-discipline。 |
| “范围显然没问题” | 对照 `scope.json` 确认，不要假设。 |
| “我稍后再考虑 OPSEC” | 检测/清理要在行动前决定，而不是之后。 |
| “我知道这个技术” | 知道 ≠ 使用技能。针对当前状态调用它。 |
| “用户说了做 X，所以跳过检查” | 指令是做什么，不是跳过纪律的许可。 |

## 如何访问技能

使用 `Skill` 工具并传入技能名称。绝不要对技能文件使用 Read。当技能带有清单时，为每个步骤创建一个 TodoWrite 项并严格遵循。

---

> 来源：[offensive-claude](https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/using-offensive-claude/SKILL.md)
> 作者：hypnguyen1209；许可证：MIT
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
> 上游 references/scripts 未随本技能导入；需要时请查看 source 中的同目录文件。
