---
name: 2fa-multi-factor-bypass
title: 2FA / MFA 绕过
description: 利用多因素认证（MFA/2FA）实现中普遍存在的逻辑缺陷，完全绕过二次认证挑战。技术包括响应操纵、Referer 伪造、Token 重用以及可预测的备用码。
platforms: [all]
severity_hint: 按实际影响评估（原难度：intermediate）
tags: [web-security, 2fa, mfa, bug-hunting, logical-flaw, authentication]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/logic-flaws/2fa-bypass/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# 2FA / MFA 绕过

## 使用场景
- 当审计实现了短信、认证器应用（TOTP）或基于邮件的 2FA 的 Web 或移动应用的认证流程时。
- 用于演示拥有已泄露主凭据（用户名/密码）的攻击者，如何因业务逻辑缺陷或服务端状态管理问题而绕过第二层防御。


## 前置条件
- 来自漏洞赏金项目的授权范围与目标 URL
- 已配置浏览器代理的 Burp Suite Professional（或 Community）
- 熟悉 OWASP Top 10 与常见 Web 漏洞类别
- 用于模糊测试与枚举的 SecLists 字典

## 工作流程

### 阶段 1：理解 2FA 实现缺陷

```text
# 概念：2FA 本应是一道不可破解的数学屏障 然而，开发者常常
# 把逻辑实现为 常见缺陷：
# 1. 响应操纵：修改服务器返回的布尔响应。
# 2. 状态码操纵：把 401 Unauthorized 改成 200 OK 3. 直接对象引用（认证不完整）：导航 4. Token 重用/可预测性： 5. 缺少速率限制： ```

### 阶段 2：通过响应操纵进行利用

```http
# 概念：服务器会发送一个布尔值，指示 2FA 验证码是否正确 1. 拦截（攻击者输入错误的验证码：000000） POST /api/v1/2fa/verify HTTP/1.1
Host: target.com
{"code": "000000"}

# 2. 原始响应 HTTP/1.1 401 Unauthorized
{"success": false, "message": "Invalid code"}

# 3. 操纵（使用 Burp Suite 的 "Match and Replace" 或手动拦截）
HTTP/1.1 200 OK
{"success": true, "message": "Authenticated"}

# 结果 如果前端独占处理 2FA 状态 ```

### 阶段 3：通过直接路由绕过进行利用（状态不匹配）

```http
# 概念：有时，在验证密码之后，服务器会在要求完成 2FA 之前就设置主会话 Cookie 1. 登录 POST /login HTTP/1.1
{"username": "victim", "password": "Password1!"}

# 响应 HTTP/1.1 302 Found
Set-Cookie: session_id=abc123validthing;
Location: /2fa-challenge

# 2. 绕过 不跟随重定向，而是直接 GET /dashboard HTTP/1.1
Host: target.com
Cookie: session_id=abc123validthing;

# 结果 ```

### 阶段 4：通过 Token 猜测 / 暴力破解进行利用

```text
# 概念 如果一个站点 ```

#### 决策点 🔀
```mermaid
flowchart TD
    A[Compromise ] --> B[Encounter 2FA Challenge ]
    B --> C{Does ]}
    C -->|Yes| D[Test ]
    C -->|No| E[Check D --> F[Bypass ]
```

## 🔵 蓝队检测与防御
- **服务端校验**：确保 **速率限制（严格）**：实施 **状态流强制**：服务器 关键概念
| 概念 | 描述 |
|---------|-------------|
## 输出格式
```
2FA 绕过 — 评估报告
============================================================
目标：[目标标识]
评估人员：[操作员姓名]
日期：[评估日期]
范围：[授权范围]
MITRE ATT&CK：[相关技术 ID]

发现摘要：
  [发现 1]：[严重程度] — [简要描述]
  [发现 2]：[严重程度] — [简要描述]

详细结果：
  阶段 1：[阶段名称]
    - 结果：[结果]
    - 证据：[截图/日志引用]
    - 影响：[业务影响评估]

  阶段 2：[阶段名称]
    - 结果：[结果]
    - 证据：[截图/日志引用]
    - 影响：[业务影响评估]

风险评级：[严重/高/中/低/信息]
建议：
  1. [立即修复步骤]
  2. [长期加固措施]
  3. [监控/检测改进]
```


## 💰 行业赏金支付统计（2024-2025）

| 公司/平台 | 支付总额 | 单笔最高 | 年份 |
|-----------------|------------|---------------|------|
| **Google VRP** | $17.1M | $250,000（CVE-2025-4609 Chrome 沙箱逃逸） | 2025 |
| **Microsoft** | $16.6M | （未披露） | 2024 |
| **Google VRP** | $11.8M | $100,115（Chrome MiraclePtr 绕过） | 2024 |
| **HackerOne（全部项目）** | $81M | $100,050（加密货币公司） | 2025 |
| **Meta/Facebook** | $2.3M | 最高 $300K（移动端代码执行） | 2024 |
| **Crypto.com（HackerOne）** | $2M 项目 | 最高 $2M | 2024 |
| **1Password（Bugcrowd）** | 最高 $1M | $1M（Bugcrowd 历史最高） | 2024 |
| **Samsung** | 最高 $1M | $1M（严重移动端缺陷） | 2025 |

**关键结论**：仅 Google 一家在 2025 年就支付了 $17.1M——同比增长 40%。Microsoft 支付了 $16.6M。
行业支付在增加，而不是减少。HackerOne 上严重级漏洞的平均赏金：$3,700（2023 年）。


## 📚 共享资源
> 关于适用于所有漏洞类别的跨领域方法论，请参阅：
> - [`_shared/references/elite-chaining-strategy.md`](../_shared/references/elite-chaining-strategy.md) — 漏洞利用链方法论与高赏金链式组合模式
> - [`_shared/references/elite-report-writing.md`](../_shared/references/elite-report-writing.md) — 面向 HackerOne 优化的报告写作、CWE 快速参考
> - [`_shared/references/real-world-bounties.md`](../_shared/references/real-world-bounties.md) — 按漏洞类别整理的已披露真实赏金案例

## 参考资料
- PortSwigger：[Multi-factor authentication vulnerabilities](https://portswigger.net/web-security/authentication/multi-factor)
- OWASP：[Testing for Weak Authentication](https://owasp.org/www-project-web-security-testing-guide/latest/4-Web_Application_Security_Testing/04-Authentication_Testing/01-Testing_for_Credentials_Transported_over_an_Encrypted_Channel)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/logic-flaws/2fa-bypass/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
