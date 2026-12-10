---
name: xss
title: 跨站脚本（XSS）
platforms: [butian, cnvd, tencent, xiaomi, kuaishou, alibaba, bytedance, baidu, jd, meituan, netease]
severity_hint: 低危~高危（视触发面与权限）
tags: [XSS, 前端, 注入]
---

# 跨站脚本

## 适用场景

搜索回显、个人资料、评论/弹幕、客服会话、导出 HTML、富文本编辑器、URL 参数回显、postMessage 消息处理。

## 授权范围内验证思路

1. 先判断输出上下文：HTML 文本、属性、JS 字符串、URL、CSS。
2. 用无副作用 payload 证明执行：`<svg/onload=alert(document.domain)>`、`"><img src=x onerror=alert(1)>`。
3. 存储型 XSS 用测试账号写入，确认其他账号/管理端可见；**不向真实用户投放**。
4. DOM XSS 跟踪 `location`、`innerHTML`、`eval`、`document.write` 等 sink，确认 source→sink 链路。
5. CSP 存在时先看是否可绕过（JSONP、unsafe-inline、可信 CDN），不要盲目堆 payload。

## 高危信号

- 管理后台可见的存储型 XSS（可打管理员 Cookie/操作）。
- 登录/支付页面反射型 XSS。
- postMessage 无 origin 校验导致跨站消息注入。
- Markdown/富文本白名单绕过（`javascript:`、SVG、MathML）。

## 报告要点

- 说明注入点、上下文、payload、触发路径。
- 存储型需写清“谁写入、谁触发、影响哪些角色”。
- 提供浏览器版本与截图；敏感 Cookie 打码。
- 修复建议：按上下文输出编码、CSP、富文本净化（DOMPurify）、HttpOnly。

## 平台提示

- 纯 self-XSS、需要用户粘贴代码的 DOM XSS 多数平台不收。
- 补天/TSRC 等对“仅弹窗”的低危 XSS 可能降级，尽量证明可打管理员或结合 CSRF。
