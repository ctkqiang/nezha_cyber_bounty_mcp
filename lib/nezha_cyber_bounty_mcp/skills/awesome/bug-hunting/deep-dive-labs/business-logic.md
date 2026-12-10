---
name: Business Logic Vulnerabilities — Complete Deep Dive
title: 业务逻辑漏洞 — 完整深度解析
description: 完整的 PortSwigger 深度解析，包含每个实验变体的精确 Payload，以及零日技术。
platforms: [all]
severity_hint: 按实际影响评估（原难度：advanced）
tags: [portswigger, deep-dive, exploitation, zero-day, lab-solutions]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/deep-dive-labs/business-logic/SKILL.md
license: Apache-2.0（仓库 LICENSE）
author: 未署名（上游仓库）
---

# 业务逻辑漏洞 — 完整深度解析

> **深度解析实验手册** —— 每个 PortSwigger 实验变体，包含精确 Payload、
> 绕过技术与零日扩展。🟢 学徒 🟡 从业者 🔴 专家

## 使用场景
- BSCP 认证备考
- 真实漏洞赏金狩猎
- 构建利用链
- 理解绕过技术

## 前置条件
- Burp Suite Professional
- Burp Collaborator / interactsh
- 已配置代理的浏览器


## 工作流程
### 阶段 1：侦察
- 识别输入向量、参数与应用行为。
### 阶段 2：利用
- 应用标准实验 Payload。
### 阶段 3：零日升级
- 模糊测试过滤器、绕过 WAF，并与其他漏洞链式组合。

## 实验手册

### 实验 1：过度的客户端信任 🟢 学徒
拦截购买请求，将 `price=100` 改为 `price=1`。服务器信任客户端发送的价格。
---

### 实验 2：高层逻辑漏洞 🟡 从业者
设置 `quantity=-1` → 总价为负。或者将数量设得极高使其回绕（整数溢出）→ 价格变为负数。
---

### 实验 3：不一致的安全控制 🟡 从业者
使用攻击者邮箱注册，然后将邮箱改为 `@dontwannacry.com` 以获得管理员访问权限。
---

### 实验 4：有缺陷的业务规则 🟡 从业者
在两个优惠券代码之间交替：NEWCUST5 → SIGNUP30 → NEWCUST5 → SIGNUP30。系统只封锁连续重复项。
---

### 实验 5：低层逻辑缺陷 🟡 从业者
持续增加数量直到价格整数溢出超过 MAX_INT → 回绕为负数。再添加足够数量使总价变为较小的正数。
---

### 实验 6：异常输入处理 🟡 从业者
255+ 字符的邮箱：`attacker@verylongstring...dontwannacry.com` —— 邮箱被截断为 255 个字符，域名变为 `@dontwannacry.com`。
---

### 实验 7：双用途端点上的弱隔离 🟡 从业者
密码修改端点：完全移除 `current-password` 参数。管理员功能并不要求该参数。
---

### 实验 8：工作流程校验不足 🟡 从业者
添加商品后，直接跳到订单确认：`POST /cart/order-confirmation`，而不经过支付流程。
---

### 实验 9：认证绕过——有缺陷的状态机 🟡 从业者
登录后丢弃角色选择请求 → 默认角色 = 管理员。
---

### 实验 10：无限金钱 🟡 从业者
用折扣码购买礼品卡 → 兑换礼品卡 → 净收益为正 → 通过 Burp 宏/会话处理规则重复操作。
---

### 实验 11：认证绕过——加密预言机 🔴 专家
利用填充预言机或加密/解密端点伪造管理员会话 Cookie。
---

### 实验 12：电子邮件解析差异 🔴 专家
```
attacker@dontwannacry.com%00@normal.com
```
后端处理第一个邮箱（空字节之前），前端校验第二个。
---


## 蓝队检测
- 监控访问日志中的异常 Payload。
- 在适用处实施严格的输入校验与参数化查询。
- 创建掩盖通用攻击模式的 WAF 规则。

## 零日研究
当标准技术失败时：
1. 识别过滤器/WAF
2. 使用 Burp Intruder 自定义字典进行模糊测试
3. 在 GitHub/Twitter 上搜索新的绕过方法
4. 与其他漏洞链式组合以进行升级
5. 尝试编码变体：URL、双重 URL、Unicode、十六进制


## 关键概念
| 概念 | 描述 |
|---------|-------------|
| PortSwigger 向量 | 针对漏洞类别的标准化方法。 |
| Payload 编码 | 修改 Payload 以绕过基础的字符串匹配 WAF。 |


## 输出格式
```
漏洞深度解析报告
==============================
目标向量：[端点]
绕过技术：[绕过方法说明]
使用的 Payload：[Payload]
影响说明：[影响]
```

## 🔵 蓝队
- 部署健壮的 WAF 规则以检测异常。
- 监控日志中的异常访问模式。

## 🛡️ 修复与缓解策略
- **输入验证：** 对所有输入进行净化并严格进行类型检查。
- **最小权限：** 约束组件执行边界。


## 📚 共享资源
> 关于适用于所有漏洞类别的跨领域方法论，请参阅：
> - [`_shared/references/elite-chaining-strategy.md`](../_shared/references/elite-chaining-strategy.md) — 漏洞利用链方法论与高赏金链式组合模式
> - [`_shared/references/elite-report-writing.md`](../_shared/references/elite-report-writing.md) — 面向 HackerOne 优化的报告写作、CWE 快速参考
> - [`_shared/references/real-world-bounties.md`](../_shared/references/real-world-bounties.md) — 按漏洞类别整理的已披露真实赏金案例

## 参考资料
- [PortSwigger Labs](https://portswigger.net/web-security/all-labs)
- [PayloadsAllTheThings](https://github.com/swisskyrepo/PayloadsAllTheThings)
- [HackTricks](https://book.hacktricks.xyz/)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/deep-dive-labs/business-logic/SKILL.md)
> 作者：未署名（上游仓库）；许可证：Apache-2.0（仓库 LICENSE）
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
