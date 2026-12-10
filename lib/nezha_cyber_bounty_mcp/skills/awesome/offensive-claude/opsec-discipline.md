---
name: opsec-discipline
title: OPSEC 纪律
description: 在即将采取任何对外或进攻性行动（请求、Payload、持久化、横向移动、外泄，或将捕获的流量交给模型）时使用——先决定检测足迹、清理与 secret 脱敏
platforms: [all]
severity_hint: 按实际影响评估
tags: [offensive-claude, opsec-discipline]
source: https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/opsec-discipline/SKILL.md
license: MIT
author: hypnguyen1209
---

# OPSEC 纪律

## 概述

在行动**之前**而非之后决定检测痕迹与清理。本仓库中的每种进攻性技术都配有它产生的遥测与检测特征——利用这种配对来选择更安静的路径，并了解你需要清理什么。

## 行动前，回答三个问题

1. **检测**——这会生成什么遥测？哪条 Sigma/EDR 规则会捕获它？（每个
   领域技能的 OPSEC & Detection 表都有相关内容。）若存在低噪声变体，就选择它。
2. **清理**——这会触碰什么（文件、注册表、服务、账户、票据）？如何
   回滚？在创建工件之前先准备好清理。
3. **Secret 卫生**——任何到达模型或报告的捕获流量/输出都必须在
   边界处脱敏：
   `python skills/coding-mastery/scripts/_lib/redact_headers.py < exchange.txt`（或 `redact_text()`），
   这样 Authorization/Cookie/API-key/JWT 值永远不会落入上下文或报告。

## 红旗——停下，先决定 OPSEC

- “等我进去后再考虑清理”（你不会的；现在就决定）
- “直接把原始请求/响应粘贴过来”（先在边界处脱敏 secret）
- “最吵的利用也没关系，它能用”（选择足迹更小的变体）
- “先做持久化，之后再记录”（在未授权主机上做持久化是不允许的——见 scope-discipline）
- “token 只在日志里”（被记录下来的 secret 就是泄漏的 secret——把它遮掉）

## 合理化借口

| 借口 | 现实 |
|--------|---------|
| “OPSEC 拖慢我的速度” | 未计划的噪声/战利品正是项目被焚毁、数据被泄漏的方式。 |
| “这是内部工具的日志” | 日志会被传输、共享和索引。脱敏。 |
| “清理是报告阶段的任务” | 你无法清理你没有追踪的东西。在行动时追踪。 |

OPSEC 是每个行动的一部分，而不是一个阶段。检测意识还会增强发现对防御的价值（你可以准确告诉客户如何捕获它）。

---

> 来源：[offensive-claude](https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/opsec-discipline/SKILL.md)
> 作者：hypnguyen1209；许可证：MIT
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
> 上游 references/scripts 未随本技能导入；需要时请查看 source 中的同目录文件。
