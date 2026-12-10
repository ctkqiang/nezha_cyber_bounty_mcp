---
name: hackerone-brain-mcp-server
title: HackerOne Brain（H1 Brain）MCP 服务器
description: 使用 H1 Brain MCP 服务器将 HackerOne 项目政策、范围定义与已披露漏洞报告直接拉取到 Claude 的上下文中。基于 Critical Thinking Bug Bounty Podcast 第 166 集。
platforms: [all]
severity_hint: 按实际影响评估（原难度：intermediate）
tags: [hackerone, mcp-server, h1-brain, bug-bounty-platform, policy, disclosed-reports, scope]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/methodology/hackerone-brain-mcp/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# HackerOne Brain（H1 Brain）MCP 服务器

## 使用场景
- 在启动新的漏洞赏金项目、需要将范围/政策拉取到 `.claudemd` 中时。
- 在查阅已披露报告以避免重复提交时。
- 在研究某个项目对哪些漏洞类型给予最高奖励时。
- 在为 Claude 的自主挖掘会话构建目标专属上下文时。

## 前置条件
- HackerOne API 令牌（来自 HackerOne 设置 → API → Generate Token）
- 已安装 Node.js 18+
- 启用了 MCP 服务器支持的 Claude Code CLI
- 已设置 `H1_API_TOKEN` 环境变量

## 核心概念

> **“H1 Brain 是一个 MCP 服务器，可将 HackerOne 项目政策
> 与已披露报告直接拉取到 Claude 的上下文中。”**
> — 第 166 集 [32:02]

MCP（Model Context Protocol）服务器通过提供对结构化外部数据源的访问来扩展 Claude 的能力。H1 Brain 将 Claude 连接到 HackerOne 的平台数据。

## 工作流程

### 阶段 1：MCP 服务器配置

将 H1 Brain 添加到你的 Claude Code CLI MCP 配置中：

```json
// ~/.claude/mcp_servers.json
{
  "h1-brain": {
    "command": "npx",
    "args": ["-y", "h1-brain-mcp"],
    "env": {
      "H1_API_TOKEN": "${H1_API_TOKEN}"
    }
  }
}
```

如果 `h1-brain-mcp` 包未公开提供，可构建自定义 MCP 服务器：

```typescript
// mcp-servers/h1-brain/index.ts
import { Server } from "@modelcontextprotocol/sdk/server/index.js";
import { StdioServerTransport } from "@modelcontextprotocol/sdk/server/stdio.js";

const H1_API_BASE = "https://api.hackerone.com/v1";
const H1_TOKEN = process.env.H1_API_TOKEN;

const server = new Server({ name: "h1-brain", version: "1.0.0" }, {
  capabilities: { tools: {} },
});

// 工具：获取项目政策与范围
server.setRequestHandler("tools/list", async () => ({
  tools: [
    {
      name: "get_program_policy",
      description: "Get a HackerOne program's policy, scope, and bounty table",
      inputSchema: {
        type: "object",
        properties: { handle: { type: "string", description: "Program handle (e.g., 'github')" } },
        required: ["handle"],
      },
    },
    {
      name: "search_disclosed_reports",
      description: "Search publicly disclosed reports for a program",
      inputSchema: {
        type: "object",
        properties: {
          handle: { type: "string" },
          query: { type: "string", description: "Search query (e.g., 'SSRF', 'IDOR')" },
        },
        required: ["handle"],
      },
    },
  ],
}));

server.setRequestHandler("tools/call", async (request) => {
  const { name, arguments: args } = request.params;

  if (name === "get_program_policy") {
    const res = await fetch(`${H1_API_BASE}/hackerone/programs/${args.handle}`, {
      headers: { Authorization: `Bearer ${H1_TOKEN}` },
    });
    const data = await res.json();
    return { content: [{ type: "text", text: JSON.stringify(data, null, 2) }] };
  }

  if (name === "search_disclosed_reports") {
    const res = await fetch(
      `${H1_API_BASE}/reports?filter[program][]=${args.handle}&filter[disclosed]=true&page[size]=20`,
      { headers: { Authorization: `Bearer ${H1_TOKEN}` } }
    );
    const data = await res.json();
    return { content: [{ type: "text", text: JSON.stringify(data, null, 2) }] };
  }

  return { content: [{ type: "text", text: "Unknown tool" }] };
});

const transport = new StdioServerTransport();
server.connect(transport);
```

### 阶段 2：使用模式

**将范围拉取到 .claudemd：**
```
Prompt: "Use h1-brain to get the program policy for 'example-corp'. 
Extract the in-scope and out-of-scope assets. Write them to .claudemd."
```

**提交前查重：**
```
Prompt: "Search disclosed reports for 'example-corp' related to IDOR. 
List all disclosed IDOR bugs with their severity and affected endpoints. 
Compare against my finding in findings/idor-user-profiles.md."
```

**赏金情报：**
```
Prompt: "Get the bounty table for 'example-corp'. What severity levels 
get the highest payouts? What vulnerability types appear most in their 
disclosed reports?"
```

### 阶段 3：自动上下文生成

