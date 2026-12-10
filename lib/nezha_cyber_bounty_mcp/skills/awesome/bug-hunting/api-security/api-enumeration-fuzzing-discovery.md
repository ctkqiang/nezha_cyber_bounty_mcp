---
name: api-enumeration-fuzzing-discovery
title: API 枚举与发现
description: 系统性地发现隐藏的应用程序编程接口（API），挖掘未记录在案的端点（影子 API），并对参数进行模糊测试。将本技能作为 API 漏洞挖掘中关键的第一步，把基础的前端应用转化为一幅广阔的、已测绘的攻击面。
platforms: [all]
severity_hint: 按实际影响评估（原难度：intermediate）
tags: [api-security, bug-hunting, discovery, ffuf, swagger, graphql, fuzzing]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/api-security/api-enumeration-fuzzing-discovery/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# API 枚举与发现

## 使用场景
- 在启动 Web 应用渗透测试或漏洞赏金项目时。你必须找到驱动前端 React/Vue 应用的 API。
- 在搜寻“影子 API”（开发者忘记关闭的旧 `v1/` 端点）时。
- 在已知端点上寻找未记录在案的参数（例如隐藏的 `?admin=true` 查询）时。
- 在尝试定位被意外暴露的 API 文档（Swagger/OpenAPI）时。


## 前置条件
- 漏洞赏金项目提供的授权范围与目标 URL
- 已配置浏览器代理的 Burp Suite Professional（或 Community）
- 熟悉 OWASP Top 10 与常见 Web 漏洞类别
- 用于模糊测试与枚举的 SecLists 字典

## 工作流程

### 阶段 1：被动侦察（API 窥探）

```bash
# 思路：观察应用自身的通信。现代单页应用（SPA）
# 会不断向内部 API 发起 XHR/AJAX 请求。

# 1. Burp Suite 代理历史
# 正常浏览目标站点 5 分钟。在 Burp 历史记录中筛选 `/api/`。
# 记录类似这样的路径：`api.target.com/v2/users/123/profile`

# 2. JavaScript 源码分析（关键）
# 在前端 webpack 打包文件中搜索隐藏的 API 路由。
# 工具：x8（或使用 Burp 的站点地图手工完成）
cat subdomains.txt | waybackurls | grep "\.js" | xargs -n1 curl -s | grep -oE "api\/[a-zA-Z0-9\/_-]+"
```

### 阶段 2：主动端点爆破（模糊测试）

```bash
# 思路：利用大型字典猜测标准的、未被链接的 API 端点。

# 1. 使用 FFUF 爆破目录（使用 seclists/Discovery/Web-Content/api）
ffuf -w Web-Content/api/api-endpoints.txt -u https://api.target.com/v1/FUZZ -mc 200,401,403

# 2. 进阶 Kiterunner 利用
# Kiterunner 专为 API 发现而设计，使用真实 Swagger 路由数据集而非通用词汇。
kr scan https://api.target.com -w routes-large.kite

# 3. 寻找版本降级（影子 API）
# 如果 `/v3/users` 是安全的，就检查 `/v1/users` 或 `/v2/users`。旧版 API 往往缺少现代的认证机制。
```

### 阶段 3：搜寻 API 文档（Swagger/OpenAPI）

```bash
# 思路：开发者依赖 Swagger/OpenAPI 来记录端点。
# 他们经常忘记在生产环境中关闭它，从而暴露整个攻击面。

# 使用 FFUF 对常见文档路径进行模糊测试：
ffuf -w swagger-wordlist.txt -u https://api.target.com/FUZZ
# 常见命中：
# /api/docs
# /api/swagger/v1/swagger.json
# /openapi.yaml
# /graphql（GraphQL 端点通常支持内省，会返回整个 schema）

# 行动：如果找到 `swagger.json`，直接将其导入 Postman 或 Burp Suite。
# 你现在已经掌握了每个端点所要求的确切参数、请求头与方法。
```

### 阶段 4：参数与方法模糊测试

```bash
# 思路：识别端点只是战斗的一半。你必须找到会触发管理功能的
# 未记录在案的“隐藏”变量。

# 已识别的端点：POST /api/v1/user/update
# 正常参数：{"email": "user@test.com"}

# 1. 通过 FFUF 或 Arjun 进行参数模糊测试
Arjun -u https://api.target.com/api/v1/user/update -m GET
# 结果：Arjun 发现了隐藏参数 `is_admin`。

# 2. 方法模糊测试（RESTful 滥用）
# 如果 GET 请求用于读取用户，就测试 PUT 或 DELETE 会做什么。
# 开发者可能留下一个无需认证即可使用的 `DELETE /api/v1/users/500`。

# 3. Content-Type 走私
# 向期望 XML 的端点发送 JSON，或向期望 JSON 的端点发送 XML。解析器可能崩溃，从而暴露堆栈跟踪。
```

