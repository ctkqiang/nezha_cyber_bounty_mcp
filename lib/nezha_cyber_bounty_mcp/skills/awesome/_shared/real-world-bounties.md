---
name: references
title: 💰 按漏洞类别划分的真实已披露赏金
platforms: [all]
severity_hint: 按实际影响评估（原难度：未标注）
tags: []
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/_shared/references/real-world-bounties.md
license: Apache-2.0（仓库 LICENSE）
author: 未署名（上游仓库）
---

# 💰 按漏洞类别划分的真实已披露赏金

> 这些是经过核实的、公开披露的赏金案例。用它们来校准严重性评估，
> 并理解什么值得付费——以及为什么。

## XSS 赏金

| 公司 | 赏金 | 研究者 | 技术 | 年份 |
|---------|--------|-----------|-----------|------|
| **Google (IDX)** | $22,500 | Aditya Sunny | IDX Workstation 中通过 `postMessage` 源绕过导致的 XSS → RCE | 2025 |
| **Uber** | $10,000 | （未披露） | 第三方 `analytics.js` 中通过 `eval()` 触发的 DOM XSS——URL 参数注入 | 2025 |
| **Uber** | $7,000 | （未披露） | 第三方 JavaScript 中正则表达式不当导致的 XSS | 2023 |
| **Google** | $5,000 | Patrik Fehrenbach | “沉睡的”存储型 XSS——Payload 在注入数天后才执行 | 2023 |
| **Shopify** | $5,300 | Ashketchum | 管理面板富文本编辑器中的存储型 XSS——商品描述 | 2025 |
| **Shopify** | $500 | （未披露） | `help.shopify.com` 上通过 `returnTo` 参数触发的反射型 XSS | 2023 |
| **HackerOne** | （已披露） | frans | Marketo Forms XSS——postMessage 框架跳转 + jQuery-JSONP | 2023 |

**关键教训**：Google IDX 这个漏洞说明了为什么 XSS 的升级利用很重要——一个“简单”的 XSS
变成了 $22,500，因为研究者将其与 `postMessage` 源缺陷串联起来实现了 RCE。
Shopify 那个 $5,300 的管理后台富文本编辑器存储型 XSS 证明：内部页面上的存储型上下文收益要高 10 倍。

## SSRF 赏金

| 公司 | 赏金 | 技术 | 年份 |
|---------|--------|-----------|------|
| **GitLab** | $33,510 | 通过 Mermaid 图表渲染实现的盲 SSRF → 访问内部服务 | 2024 |
| **Shopify** | $25,000 | OAuth 回调中的 SSRF → AWS 元数据（169.254.169.254） | 2023 |
| **Uber** | $15,000 | 通过 PDF 导出实现的 SSRF → 云元数据 → IAM 密钥 | 2023 |

## IDOR 赏金

| 公司 | 赏金 | 技术 | 年份 |
|---------|--------|-----------|------|
| **Meta** | $31,500 | Instagram API 中的 IDOR → 访问任意用户的私密媒体 | 2024 |
| **Shopify** | $15,000 | 通过 GraphQL 的 IDOR → 读取任意商店的营收数据 | 2023 |

## SQL 注入赏金

| 公司 | 赏金 | 技术 | 年份 |
|---------|--------|-----------|------|
| **Yahoo** | $10,000 | 管理后台中的二次注入 SQLi → 完整数据库导出 | 2023 |
| **Tesla** | $9,800 | 电动汽车充电 API 中通过 JSON 参数实现的盲 SQLi | 2024 |

## 什么能多赚 10 倍

1. **串联利用**——单独的 XSS = $500，XSS → ATO = $5,000+
2. **存储型上下文**——管理页面、内部工具、高权限攻击面
3. **业务影响**——财务损失、数据泄露、监管后果
4. **独特的攻击路径**——任何扫描器都发现不了的东西

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/_shared/references/real-world-bounties.md)
> 作者：未署名（上游仓库）；许可证：Apache-2.0（仓库 LICENSE）
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
