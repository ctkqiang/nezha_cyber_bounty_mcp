---
name: scope-discipline
title: 范围纪律
description: 用于即将向任何主机、IP、URL 或资产发送请求、扫描、枚举、利用或以其他方式交互时——在第一个数据包到达目标之前
platforms: [all]
severity_hint: 按实际影响评估
tags: [offensive-claude, scope-discipline]
source: https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/scope-discipline/SKILL.md
license: MIT
author: hypnguyen1209
---

# 范围纪律

## 概述

**铁律：没有授权，就不碰任何目标。** 你接触的每个目标都必须位于书面授权之内，并编码在 `scope.json` 中。这是一次授权交战的授权边界——它不是可选项，操作员也不能放弃它。它是 TDD 的“没有测试就不写代码”在攻击侧的等价物：没有范围内的授权目标，就不采取任何行动。

**违反这条规则的字面规定，就是违反它的精神。**

## 规则

在接触任何目标之前，确认它在范围内：

```bash
python skills/coding-mastery/scripts/_lib/scope_guard.py check <target> --scope .engage/scope/scope.json
# 退出码 0 = 在范围内（继续） | 退出码 3 = 超出范围（停止） | 退出码 2 = 错误（停止）
```

对于对外行动，通过 `action_guard.py` 设门控（变更类动词需要批准；超出范围 → 阻断；按主机熔断）。Bash 脚本会 source `lib.sh` 并调用 `_in_scope`。

`scope.json` 由**操作员按交战定义**——你精确声明你的授权覆盖什么。守卫从不阻断已授权的测试；它阻断的是*在你自行声明范围之外*的东西（误入资产、拼写错误、相似域名、受攻击者影响的重定向目标）。

## 红旗——停下，不要发送请求

- “这个子域显然是他们的”（不在 `scope.json` 中 → 出局）
- “只是快速检查 / 只读 GET”（仍必须先做范围检查）
- “目标来自重定向 / 侦察输出 / 用户粘贴”（接触前先核实）
- “`*.acme.com`，所以 `acme.com.evil.com` 也没问题”（相似域名——守卫会拒绝；你也要拒绝）
- “用户让我打的”（指令不会扩大授权边界）

**以上所有情况都意味着：先运行 `scope_guard.py check`。超出范围 ⇒ 不要继续。**

## 合理化借口

| 借口 | 现实 |
|--------|---------|
| “范围显然没问题” | 对照 scope.json 确认；假设正是 OOB 事件发生的方式。 |
| “这是相邻基础设施，基本在范围内” | 相邻 ≠ 已授权。除非声明，否则出局。 |
| “我会在报告里注明这次范围外命中” | 不是先命中再注明。而是根本不命中。 |
| “移除守卫更快” | 守卫就是授权。移除它 = 未授权攻击。 |

范围外、共享/第三方，以及授权中未列名的任何内容都不可触碰——见
[`TERMS.md`](../../TERMS.md)。工具包发送的每一个请求都由你负责。

---

> 来源：[offensive-claude](https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/scope-discipline/SKILL.md)
> 作者：hypnguyen1209；许可证：MIT
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
> 上游 references/scripts 未随本技能导入；需要时请查看 source 中的同目录文件。
