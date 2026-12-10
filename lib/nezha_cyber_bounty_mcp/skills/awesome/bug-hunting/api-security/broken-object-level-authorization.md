---
name: broken-object-level-authorization
title: 对象级授权缺失（BOLA/IDOR）
description: 在 API 架构中识别并利用对象级授权缺失（BOLA），历史上称为不安全的直接对象引用（IDOR）。这是一种极其常见且严重的缺陷：API 未能校验当前已认证用户是否真正拥有或保留对特定请求的数据库资源（ID）的权限。
platforms: [all]
severity_hint: 按实际影响评估（原难度：beginner）
tags: [bola, idor, authorization-bypass, api-security, bug-hunting, web-vulnerabilities]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/api-security/broken-object-level-authorization/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# 对象级授权缺失（BOLA/IDOR）

## 使用场景
- 在测试于 URI 路径中使用用户 ID、发票号码或 UUID 执行操作的 REST API 时（例如 `/api/users/12` 或 `/api/invoice/ABC-123`）。
- 当操作在 POST/PUT 请求体或查询参数中引用对象主键时。
- 根据 OWASP Top 10 API Security Project，这是 API 中的 **#1 漏洞**。始终要反复测试它。


## 前置条件
- 来自漏洞赏金项目的授权范围与目标 URL
- 已配置浏览器代理的 Burp Suite Professional（或 Community）
- 熟悉 OWASP Top 10 与常见 Web 漏洞类别
- 用于模糊测试与枚举的 SecLists 字典

## 工作流程

### 阶段 1：识别资源标识符

```http
# 概念：我们必须找出 API 在何处依赖标识符来获取、更新或删除数据。

# 仔细查看返回 200 OK 状态码的端点：
GET /api/v1/receipts/904                   （路径变量）
POST /api/v1/messages?conversation_id=643  （查询参数）
{"user_id": 99, "action": "delete"}        （JSON 请求体）

# 威胁：如果我是用户 99，我能否仅仅输入“100”就读取用户 100 的数据？
```

### 阶段 2：系统性执行（双账户测试）

```text
# 概念：绝不要通过盲目测试任意 ID 来验证 BOLA！你可能会删除或修改
# 真实的生产用户。务必在你控制的两个账户之间测试：“攻击者”与“受害者”。

# 1. 准备阶段
#   创建账户 A（攻击者）：id = 100
#   创建账户 B（受害者）：id = 200
#   使用账户 B 发布一张私密图片。记下图片 ID（例如 pic_id=555）。

# 2. 攻击执行
#   登录账户 A（攻击者）。
#   拦截获取账户 A 图片的请求：
    GET /api/photos/100 HTTP/1.1
    Authorization: Bearer <Attacker_Session>

# 3. 操纵
#   将路径 ID 改为受害者的 ID（或受害者的图片 ID）：
    GET /api/photos/200 HTTP/1.1
    # 或
    DELETE /api/photo/555 HTTP/1.1

# 4. 结果验证
#   如果服务器返回 HTTP 200 OK 并返回受害者 B 的敏感数据，则 BOLA 缺陷被完全确认。
```

### 阶段 3：绕过薄弱的 BOLA 防御

```text
# 概念：开发者会尝试实施保护，但往往只是实现了逻辑路由缺陷。

# 1. 参数污染（HPP）
# 传入数组或重复的 ID 以混淆后端过滤器。
GET /api/profile?user_id=100&user_id=200
GET /api/profile?user_id[]=100&user_id[]=200

# 2. 将 ID 加入请求体
# 如果路径 `GET /api/profile/100` 阻止了 BOLA，那么改为在 JSON 请求体中添加 ID 参数会怎样？
GET /api/profile/100
{"user_id": 200}
# 有时后端解析器会用未验证的 JSON 请求体变量覆盖已验证的路径变量。

# 3. 方法替换（REST 滥用）
# `PUT /api/resource/200` 可能触发 BOLA 检查。那么 `POST /api/resource/200` 呢？`PATCH` 呢？

# 4. JSON Content-Type 走私
# 将 `Content-Type: application/json` 改为 `Content-Type: application/xml` 或 `multipart/form-data`。
# 后端另一个 XML 解析库可能会完全跳过 BOLA 授权函数。
```

### 阶段 4：使用 'Autorize' 自动化

```text
# 概念：对 500 个端点手动执行此操作是不可能的。使用 Burp Suite 扩展 "Autorize"。

# 1. 获取账户 B（受害者 / 低权限）的 cookies/headers。
# 2. 将 headers 粘贴到 Autorize 扩展面板中。
# 3. 使用账户 A（攻击者 / 高权限）浏览应用程序。
# 4. Autorize 将捕获账户 A 发出的每个请求，剥离账户 A 的 cookies，注入账户 B 的 cookies，并重放该请求。
# 5. 查看 Autorize 仪表板：如果本应属于账户 A 的请求在使用账户 B 的会话时成功，你就发现了一个自动化的 BOLA/IDOR 缺陷！
```

