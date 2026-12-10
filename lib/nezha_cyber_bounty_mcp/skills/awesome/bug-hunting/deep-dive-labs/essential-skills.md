---
name: Essential Skills — Deep Dive
title: 核心技能 — 深度剖析
description: PortSwigger 深度剖析，覆盖每个实验变体的精确 Payload，包括零日技术
platforms: [all]
severity_hint: 按实际影响评估（原难度：advanced）
tags: [portswigger, deep-dive, exploitation, zero-day, lab-solutions]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/deep-dive-labs/essential-skills/SKILL.md
license: Apache-2.0（仓库 LICENSE）
author: 未署名（上游仓库）
---

# 核心技能 — 深度剖析

> **深度剖析实验手册** — 覆盖每个 PortSwigger 实验变体，附带精确 Payload、
> 绕过技巧与零日扩展。🟢 学徒 🟡 从业者 🔴 专家

## 使用场景
- BSCP 认证备考
- 真实漏洞赏金狩猎
- 构建漏洞利用链

## 前置条件
- Burp Suite Professional
- 已配置代理的浏览器


## 工作流程
### 阶段 1：侦察
- 识别输入向量、参数与应用行为。
### 阶段 2：利用
- 应用标准实验 Payload。
### 阶段 3：零日升级
- 模糊测试过滤器、绕过 WAF，并与其他漏洞串联。

## 实验手册

### 实验 1：通过定向扫描快速发现漏洞 🟡 从业者
针对特定参数使用 Burp Scanner 的“Scan defined insertion points”功能，而不是执行完整的爬取与扫描——后者耗时过长。将单个请求发送到 Intruder 或 Scanner，只选中特定参数（例如 XML 节点内部），以扫描 XXE 或 SQLi 等漏洞。 

零日提示：与完整的自动化扫描相比，定向扫描能最大限度减少噪声以及烧掉账号的风险。
---

### 实验 2：扫描非标准数据结构 🟡 从业者
在处理自定义或非标准数据（例如定制的二进制格式或深层 JSON 编码）时，使用 JSON Web Tokens (JWT) 之类的 Burp 扩展，或构建自定义 BApp。如果标准插入点不起作用，使用“Bypass WAF”或“Hackvertor”扩展，在 Scanner Payload 离开 Burp 之前自动对其进行编码。

零日提示：应用往往能正确净化标准表单数据，却未能将同样的净化逻辑应用于 Base64 编码或自定义分隔的数据结构。
---


## 关键概念
| 概念 | 描述 |
|---------|-------------|
| PortSwigger 向量 | 针对各类漏洞的标准化方法。 |
| Payload 编码 | 修改 Payload 以绕过基于简单字符串匹配的 WAF。 |


## 输出格式
```
漏洞深度剖析报告
==============================
目标向量：[端点]
绕过技巧：[绕过方式说明]
使用的 Payload：[Payload]
影响说明：[影响]
```

## 🔵 蓝队
- 部署健壮的 WAF 规则以检测异常。
- 监控日志中的异常访问模式。

## 🛡️ 修复与缓解策略
- **输入校验：** 对所有输入进行净化与严格的类型检查。
- **最小权限：** 约束组件的执行边界。


## 📚 共享资源
> 关于适用于所有漏洞类别的跨领域方法论，请参阅：
> - [`_shared/references/elite-chaining-strategy.md`](../_shared/references/elite-chaining-strategy.md) — 漏洞利用链方法论与高赏金链式组合模式
> - [`_shared/references/elite-report-writing.md`](../_shared/references/elite-report-writing.md) — 面向 HackerOne 优化的报告写作、CWE 快速参考
> - [`_shared/references/real-world-bounties.md`](../_shared/references/real-world-bounties.md) — 按漏洞类别整理的已披露真实赏金案例

## 参考资料
- [PortSwigger Labs](https://portswigger.net/web-security/all-labs)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/deep-dive-labs/essential-skills/SKILL.md)
> 作者：未署名（上游仓库）；许可证：Apache-2.0（仓库 LICENSE）
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
