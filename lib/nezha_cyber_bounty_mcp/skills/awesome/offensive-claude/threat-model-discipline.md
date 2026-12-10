---
name: threat-model-discipline
title: 威胁模型纪律
description: 在开始一次项目、利用之前，或攻击面发生变化时使用——在推进之前构建/验证威胁模型并检测漂移（新的未审查攻击面）
platforms: [all]
severity_hint: 按实际影响评估
tags: [offensive-claude, threat-model-discipline]
source: https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/threat-model-discipline/SKILL.md
license: MIT
author: hypnguyen1209
---

# 威胁模型纪律

## 概述

**你无法测试你没有建模的东西。** 威胁模型会命名资产、入口点、信任边界、相关的 ATT&CK 技术和现有缓解措施——因此覆盖是有意的，而非偶然的。在长期项目中攻击面会发生漂移（一个新端点、一个新依赖）；**未经审查的漂移正是漏洞藏身之处。** 本技能保持模型完整，并针对漂移重新检查它。

## 何时启用

- 项目开始时（在 recon-osint 之后），在 weaponize/exploit 之前。
- 每当重新运行侦察或目标发生变化时——以捕捉新的攻击面。
- 在 `/engage.gate` 处——门禁会拒绝推进，直到未确认的漂移被确认。

## 模型（JSON，由侦察材料物化）

`threat-model.json`（见 `templates/threat-model/`）：五个必需列表——
`assets`、`entry_points`、`trust_boundaries`、`attck`（技术 id）、`mitigations`。

```bash
# 1. Lint - 每个必需字段都存在，无占位符，ATT&CK id 有效
python skills/threat-model-discipline/scripts/threatmodel_lint.py lint .engage/recon/threat-model.json

# 2. Drift - 将重新运行结果与已审查的基线做 diff；新增的入口点/资产/边界属于
#    未审查的攻击面，在重新审查或确认之前会 BLOCK 门禁
python skills/threat-model-discipline/scripts/threatmodel_lint.py drift \
    .engage/recon/threat-model.baseline.json .engage/recon/threat-model.json
```

或使用 `/engage.threatmodel`（materialize | lint | drift）。

## 红旗——停下

- “我们边走边建模”——未建模的攻击面 = 未测试的攻击面。先建模。
- “侦察变了但威胁模型没变”——重新运行漂移检查；新攻击面必须重新审查。
- 充满 `TBD`/`[fill in]` 的威胁模型——那不是模型；lint 会判定其失败。
- 出现了新的 `entry_point` 而你仍然继续推进——那正是攻击者利用的缺口。

## 合理化借口

| 借口 | 现实 |
|--------|---------|
| “模型显而易见，跳过它” | 对你显而易见 ≠ 已记录。你无法 diff 的覆盖就是你无法信任的覆盖。 |
| “漂移只是噪声” | 新的入口点就是新的攻击面。明确确认它，或重新审查。 |
| “ATT&CK 映射是琐事” | 它把‘我们测试了一些东西’变成‘我们覆盖了这些技术’——这是报告的骨架。 |

与 `scope-discipline`（你可以触碰什么）和 `finding-discipline`（什么算作已证明）配套使用。

---

> 来源：[offensive-claude](https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/threat-model-discipline/SKILL.md)
> 作者：hypnguyen1209；许可证：MIT
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
> 上游 references/scripts 未随本技能导入；需要时请查看 source 中的同目录文件。
