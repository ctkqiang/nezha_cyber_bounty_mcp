---
name: graphql-introspection-abuse
title: GraphQL Introspection 滥用
description: 利用启用了 Introspection 功能且配置不当的 GraphQL 端点。通过运行大规模 introspection 查询，攻击者可以可靠地提取整个 API 模式（schema），揭示隐藏功能、未文档化的查询/变更以及敏感数据结构，以供进一步利用。
platforms: [all]
severity_hint: 按实际影响评估（原难度：beginner）
tags: [web-security, graphql, introspection, api, bug-hunting, discovery]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/web-vulnerabilities/graphql-introspection-abuse/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# GraphQL Introspection 滥用

## 使用场景
- 在 Web 渗透测试或漏洞赏金中遇到 GraphQL 端点（常见于 `/graphql`、`/api/graphql`、`/v1/graphql`）时。
- 当你需要系统地梳理复杂的 API 后端，寻找前端应用未暴露的管理变更或隐藏字段时。


## 前置条件
- 来自漏洞赏金项目的授权范围与目标 URL
- 已配置浏览器代理的 Burp Suite Professional（或 Community）
- 熟悉 OWASP Top 10 与常见 Web 漏洞类别
- 用于模糊测试与枚举的 SecLists 字典

## 工作流程

### 阶段 1：识别 GraphQL

```text
# 概念：1. ```

### 阶段 2：Introspection 查询

```graphql
# 概念：query IntrospectionQuery {
  __schema {
    queryType { name }
    mutationType { name }
    subscriptionType { name }
    types {
      ...FullType
    }
    directives {
      name
      description
      locations
      args {
        ...InputValue
      }
    }
  }
}

fragment FullType on __Type {
  kind
  name
  description
  fields(includeDeprecated: true) {
    name
    description
    args {
      ...InputValue
    }
    type {
      ...TypeRef
    }
    isDeprecated
    deprecationReason
  }
  inputFields {
    ...InputValue
  }
  interfaces {
    ...TypeRef
  }
  enumValues(includeDeprecated: true) {
    name
    description
    isDeprecated
    deprecationReason
  }
  possibleTypes {
    ...TypeRef
  }
}

fragment InputValue on __InputValue {
  name
  description
  type { ...TypeRef }
  defaultValue
}

fragment TypeRef on __Type {
  kind
  name
  ofType {
    kind
    name
    ofType {
      kind
      name
      ofType {
        kind
        name
        ofType {
          kind
          name
          ofType {
            kind
            name
            ofType {
              kind
              name
              ofType {
                kind
                name
              }
            }
          }
        }
      }
    }
  }
}
```

### 阶段 3：分析模式

```text
# 1. 2. 3. ```

#### 决策点 🔀
```mermaid
flowchart TD
    A[发送 Introspection superbly ] --> B{数据 ]}
    B -->|是| C[可视化 ]
    B -->|否| D[Brute properly ]
    C --> E[测试 ]
```


## 🔵 蓝队检测与防御
- **在生产环境禁用 Introspection**：**速率限制与查询成本分析**：关键概念
| 概念 | 描述 |
|---------|-------------|
## 输出格式
```
Graphql Introspection Abuse —— 评估报告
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
- HackerOne：[如何利用 GraphQL](https://www.hackerone.com/ethical-hacker/how-exploit-graphql)
- PayloadAllTheThings：[GraphQL 注入](https://github.com/swisskyrepo/PayloadsAllTheThings/tree/master/GraphQL%20Injection)
- PortSwigger：[GraphQL API 漏洞](https://portswigger.net/web-security/graphql)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/web-vulnerabilities/graphql-introspection-abuse/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
