---
name: graphql-introspection-abuse
title: GraphQL 内省滥用
description: 利用暴露的 GraphQL 内省端点来测绘整个 API schema。本技能详细说明如何提取可用的查询、变更、类型与字段，这极大有助于识别隐藏端点、失效的对象级授权（BOLA/IDOR）以及批量赋值漏洞。
platforms: [all]
severity_hint: 按实际影响评估（原难度：beginner）
tags: [graphql, introspection, reconnaissance, api-security, bug-hunting]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/apis/graphql-introspection-abuse/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# GraphQL 内省滥用

## 使用场景
- 在评估使用 GraphQL 的 Web 应用时的侦察阶段。
- 用于快速测绘 API 攻击面，而不必依赖暴力目录或端点枚举。
- 用于可视化 API schema，并识别可能存在漏洞的数据关系与管理类变更操作。


## 前置条件
- 来自漏洞赏金项目的授权范围与目标 URL
- 已配置浏览器代理的 Burp Suite Professional（或 Community）
- 熟悉 OWASP Top 10 与常见 Web 漏洞类别
- 用于模糊测试与枚举的 SecLists 字典

## 工作流程

### 阶段 1：识别 GraphQL 端点

常见端点包括 `/graphql`、`/api/graphql`、`/v1/graphql`、`/v2/graphql`，有时还有 `/gql`。

### 阶段 2：发送内省查询

标准的 GraphQL 内省查询会请求 `__schema` 字段。

```json
// 概念：请求 schema 元数据 {
  "query": "query IntrospectionQuery { __schema { queryType { name } mutationType { name } types { ...FullType } } } fragment FullType on __Type { kind name fields(includeDeprecated: true) { name args { ...InputValue } type { ...TypeRef } } } fragment InputValue on __InputValue { name type { ...TypeRef } defaultValue } fragment TypeRef on __Type { kind name ofType { kind name ofType { kind name } } }"
}
```

将该 POST 请求发送到端点：
```bash
# curl -X POST -H "Content-Type: application/json" -d '{"query":"\n    query IntrospectionQuery {\n      __schema {\n        queryType { name }\n        mutationType { name }\n        subscriptionType { name }\n        types {\n          ...FullType\n        }\n      }\n    }\n\n    fragment FullType on __Type {\n      kind\n      name\n      description\n      fields(includeDeprecated: true) {\n        name\n        args {\n          ...InputValue\n        }\n      }\n    }\n    fragment InputValue on __InputValue {\n      name\n    }\n  "}' http://target.local/graphql
```

### 阶段 3：分析 schema

如果内省已启用，服务器将返回一个包含整个 schema 结构的大型 JSON 响应。
使用工具来可视化并解析这些数据：
- **GraphQL Voyager**：将 JSON 响应粘贴到 GraphQL Voyager，以图形化方式绘制数据库关系。
- **InQL（Burp 扩展）**：自动检测内省查询，并在你的 Repeater 标签页中生成所有查询与变更的模拟结构。

### 阶段 4：绕过被禁用的内省

如果服务器返回语法错误或“GraphQL introspection is not allowed”，请检查是否存在部分内省，或使用字典攻击。
- **字段建议（Clairvoyance）**：如果你拼错字段，GraphQL 可能会提示 `Did you mean "email"?`。像 `Clairvoyance` 或 `GraphW00f` 这样的工具可以基于这些错误消息暴力破解并重建 schema。

#### 决策点 🔀
```mermaid
flowchart TD
    A[Discover /graphql Endpoint ] --> B{Introspection Enabled? ]}
    B -->|Yes| C[Send Full __schema Query ]
    B -->|No| D[Test Field Suggestion Errors ]
    C --> E[Map Queries/Mutations ]
    D -->|Errors exist| F[Brute-force Schema (Clairvoyance) ]
    D -->|No Errors| G[Manual Fuzzing ]
    E & F --> H[Hunt for IDOR / Logic Bugs ]
```


## 🔵 蓝队检测与防御
- **在生产环境禁用内省**：**禁用字段建议**：**实施速率限制与深度限制**：关键概念
| 概念 | 描述 |
|---------|-------------|
## 输出格式
```
Graphql Introspection Abuse — 评估报告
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


## 📚 共享资源
> 关于适用于所有漏洞类别的跨领域方法论，请参阅：
> - [`_shared/references/elite-chaining-strategy.md`](../_shared/references/elite-chaining-strategy.md) — 漏洞利用链方法论与高赏金链式组合模式
> - [`_shared/references/elite-report-writing.md`](../_shared/references/elite-report-writing.md) — 面向 HackerOne 优化的报告写作、CWE 快速参考
> - [`_shared/references/real-world-bounties.md`](../_shared/references/real-world-bounties.md) — 按漏洞类别整理的已披露真实赏金案例

## 参考资料
- PortSwigger：[GraphQL API 漏洞](https://portswigger.net/web-security/graphql)
- GitHub：[InQL Scanner](https://github.com/doyensec/inql)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/apis/graphql-introspection-abuse/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
