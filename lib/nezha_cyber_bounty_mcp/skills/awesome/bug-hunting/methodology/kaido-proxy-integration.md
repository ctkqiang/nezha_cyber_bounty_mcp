---
name: kaido-proxy-integration
title: Kaido（Caido）代理集成技能
description: 将 Kaido（Caido）代理与 Claude Code CLI 集成，用于自动化 HTTP 拦截、请求重放与漏洞扫描。基于 Critical Thinking 第 166 期。
platforms: [all]
severity_hint: 按实际影响评估（原难度：intermediate）
tags: [kaido, caido, proxy, http-interception, request-replay, traffic-analysis]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/methodology/kaido-proxy-integration/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# Kaido（Caido）代理集成技能

## 使用场景
- 当 Claude 需要通过 Kaido 代理拦截并分析 HTTP 流量时。
- 当针对目标端点自动化请求修改与重放攻击时。
- 当 Burp Suite 不可用、Kaido 是主要拦截代理时。

## 前置条件
- Kaido（Caido）运行于 `http://127.0.0.1:8080`
- 已启用 Kaido API（GraphQL 端点）
- 已安装 Claude Code CLI
- 目标在授权范围内

## 核心概念

> **“构建一个技能，告诉 Claude 如何与 Kaido 交互 —
> 拦截、重放、修改请求。”**
> — 第 166 期 [13:46]

## 工作流程

### 阶段 1：查询已拦截的流量（三级回退）

```typescript
// scripts/intercept.ts — 查询 Kaido 捕获的 HTTP 流量
const KAIDO_API = process.env.KAIDO_API_URL || "http://127.0.0.1:8080/graphql";

// 第 1 级：GraphQL API（首选）
async function queryTraffic(host?: string) {
  try {
    const res = await fetch(KAIDO_API, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        query: `query { requests(filter: "${host ? `host:${host}` : ""}", first: 100) {
          edges { node { id method url path responseStatusCode responseLength } }
        }}`,
      }),
    });
    if (!res.ok) throw new Error(`API: ${res.status}`);
    return (await res.json()).data.requests.edges.map((e: any) => e.node);
  } catch {
    console.warn("[FALLBACK] GraphQL failed, trying REST...");
    return queryTrafficREST(host);
  }
}

// 第 2 级：REST 回退
async function queryTrafficREST(host?: string) {
  try {
    const res = await fetch(`http://127.0.0.1:8080/api/requests?limit=100`);
    if (!res.ok) throw new Error(`REST: ${res.status}`);
    return (await res.json()).filter((r: any) => !host || r.host.includes(host));
  } catch {
    console.warn("[FALLBACK] REST failed, using curl...");
    return queryViaCurl(host);
  }
}

// 第 3 级：curl 回退
async function queryViaCurl(host?: string) {
  const { execSync } = await import("child_process");
  const output = execSync(
    `curl -s http://127.0.0.1:8080/api/requests 2>/dev/null || echo "[]"`
  ).toString();
  return JSON.parse(output);
}
```

### 阶段 2：重放与修改请求

```typescript
// scripts/replay.ts — 重放捕获的请求并附加修改
async function replayRequest(requestId: string, mods?: Record<string, string>) {
  const mutation = `mutation { replayRequest(id: "${requestId}"${
    mods ? `, modifications: ${JSON.stringify(mods)}` : ""
  }) { id responseStatusCode responseBody } }`;

  const res = await fetch(KAIDO_API, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ query: mutation }),
  });
  return (await res.json()).data.replayRequest;
}

// IDOR 测试：使用不同的用户 ID 重放
async function idorSweep(requestId: string, idRange: number[]) {
  for (const id of idRange) {
    const result = await replayRequest(requestId, { userId: String(id) });
    if (result.responseStatusCode === 200) {
      console.log(`[HIT] ID ${id} → ${result.responseStatusCode} (IDOR confirmed)`);
    }
  }
}
```

### 阶段 3：自动扫描已拦截的流量

分析捕获的请求以寻找漏洞指示：

| 指示符 | 严重程度 | 检测逻辑 |
|-----------|----------|-----------------|
| URL 路径中的数字 ID | INFO | `/users/12345` → 测试 IDOR |
| 反射的参数值 | MEDIUM | 输入出现在响应体中 |
| 500 响应中的堆栈跟踪 | MEDIUM | 错误包含 `at ` 或 `Traceback` |
| 敏感端点缺少认证 | HIGH | 无认证头仍返回 200 响应 |
| 存在调试头 | LOW | 响应中的 `X-Debug`、`X-Powered-By` |

## 决策点 🔀

```mermaid
flowchart TD
    A[要分析 HTTP 流量？] --> B{Kaido 正在运行？}
    B -->|是| C[通过 GraphQL API 查询]
    B -->|否| D[启动：caido --listen 8080]
    C --> E{有感兴趣的请求？}
    E -->|是| F[带修改重放]
    E -->|否| G[浏览目标以产生流量]
    F --> H{响应不同？}
    H -->|是| I[在漏斗中提升为线索]
    H -->|否| J[修改参数并重试]
```

## 创造力指引

> **重要**：超越这些步骤。构建自定义 HTTPQL 过滤器，
> 创建自动化重放链，与模糊测试和 SQLi 技能集成。
> **像攻击者一样思考。适应。即兴发挥。**

## 🔵 蓝队
- 部署健壮的 WAF 规则以检测异常。
- 监控日志中的异常访问模式。

## 🛡️ 修复与缓解策略
- **输入验证：** 对所有输入进行清洗与严格的类型检查。
- **最小权限：** 约束组件的执行边界。


## 📚 共享资源
> 关于适用于所有漏洞类别的跨领域方法论，请参阅：
> - [`_shared/references/elite-chaining-strategy.md`](../_shared/references/elite-chaining-strategy.md) — 漏洞利用链方法论与高赏金链式组合模式
> - [`_shared/references/elite-report-writing.md`](../_shared/references/elite-report-writing.md) — 面向 HackerOne 优化的报告写作、CWE 快速参考
> - [`_shared/references/real-world-bounties.md`](../_shared/references/real-world-bounties.md) — 按漏洞类别整理的已披露真实赏金案例

## 参考资料
- 来源：[Critical Thinking Ep. 166](http://www.youtube.com/watch?v=qTX9u-EsjmM) [13:46]
- Caido 文档：[https://docs.caido.io/](https://docs.caido.io/)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/methodology/kaido-proxy-integration/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
