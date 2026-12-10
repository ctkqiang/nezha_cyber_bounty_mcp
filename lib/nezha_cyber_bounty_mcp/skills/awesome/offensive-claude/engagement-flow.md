---
name: engagement-flow
title: 项目流程
description: 用于启动、规划或执行多阶段渗透测试或红队项目时——按质量门禁编排 Cyber Kill Chain 各阶段，而不是直接跳到漏洞利用
platforms: [all]
severity_hint: 按实际影响评估
tags: [offensive-claude, engagement-flow]
source: https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/engagement-flow/SKILL.md
license: MIT
author: hypnguyen1209
---

# 项目流程

## 概述

一次渗透测试/红队项目是一条**带门禁的分阶段流水线**，而不是一堆临时拼凑执行的技术。
本技能按顺序编排 Lockheed Martin Cyber Kill Chain 的 9 个阶段，并为每个阶段路由到
其命令、领域技能与纪律检查。它是 brainstorming → writing-plans → executing-plans 的进攻侧对应物：
先界定工作范围，再做计划，然后逐阶段执行。

不要跳到漏洞利用。早期阶段为后续阶段赢得所需的访问权限，每个门禁
都会在你推进之前保持高质量。

## 流水线

```dot
digraph killchain {
    rankdir=LR;
    scope -> recon -> weaponize -> deliver -> exploit -> install -> c2 -> actions -> report;
    scope [label="0 SCOPE"]; recon [label="1 RECON"]; weaponize [label="2 WEAPONIZE"];
    deliver [label="3 DELIVER"]; exploit [label="4 EXPLOIT"]; install [label="5 INSTALL"];
    c2 [label="6 C2"]; actions [label="7 ACTIONS"]; report [label="8 REPORT"];
}
```

每次状态转换都需要通过一个**门禁**（`/engage.gate`）：所需工件齐备、发现带有
CWE+CVSS+ATT&CK+证据，并且自动化检查通过。门禁 FAIL → 先补齐缺口再推进。

## 如何运行

1. 按项目类型选择工作流预设（web-app、network、red-team、cloud、mobile、
   ad-domain、bug-bounty），并用 `/engage.*` 命令驱动各阶段。
2. **阶段 0（范围）：** 生成 `.engage/scope/scope.json`。**必需：** scope-discipline。
3. **阶段 1-7：** 与任何目标交互之前 → scope-discipline；任何对外动作之前 →
   opsec-discipline；为该技术调用匹配的领域技能。
4. **召回先前情报：** 在侦察/武器化阶段，`/engage.memory recall` 从已经奏效的做法开始。
5. **发现：** **必需：** finding-discipline——没有证据就不能标记为 `[CONFIRMED]`。
6. **阶段 8（报告）：** 将已确认的发现记录到 engagement-memory；生成报告。
7. **可选自动驾驶：** `engine/engine.py` 在预算/循环/追踪约束下运行各阶段，支持 `--resume`
   （`/engage.pickup`）；进攻性动作仍由操作员把关。

## 危险信号——停止，退回上一阶段

- "我直接开始利用吧"（没有 scope.json / 没有侦察 → 退回到阶段 0/1）
- "跳过门禁，我稍后补文档"（门禁的存在是为了让报告完整、发现真实）
- "侦察完成了，我没检查先前情报"（运行 `/engage.memory recall`）

## 快速参考

| 阶段 | 命令 | 纪律 / 工具 |
|-------|---------|----------------------|
| 范围 | `/engage.scope` | scope-discipline → `scope.json` |
| 侦察 | `/engage.recon` | scope-discipline；`/engage.memory recall` |
| 利用 | `/engage.exploit` | opsec-discipline；finding-discipline |
| 行动 | `/engage.actions` | action_guard 门禁；opsec-discipline |
| 报告 | `/engage.report` | finding-discipline；记录到记忆 |
| 门禁 / 恢复 | `/engage.gate`、`/engage.pickup` | 自动化检查；引擎追踪 |

---

> 来源：[offensive-claude](https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/engagement-flow/SKILL.md)
> 作者：hypnguyen1209；许可证：MIT
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
> 上游 references/scripts 未随本技能导入；需要时请查看 source 中的同目录文件。
