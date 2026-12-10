---
name: wmi-event-subscription
title: WMI 事件订阅 — 已合并
description: "[已弃用：本技能已合并到 wmi-event-subscriptions。] 有关 WMI 事件订阅持久化技术，请使用全面的 wmi-event-subscriptions 技能，该技能涵盖所有触发器类型（启动、登录、进程启动、基于时间）、多种消费者类型（CommandLine、ActiveScript）、完整的清理流程以及 OPSEC 注意事项。"
platforms: [all]
severity_hint: 按实际影响评估（原难度：expert）
tags: [wmi, persistence, deprecated, see-wmi-event-subscriptions]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/red-teaming/persistence/wmi-event-subscription/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# WMI 事件订阅 — 已合并

> **⚠️ 本技能已被合并。** 规范且完整的版本是：
> **`red-teaming/persistence/wmi-event-subscriptions`**
>
> 该技能包括：
> - 4 种触发器类型（启动、用户登录、进程启动、基于时间）
> - 2 种消费者类型（CommandLineEventConsumer、ActiveScriptEventConsumer）
> - 完整的 OPSEC 指引与清理流程
> - 通过 Sysmon 事件 ID 19/20/21 实现全面的蓝队检测
> - 用于选择正确方法的决策流程图

## 使用场景
请改用 `wmi-event-subscriptions`，而非本技能。本条目仅为向后兼容而保留。

## 前置条件
- 完整的前置条件请参阅 `wmi-event-subscriptions` 技能

## 工作流程
### 阶段 1：重定向到规范技能
完整的工作流程请参阅 `red-teaming/persistence/wmi-event-subscriptions`。

## 关键概念
| 概念 | 描述 |
|---------|-------------|
| 已合并技能 | 本技能已与另外两个 WMI 技能合并为单一的全面 `wmi-event-subscriptions` 技能 |

### 概念验证（PoC）
```bash
# 标准 Payload 注入格式
curl -X POST https://target/api -d 'exploit=true'
```

## 🔵 蓝队
- 部署健壮的 WAF 规则以检测异常。
- 监控日志中的异常访问模式。

## 🛡️ 修复与缓解策略
- **输入验证：** 对所有输入进行净化处理与严格的类型检查。
- **最小权限：** 约束组件的执行边界。


## 📚 共享资源
> 关于适用于所有漏洞类别的跨领域方法论，请参阅：
> - [`_shared/references/elite-chaining-strategy.md`](../_shared/references/elite-chaining-strategy.md) — 漏洞利用链方法论与高赏金链式组合模式
> - [`_shared/references/elite-report-writing.md`](../_shared/references/elite-report-writing.md) — 面向 HackerOne 优化的报告写作、CWE 快速参考
> - [`_shared/references/real-world-bounties.md`](../_shared/references/real-world-bounties.md) — 按漏洞类别整理的已披露真实赏金案例

## 参考资料
- 所有参考资料请参阅 `red-teaming/persistence/wmi-event-subscriptions`

- [Mitre ATT&CK Reference](https://attack.mitre.org/techniques/T1546/003/)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/red-teaming/persistence/wmi-event-subscription/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
