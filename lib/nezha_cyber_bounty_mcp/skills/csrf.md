---
name: csrf
title: 跨站请求伪造（CSRF）
platforms: [butian, cnvd, tencent, xiaomi, kuaishou, alibaba, bytedance, jd, meituan, didi]
severity_hint: 中危~高危（视操作）
tags: [CSRF, 会话, 跨站]
---

# 跨站请求伪造

## 适用场景

改密、换绑邮箱/手机、转账/下单、添加管理员、OAuth 绑定、JSON API、WebSocket。

## 授权范围内验证思路

1. 找到状态变更请求，确认是否有 CSRF token、Origin/Referer 校验、SameSite Cookie。
2. 构造最小 PoC 页面（本地 HTML），用两个测试账号验证操作确实发生。
3. 特殊场景：
   - JSON CSRF：`Content-Type: text/plain` + 表单提交，观察服务端是否严格解析。
   - SameSite=Lax：利用同站子域/跳转绕过。
   - OAuth 绑定 CSRF：将攻击者第三方账号绑定到受害者。
4. 只做一次状态变更证明，随后恢复（如改回原邮箱）。

## 高危信号

- 换绑邮箱/手机无 CSRF 防护 → 可导向账号接管。
- 管理员添加/权限变更可 CSRF。
- OAuth 账号绑定无 state → 绑定攻击者身份。
- 支付/退款操作可跨站触发。

## 报告要点

- 提供 PoC HTML、请求、操作前后对比（测试账号）。
- 影响要写清“能替受害者完成什么操作”。
- 修复建议：CSRF token、SameSite=Lax/Strict、Origin 校验、敏感操作二次验证。

## 平台提示

- 单独“退出登录 CSRF”多数不收；需状态变更且有影响。
- 与 ATO 链结合时价值更高，报告中写清链路。
