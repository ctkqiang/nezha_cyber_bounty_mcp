---
name: finding-discipline
title: Finding 纪律
description: 在即将记录、声称、评定严重程度或报告任何安全发现时使用——在将任何内容标记为 [CONFIRMED] 或写入报告之前
platforms: [all]
severity_hint: 按实际影响评估
tags: [offensive-claude, finding-discipline]
source: https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/finding-discipline/SKILL.md
license: MIT
author: hypnguyen1209
---

# Finding 纪律

## 概述

**铁律：没有证据不得标记 `[CONFIRMED]`。** 一项发现是对真实、已证实影响的断言——而不是一个状态码、一段被反射的字符串或一种直觉。这是进攻性领域中等同于测试驱动开发的做法：证明就是测试，在测试通过之前，发现并不存在。

**违反这条规则的字面规定，就是违反它的精神。**

## 三个层级

- **`[CONFIRMED]`** —— 影响已证实，并且有存在于磁盘上的证据工件作为依据。
- **`[POSSIBLE]`** —— 可达，但尚未达到该类别的证明标准。继续深挖；不要将其作为真实发现上报。
- **`[INFO]`** —— 属实，但在所声称的严重程度上没有安全影响。

## 证明标准（按漏洞类别）

状态码不是影响。参见 `skills/references/finding-evidence-standards.md`：
SSRF 需要内部响应；IDOR 需要 *另一个主体* 的数据；RCE 需要命令输出；
XSS 需要脚本执行；开放重定向需要外部目的地。

## 必需的机械门禁

在任何发现被记录或上报之前：

1. 设置结构化证明信号并运行
   `python skills/vulnerability-analysis/scripts/validate_findings.py --findings f.json --evidence ./evidence`
   ——它会拒绝没有依据的发现以及按类别的误报。
2. 让它通过 **REQUIRED** 的 `finding-validator` agent（PASS / KILL / DOWNGRADE）。
3. 只有存活的 `[CONFIRMED]` 才写入报告。严重程度必须与已证实的内容一致（诚实的 CVSS）。

关于 7 问门禁，参见 `skills/references/finding-validation-runtime.md`。

## 先阅读，绝不猜测名称

如果一个函数调用了另一个函数，**阅读被调用者**——不要从名称推断它的行为。
`sanitize()`、`is_safe()`、`validate_input()` 正是漏洞藏身之处；名称是作者的声明，不是证据。配置键、装饰器或 CVE 标题同样如此：
在你对其推理之前，先打开那个东西。在数据流断言中未阅读的依赖就是一个漏洞。

## 以引用为依据的置信度层级

发现中的每一项断言都带有置信度，其依据是*你能引用什么*，而不是感觉如何：

- **高** —— 来自工件的**直接引用**（确切的源代码行、响应体、反编译指令）支撑该断言。
- **中** —— 一个**明确陈述的假设**弥合了你无法直接观察到的缺口。陈述该假设；不要隐藏它。
- **低** —— 你标记为未经验证的**推断**。可以记录，但绝不可作为事实上报。

这与 `[CONFIRMED]/[POSSIBLE]/[INFO]` 层级（关乎*影响*）正交；置信度关乎*断言依据的充分程度*。一个高置信度的低影响漏洞断言仍然是低影响。

## 红旗——停下，降级为 `[POSSIBLE]`

- “我确信它可利用”（但没有展示影响）
- “Payload 被反射了，所以是 XSS” / “我拿到了 200，所以它能用”
- “DNS 回调触发了”（SSRF 但没有内部响应）
- “我改了 id 就拿到了数据”（但那是我自己的数据——self-IDOR）
- “它在真实目标上大概能行”（默认部署未经验证）

**所有这些都意味着：它是 `[POSSIBLE]`，不是 `[CONFIRMED]`。去获取证据。**

## 合理化借口

| 借口 | 现实 |
|--------|---------|
| “模式匹配上了，显然有漏洞” | 模式 ≠ 利用。证明影响，否则就是 POSSIBLE。 |
| “我稍后附上证据” | 磁盘上没有工件 = 无依据 = 现在就拒绝。 |
| “盲 RCE 也算” | 没有输出 / 没有 OOB 确认 = POSSIBLE，不是 CONFIRMED。 |
| “严重程度显然是严重” | CVSS 必须反映已证实的影响，而不是最坏情况。 |
| “验证器在这里小题大做” | 未经测试的发现正是误报出货的方式。运行它。 |
| “这个函数名叫 `sanitize`，所以它是安全的” | 名称是作者的声明，不是证明。阅读被调用者。 |
| “求解器超时了，所以不可利用” | 工具限制是 `feasibility:null`（人工），绝不是 `false`。 |

一份简短的 CONFIRMED 清单胜过一长串 POSSIBLE。杀掉一个误报就是成功。

---

> 来源：[offensive-claude](https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/finding-discipline/SKILL.md)
> 作者：hypnguyen1209；许可证：MIT
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
> 上游 references/scripts 未随本技能导入；需要时请查看 source 中的同目录文件。
