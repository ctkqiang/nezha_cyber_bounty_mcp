---
name: auth-bypass
title: 认证绕过与会话缺陷
platforms: [butian, cnvd, tencent, xiaomi, kuaishou, alibaba, bytedance, baidu, jd, didi]
severity_hint: 高危~严重
tags: [认证, 会话, JWT, OAuth, 密码重置]
---

# 认证绕过与会话缺陷

## 适用场景

登录/注册、找回密码、邮箱/手机换绑、2FA、OAuth/OIDC、SSO、JWT、验证码、邀请链接。

## 授权范围内验证思路

1. 密码重置：检查 token 是否可预测、是否与账号绑定、是否一次有效、是否受 Host 头污染影响。
2. 认证绕过：
   - 路径归一化（`/admin` → `/admin/`、`/%2e%2e/`、分号、大小写）绕过中间件。
   - 方法篡改（GET→POST、`X-HTTP-Method-Override`）。
   - JWT：`alg:none`、RS256→HS256 混淆、弱密钥（仅离线字典）、`kid` 注入。
3. 会话：登录后是否轮换 session；登出/改密后旧会话是否失效；Cookie 是否 HttpOnly/Secure/SameSite。
4. OAuth：`redirect_uri` 校验、state 缺失、账号绑定 CSRF。
5. 邮箱/手机换绑是否要求二次验证（这是常见 ATO 入口）。

## 高危信号

- 无密码即可登录他人账号（重置 token 泄露/可枚举）。
- JWT 可伪造为管理员。
- 改密后旧会话仍有效。
- OAuth 账号绑定无 CSRF 防护，可绑定攻击者身份。

## 报告要点

- 用两个测试账号证明接管链路；不要动真实用户。
- 写清前置条件、请求序列、最终效果（能否登录/接管）。
- 修复建议：服务端强制鉴权、token 随机且一次性、会话轮换、2FA step-up、redirect_uri 白名单。

## 平台提示

- 账号接管类（ATO）通常高危以上；必须真实证明接管，而非仅“理论可行”。
- 补天对“仅越权到后台但无敏感数据”可能降级。
