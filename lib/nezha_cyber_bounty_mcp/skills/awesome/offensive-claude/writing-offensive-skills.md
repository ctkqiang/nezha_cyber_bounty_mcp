---
name: writing-offensive-skills
title: 编写进攻性技能
description: 在本 offensive-claude 仓库中创建或编辑技能时使用——适用于 SKILL.md 约定（触发式描述、技术地图、可运行脚本、OPSEC/检测、红旗表格、流程图规则）
platforms: [all]
severity_hint: 按实际影响评估
tags: [offensive-claude, writing-offensive-skills]
source: https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/writing-offensive-skills/SKILL.md
license: MIT
author: hypnguyen1209
---

# 编写进攻性技能

## 概述

用于在本仓库中编写技能的约定，以便调度器能够找到它们，操作人员能够信任它们。本章将 superpowers 的技能约定适配到进攻性安全领域。

**必备背景：** superpowers:writing-skills（通用约定）与 superpowers:test-driven-development（技能像代码一样被测试——先建立基线失败）。

## 描述 = 仅触发条件

`description:` 字段决定调度器是否加载该技能。只写 **`Use when…`** 触发条件与症状——绝不要概括技能的工作流程（工作流程摘要会让 Claude 照着描述走，而不是阅读技能本身）。

```yaml
# 错误（概括了工作流程）：description: Recon skill that enumerates subdomains then scans ports
# 正确（仅触发条件）：      description: Use when mapping a target's external attack surface — subdomains, hosts, exposed services
```

使用第三人称；仅当技能本身面向特定技术时才写明技术。动词开头/动名词命名。

## 技能布局（渐进式披露）

```
skills/<name>/
  SKILL.md         # 精简路由层，<=180 行
  references/      # 按技术划分的深入文档（理论 + 2024-2026 + 代码 + 检测 + OPSEC）
  scripts/         # 可运行的工具（不允许占位符）
```

**领域（技术）技能** SKILL.md 的章节顺序为：frontmatter → When to Activate → **Technique Map**（Technique | ATT&CK Txxxx | CWE | reference | script）→ Quick Start → **OPSEC & Detection** 表 → Deep Dives（链接到 `references/`）。

**纪律技能**（一条硬性规则，例如 finding/scope/opsec-discipline）：以铁律开篇的 Overview → 规则本身 → **Red Flags**（STOP 信号）→ **Rationalizations** 表（借口 | 现实）。声明“违反字面即违反精神”，并明确堵住漏洞。

## 四大支柱（每一种技术）

2024-2026 时效性（经网络检索核实的 CVE；不得伪造 ID——未核实的要标注）、可运行脚本、OPSEC + 检测配对、技术级 ATT&CK + CWE。

## 流程图

仅用于不直观的决策点 /“你可能过早停下的地方”。绝不用于参考资料（用表格）、代码（用代码块）或线性步骤（用列表）。

## 交叉引用

只写名称，并带显式标记：`**REQUIRED:** scope-discipline`。绝不使用 `@` 链接（会强制加载、消耗上下文）。frontmatter 中的 `references:`/`scripts:` 列出该技能随附的文件。

## 信任之前先测试

强制执行纪律的技能必须能在压力下抵御合理化。记录 agent 在没有该技能时给出的借口，把每一条放入 Rationalizations 表，然后重新检查。与安全相关的脚本要有一套 `tests/` 测试（运行 `pytest`），并在被信任之前经过对抗性评审。

## 红旗

- 描述概括了工作流程 → 重写为仅触发条件
- 领域技能没有 Technique Map / 没有 ATT&CK+CWE / 没有检测 → 不完整
- 纪律技能没有 Red Flags / 没有 Rationalizations 表 → 在压力下撑不住
- 伪造的 CVE/arXiv ID 被当作真实 → 标记 UNVERIFIED 或删除

---

> 来源：[offensive-claude](https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/writing-offensive-skills/SKILL.md)
> 作者：hypnguyen1209；许可证：MIT
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
> 上游 references/scripts 未随本技能导入；需要时请查看 source 中的同目录文件。