#### 决策点 🔀
```mermaid
flowchart TD
    A[Discover API Subdomain] --> B[Fuzz for Swagger/OpenAPI Docs]
    B -->|Found docs| C[Import to Postman. Map endpoints.]
    B -->|No Docs| D[Fuzz with Kiterunner/FFUF]
    D --> E{Identify working endpoints?}
    E -->|Yes| F[Method Fuzzing: GET/POST/PUT/DELETE]
    F --> G[Parameter Fuzzing: Search for ?admin=true or ?role=dev]
    E -->|No| H[Analyze frontend JS bundles for hardcoded routes]
```


## 🔵 蓝队检测与防御
- **API 网关**：让所有 API 流量都经由集中式 API 网关（例如 AWS API Gateway、Kong），强制执行严格的速率限制（抵御 Kiterunner/FFUF 爆破）。
- **在生产环境禁用 Swagger**：明确配置 CI/CD 流水线，从生产环境构建中剥离 `/docs` 与 `swagger.json` 的生成端点。
- **下线影子 API**：坚决为 `v1/` 与 `v2/` API 设定强制退役日期。让高度弃用的 API 保持可访问，会使系统暴露于遗留逻辑缺陷之下。

## 关键概念
| 概念 | 描述 |
|---------|-------------|
| 影子 API | 仍处于活动状态的、较早的、被放弃的或未记录在案的 API 端点，通常缺少现代安全补丁 |
| 模糊测试 | 自动向应用注入大量无效或异常数据，以发现映射关系或引发崩溃 |
| Swagger/OpenAPI | 一种描述 REST API 的标准格式（JSON 或 YAML），列出所有可用端点、可接受的参数及预期响应 |

## 输出格式
```
漏洞赏金报告：未记录在案的影子 API 暴露
===================================================
漏洞：信息泄露（API 文档）
严重程度：中（CVSS 5.3）
目标：GET /api/v1/swagger.json

描述：
生产 API 环境在 `/api/v1/swagger.json` 处暴露了完整的 OpenAPI/Swagger JSON 规范。该文档提供了整个 API 攻击面的高度结构化、全面的映射，其中包含此前未记录在案的内部管理端点（例如 `/api/v1/internal/admin/flush_cache`）。

复现步骤：
1. 访问 `https://api.target.com/api/v1/swagger.json`。
2. 观察下载的 450kb JSON 规范文件。
3. 将此 JSON 导入 Postman。
4. 攻击者此时已掌握利用这 50 个已映射后端端点所需的确切查询与参数结构。

影响：
虽然这不是直接的漏洞利用，但它属于关键的信息泄露，会大幅加速攻击者发现高危及严重级别的逻辑缺陷（如批量赋值或 BOLA）的能力。
```


## 💰 行业赏金赔付统计（2024-2025）

| 公司/平台 | 总赔付额 | 单笔最高 | 年份 |
|-----------------|------------|---------------|------|
| **Google VRP** | $17.1M | $250,000（CVE-2025-4609 Chrome 沙箱逃逸） | 2025 |
| **Microsoft** | $16.6M | （未披露） | 2024 |
| **Google VRP** | $11.8M | $100,115（Chrome MiraclePtr 绕过） | 2024 |
| **HackerOne（所有项目）** | $81M | $100,050（加密货币公司） | 2025 |
| **Meta/Facebook** | $2.3M | 最高 $300K（移动端代码执行） | 2024 |
| **Crypto.com（HackerOne）** | $2M 项目 | 最高 $2M | 2024 |
| **1Password（Bugcrowd）** | 最高 $1M | $1M（Bugcrowd 史上最高） | 2024 |
| **Samsung** | 最高 $1M | $1M（关键移动端缺陷） | 2025 |

**关键结论**：仅 Google 一家在 2025 年就支付了 $17.1M —— 同比增长 40%。Microsoft 支付了 $16.6M。
行业的投入在增加，而非减少。HackerOne 上的严重漏洞平均赏金：$3,700（2023 年）。


## 📚 共享资源
> 关于适用于所有漏洞类别的跨领域方法论，请参阅：
> - [`_shared/references/elite-chaining-strategy.md`](../_shared/references/elite-chaining-strategy.md) — 漏洞利用链方法论与高赏金链式组合模式
> - [`_shared/references/elite-report-writing.md`](../_shared/references/elite-report-writing.md) — 面向 HackerOne 优化的报告写作、CWE 快速参考
> - [`_shared/references/real-world-bounties.md`](../_shared/references/real-world-bounties.md) — 按漏洞类别整理的已披露真实赏金案例

## 参考资料
- OWASP：[API 安全 Top 10 - API9：不恰当的资产管理](https://owasp.org/API-Security/editions/2023/en/0x11-i9-improper-inventory-management/)
- Kiterunner：[上下文感知的 API 发现](https://github.com/assetnote/kiterunner)
- Arjun：[HTTP 参数发现套件](https://github.com/s0md3v/Arjun)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/api-security/api-enumeration-fuzzing-discovery/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