```typescript
// scripts/generate-context.ts — 从 H1 数据构建 .claudemd
async function generateContext(programHandle: string): Promise<string> {
  const headers = { Authorization: `Bearer ${process.env.H1_API_TOKEN}` };

  // 获取项目详情
  const programRes = await fetch(
    `https://api.hackerone.com/v1/hackerone/programs/${programHandle}`,
    { headers }
  );
  const program = await programRes.json();

  // 获取已披露报告
  const reportsRes = await fetch(
    `https://api.hackerone.com/v1/reports?filter[program][]=${programHandle}&filter[disclosed]=true&page[size]=10`,
    { headers }
  );
  const reports = await reportsRes.json();

  const context = `# 目标：${program.data?.attributes?.name || programHandle}

## 项目 URL
https://hackerone.com/${programHandle}

## 范围 — 包含（IN）
${program.data?.relationships?.structured_scopes?.data
  ?.filter((s: any) => s.attributes.eligible_for_bounty)
  ?.map((s: any) => `- ${s.attributes.asset_identifier} (${s.attributes.asset_type})`)
  ?.join("\n") || "- 请手动检查项目页面"}

## 范围 — 排除（OUT）
${program.data?.relationships?.structured_scopes?.data
  ?.filter((s: any) => !s.attributes.eligible_for_bounty)
  ?.map((s: any) => `- ${s.attributes.asset_identifier}`)
  ?.join("\n") || "- 请手动检查项目页面"}

## 近期已披露报告（避免重复）
${reports.data
  ?.slice(0, 10)
  ?.map((r: any) => `- ${r.attributes.title} (${r.attributes.severity_rating}) — ${r.attributes.disclosed_at}`)
  ?.join("\n") || "- 未找到已披露报告"}

## 交战规则
- 遵守 HackerOne 上的项目政策
- 禁止进行拒绝服务测试
- 确认后 24 小时内提交报告
`;

  return context;
}

const handle = process.argv[2];
if (!handle) { console.error("Usage: npx tsx generate-context.ts <program-handle>"); process.exit(1); }
generateContext(handle).then(console.log);
```

## 决策点 🔀

```mermaid
flowchart TD
    A[Starting new target?] --> B[Get program handle from HackerOne]
    B --> C[Run generate-context.ts]
    C --> D[Save output as .claudemd]
    D --> E[Search disclosed reports for target]
    E --> F{Similar bugs already disclosed?}
    F -->|Yes| G[Adjust hunting strategy to avoid duplicates]
    F -->|No| H[Proceed with standard methodology]
```

### 阶段 4：防止超出范围

> **“H1 Brain 减少了超范围测试，因为 Claude 在开始测试之前
> 始终知道什么在范围内。”**
> — 第 166 集

**工作原理：**
1. H1 Brain 从 HackerOne API 拉取结构化范围
2. 范围以 IN/OUT 列表写入 `.claudemd`
3. Claude 在会话开始时读取 `.claudemd` → 了解边界
4. 每次请求前，Claude 都会核对目标是否在范围内

**在技能指令中加入范围强制检查：**
```markdown
# 在你的 .claudemd 或技能文件中：

## 范围强制规则
在发出每一次出站请求之前，验证目标主机名是否出现在上方的“范围 — 包含（IN）”列表中。如果未出现，请勿发送该请求。记录一条警告："BLOCKED: [hostname] is out of scope."

切勿测试任何未明确列在“范围 — 包含”中的域名。
```

**为何重要：**
- 测试范围外的目标 → 违反项目政策 → 账号被封
- 某些项目会自动封禁触碰被排除资产的猎人
- H1 Brain 自动化了范围摄取，使你绝不会漏掉任何排除项

## 创造力指令

> **重要**：将 H1 Brain 扩展到基础的政策拉取之外。
> 构建跨项目的趋势分析、自动查重检测，
> 以及基于已披露报告模式的赏金预测。
> **像攻击者一样思考。适应。即兴发挥。**

## 🔵 蓝队
- 部署健壮的 WAF 规则以检测异常。
- 监控日志中的异常访问模式。

## 🛡️ 修复与缓解策略
- **输入验证：** 对所有输入进行净化处理与严格的类型检查。
- **最小权限：** 约束组件的执行边界。


## 📚 共享资源
> 关于适用于所有漏洞类别的跨领域方法论，请参阅：
> - [`_shared/references/elite-chaining-strategy.md`](../_shared/references/elite-chaining-strategy.md) — 漏洞利用链方法论与高赏金链式组合模式
> - [`_shared/references/elite-report-writing.md`](../_shared/references/elite-report-writing.md) — 面向 HackerOne 优化的报告写作、CWE 快速参考
> - [`_shared/references/real-world-bounties.md`](../_shared/references/real-world-bounties.md) — 按漏洞类别整理的已披露真实赏金案例

## 参考资料
- 来源：[Critical Thinking Ep. 166](http://www.youtube.com/watch?v=qTX9u-EsjmM) [32:02]
- HackerOne API：[https://api.hackerone.com/](https://api.hackerone.com/)
- MCP SDK：[https://github.com/modelcontextprotocol/sdk](https://github.com/modelcontextprotocol/sdk)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/methodology/hackerone-brain-mcp/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