#### 决策点 🔀
```mermaid
flowchart TD
    A[识别对象引用 (user_id=12)] --> B[用账户 A 和账户 B 测试]
    B --> C{账户 A 是否返回账户 B 的数据？}
    C -->|是| D[高危：直接 BOLA 已确认]
    C -->|否（HTTP 401/403）| E[尝试绕过：HPP、方法切换、通配符]
    E --> F{绕过是否成功？}
    F -->|是| G[高危：复杂 BOLA 已确认]
    F -->|否| H[检查是否存在批量赋值，或转向 Autorize 扩展]
```


## 🔵 蓝队检测与防御
- **基于操作的授权**：仅有合法的会话令牌字符串是不够的。代码必须查询数据库以检查关系：`SELECT * FROM invoices WHERE id = :requested_id AND owner_id = :session_user_id`。每一次数据获取都必须执行这种双重校验。
- **UUID 不是防御**：将顺序 ID（1、2、3）换成 UUID（`3f84-ca9...`）可以阻止基本的强制枚举（快速猜测 ID）。然而，UUID 的实现本质上属于*隐晦式安全*。如果攻击者发现了该 UUID（例如泄露在论坛分享的 URL 中），BOLA 仍然允许他们破坏或读取数据。UUID 并不能完全消除 BOLA 漏洞。
- **集中式执行策略**：避免将授权逻辑写入每一个控制器函数端点。利用中间件、API 网关或框架级策略执行器（例如 Ruby 的 Pundit、Laravel 的 Policies），按数据模型请求动态处理规则。

## 关键概念
| 概念 | 描述 |
|---------|-------------|
| BOLA / IDOR | 对象级授权缺失 / 不安全的直接对象引用；利用授权检查未能验证请求用户是否正式拥有所请求底层对象 ID 的缺陷 |
| 顺序 ID | 按顺序生成的 ID（`id=12`、`id=13`）。高度脆弱，攻击者只需迭代数字即可遍历整个数据库 |
| UUID / GUID | 通用唯一标识符；128 位字符串，用于使端点无法被猜测，但在技术上并未解决底层的授权缺陷 |

## 输出格式
```
漏洞赏金报告：大范围 BOLA 导致 PII 泄露
===========================================================
漏洞：对象级授权缺失（BOLA）
严重程度：严重（CVSS 8.5）
目标：GET /api/v2/customer/documents/{doc_id}

描述：
主要的、高度敏感的客户文档端点主要使用顺序数据库标识符（例如 `/api.../documents/1045`）。

跨两个完全独立的已认证账户进行测试发现，该端点高度信任 URL 路径中引用的 `doc_id`，但未能充分确认该文档是否属于 Bearer 令牌中已认证的 `user_id`。

复现步骤：
1. 登录攻击者账户 `A`。
2. 确定账户 `A` 拥有文档 ID `990`。
3. 拦截获取你的安全文档的请求：`GET /api/v2/customer/documents/990`。
4. 在 Burp Repeater 中按顺序修改 `doc_id` 参数：`GET /api/v2/customer/documents/991`。
5. API 返回 `HTTP 200 OK`，暴露了拥有文档 991 的完全无关用户的 PDF 税务文件。

影响：
严重的机密性失效。利用自动化脚本，攻击者可以迭代数字 1 到 1,000,000，在不到一小时内立即抓取属于数百万平台用户的高度机密税务记录。
```


## 📚 共享资源
> 关于适用于所有漏洞类别的跨领域方法论，请参阅：
> - [`_shared/references/elite-chaining-strategy.md`](../_shared/references/elite-chaining-strategy.md) — 漏洞利用链方法论与高赏金链式组合模式
> - [`_shared/references/elite-report-writing.md`](../_shared/references/elite-report-writing.md) — 面向 HackerOne 优化的报告写作、CWE 快速参考
> - [`_shared/references/real-world-bounties.md`](../_shared/references/real-world-bounties.md) — 按漏洞类别整理的已披露真实赏金案例

## 参考资料
- OWASP：[API1:2023 Broken Object Level Authorization](https://owasp.org/API-Security/editions/2023/en/0x11-i1-broken-object-level-authorization/)
- PortSwigger：[Insecure direct object references (IDOR)](https://portswigger.net/web-security/access-control/idor)
- HackTricks：[IDOR / BOLA](https://book.hacktricks.xyz/pentesting-web/idor)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/api-security/broken-object-level-authorization/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
