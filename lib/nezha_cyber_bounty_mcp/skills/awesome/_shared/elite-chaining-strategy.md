---
name: references
title: 🏆 精英链式利用策略（前 1% 猎手方法论）
platforms: [all]
severity_hint: 按实际影响评估（原难度：未标注）
tags: []
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/_shared/references/elite-chaining-strategy.md
license: Apache-2.0（仓库 LICENSE）
author: 未署名（上游仓库）
---

# 🏆 精英链式利用策略（前 1% 猎手方法论）

> **核心原则**：单个发现是一份 500 美元的报告。一条链式利用是一份 50,000 美元的报告。
> 前 1% 的猎手会在单个目标上投入 40 小时以上，比构建它的开发者更了解它。
> 他们自动化的是发现过程，而不是利用过程。

## “架构师”与“扫描器”思维

- ❌ **扫描器思维**：在 10,000 个子域名上运行 nuclei，提交第一个命中结果 → 重复项
- ✅ **架构师思维**：花两周时间绘制**一个**应用的业务逻辑、RBAC 模型
  与集成接缝 → 找到任何扫描器永远找不到的东西

## 链式利用决策树

```mermaid
graph TD
    A[发现漏洞] --> B{严重程度？}
    B -->|低/信息| C[它能否为侦察提供条件？]
    B -->|中| D[它能否提升访问权限？]
    B -->|高/严重| E[立即记录并编写 PoC]
    C -->|是| F[链式组合：信息泄露 → 定向攻击]
    C -->|否| G[记录但降低优先级]
    D -->|是| H[链式组合：中危 + 提权 = 严重]
    D -->|否| I[若影响明确则单独提交]
    F --> J[重新评估组合后的严重程度]
    H --> J
    E --> K[测试横向移动潜力]
    J --> L[编写包含完整攻击链的合并报告]
    K --> L
```

## 常见高回报利用链

| 链式模式 | 典型赏金 | 示例 |
|--|--|--|
| SSRF → 云元数据 → IAM 密钥 | $15,000-$50,000 | Webhook URL → AWS 凭据 → S3 数据 |
| 开放重定向 → OAuth 令牌窃取 | $5,000-$15,000 | 登录重定向 → 窃取授权码 |
| IDOR + GraphQL 内省 | $3,000-$10,000 | 枚举用户 → 访问任意账户 |
| 竞态条件 → 财务影响 | $10,000-$30,000 | 重复使用礼品卡 → 无限资金 |
| XSS → 通过 Cookie 窃取实现账户接管 | $2,000-$8,000 | 管理页面上的存储型 XSS → 会话劫持 |
| 信息泄露 → API 密钥复用 | $5,000-$20,000 | JS 文件 → 硬编码 API 密钥 → 管理员访问 |

## 关键原则：自动化发现，而非利用

最有价值的利用链并不来自扫描——它来自深入的理解。绘制应用的业务逻辑，理解其认证流程，并找出开发者忽视的组件之间的接缝。

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/_shared/references/elite-chaining-strategy.md)
> 作者：未署名（上游仓库）；许可证：Apache-2.0（仓库 LICENSE）
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
