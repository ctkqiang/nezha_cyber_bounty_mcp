---
name: session-search-tool
title: 会话搜索工具
description: 构建一个自定义的会话搜索工具，对过往 Claude Code CLI 聊天日志建立索引并执行查询，以检索历史发现、技术与上下文。基于 Critical Thinking Bug Bounty Podcast 第 166 期。
platforms: [all]
severity_hint: 按实际影响评估（原难度：intermediate）
tags: [session-search, chat-history, knowledge-base, context-retrieval, past-findings]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/methodology/session-search-tool/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# 会话搜索工具

## 使用场景
- 当你记得在之前的 Claude 会话中找到过某个东西，却无法定位它时。
- 当开始一个新目标，并想确认自己是否对相似技术栈做过前期研究时。
- 当要从累积的狩猎会话中构建个人知识库时。
- 当要从过往工作中搜索特定 Payload、技术或发现时。

## 前置条件
- 本地存储了会话历史的 Claude Code CLI
- Node.js 18+ / TypeScript 工具链
- 已安装 `ripgrep`（用于跨会话文件进行快速文本搜索）

## 核心概念

> **"Session Search 是一个自定义工具，让你可以搜索自己的
> 旧聊天日志，找出之前讨论过的内容。"**
> — 第 166 期 [25:55]

经过数周的漏洞狩猎，你会累积数以百计的 Claude 会话，其中包含：
- 已发现的端点与 API 映射
- 成功的 Payload 与绕过技术
- 死胡同（同样有价值——不要重复浪费精力）
- 需要后续跟进的部分发现

这个工具会为所有这些内容建立索引，使其可被搜索。

## 工作流程

### 阶段 1：会话数据位置

Claude Code CLI 将会话数据存储在各平台特定的目录中：

| 平台 | 会话目录 |
|----------|------------------|
| macOS | `~/.claude/sessions/` |
| Linux | `~/.claude/sessions/` |
| Windows | `%USERPROFILE%\.claude\sessions\` |

每个会话都是一个包含完整对话记录的 JSON 文件。

### 阶段 2：构建搜索工具

```typescript
// scripts/session-search.ts
#!/usr/bin/env npx tsx

import { readdirSync, readFileSync, statSync } from "fs";
import { join } from "path";
import { homedir } from "os";

interface SearchResult {
  sessionId: string;
  timestamp: string;
  matchingLines: string[];
  context: string;
}

const SESSIONS_DIR = process.env.CLAUDE_SESSIONS_DIR 
  || join(homedir(), ".claude", "sessions");

function searchSessions(query: string, maxResults = 20): SearchResult[] {
  const results: SearchResult[] = [];
  const queryLower = query.toLowerCase();

  let sessionFiles: string[];
  try {
    sessionFiles = readdirSync(SESSIONS_DIR)
      .filter((f) => f.endsWith(".json"))
      .sort((a, b) => {
        const statA = statSync(join(SESSIONS_DIR, a));
        const statB = statSync(join(SESSIONS_DIR, b));
        return statB.mtime.getTime() - statA.mtime.getTime(); // 最新优先
      });
  } catch {
    console.error(`Cannot read sessions directory: ${SESSIONS_DIR}`);
    console.error("Set CLAUDE_SESSIONS_DIR env var or ensure Claude CLI has been used.");
    return [];
  }

  for (const file of sessionFiles) {
    if (results.length >= maxResults) break;

    try {
      const content = readFileSync(join(SESSIONS_DIR, file), "utf-8");
      const session = JSON.parse(content);
      const messages = session.messages || session.conversation || [];

      const matchingLines: string[] = [];
      for (const msg of messages) {
        const text = typeof msg === "string" ? msg : msg.content || msg.text || "";
        const lines = text.split("\n");
        for (const line of lines) {
          if (line.toLowerCase().includes(queryLower)) {
            matchingLines.push(line.trim().substring(0, 200));
          }
        }
      }

      if (matchingLines.length > 0) {
        const stat = statSync(join(SESSIONS_DIR, file));
        results.push({
          sessionId: file.replace(".json", ""),
          timestamp: stat.mtime.toISOString(),
          matchingLines: matchingLines.slice(0, 5), // 每个会话取前 5 条匹配
          context: `${matchingLines.length} total matches in this session`,
        });
      }
    } catch {
      // 跳过损坏的会话文件
    }
  }

  return results;
}

// 使用 ripgrep 进行快速搜索（如可用）
async function ripgrepSearch(query: string): Promise<void> {
  const { execSync } = await import("child_process");
  try {
    const output = execSync(
      `rg --json -i "${query}" "${SESSIONS_DIR}" --max-count 5 --type json 2>/dev/null`,
      { maxBuffer: 10 * 1024 * 1024 }
    ).toString();

    const lines = output.split("\n").filter(Boolean);
    for (const line of lines.slice(0, 20)) {
      try {
        const match = JSON.parse(line);
        if (match.type === "match") {
          const filename = match.data.path.text.split(/[/\\]/).pop();
          console.log(`[${filename}] ${match.data.lines.text.trim().substring(0, 150)}`);
        }
      } catch { /* 跳过 */ }
    }
  } catch {
    console.warn("ripgrep not available, falling back to native search...");
    const results = searchSessions(query);
    for (const r of results) {
      console.log(`\n[${r.sessionId}] — ${r.timestamp}`);
      r.matchingLines.forEach((l) => console.log(`  → ${l}`));
    }
  }
}

// 入口点
const query = process.argv.slice(2).join(" ");
if (!query) {
  console.error("Usage: npx tsx session-search.ts <search query>");
  console.error("Examples:");
  console.error("  npx tsx session-search.ts IDOR");
  console.error("  npx tsx session-search.ts 'api/v2/users'");
  console.error("  npx tsx session-search.ts 'SQL injection bypass'");
  process.exit(1);
}

console.log(`Searching sessions for: "${query}"\n`);
ripgrepSearch(query);
```

### 阶段 3：集成为 Claude 技能

添加到你的技能目录，让 Claude 能够搜索自己的历史：

```markdown
## Claude 的指令

当用户说"搜索会话中的 X"或"我以前是否发现过 X"时：
1. 运行 `npx tsx scripts/session-search.ts "<query>"`
2. 按会话日期分组呈现结果
3. 突出可执行的发现与死胡同的区别
4. 如果过去的发现与当前目标相关，建议后续行动
```

### 阶段 4：MCP 服务器版本（进阶）

```typescript
// 将会话搜索构建为 MCP 服务器以实现深度集成
// 注册工具：search_sessions、get_session_detail、list_recent_sessions
// 这样 Claude 就可以把会话搜索当作原生工具调用
```

## 使用场景

| 场景 | 搜索查询 | 价值 |
|----------|-------------|-------|
| 开始新的 React 目标 | `"React" OR "Next.js"` | 复用过往的枚举模式 |
| 发现 JWT 认证 | `"JWT" OR "alg:none"` | 检查以前是否破解过类似的 JWT |
| API 模糊测试结果 | `"403" AND "bypass"` | 查找过去的 403 绕过技术 |
| 避免重复劳动 | `"example-corp"` | 查看针对该目标的所有过往会话 |
| Payload 参考 | `"SSTI" OR "{{7*7}}"` | 从历史中检索可用的 Payload |

## 创造性指令

> **重要**：用语义搜索（嵌入向量）扩展会话搜索，
> 按漏洞类型自动归类发现，从累积的会话中构建个人
> 漏洞数据库。
> **像攻击者一样思考。适应。即兴发挥。**

## 🔵 蓝队
- 部署稳健的 WAF 规则以检测异常。
- 监控日志中的异常访问模式。

## 🛡️ 修复与缓解策略
- **输入验证：** 对所有输入进行净化，并严格进行类型检查。
- **最小权限：** 限制组件的执行边界。


## 📚 共享资源
> 关于适用于所有漏洞类别的跨领域方法论，请参阅：
> - [`_shared/references/elite-chaining-strategy.md`](../_shared/references/elite-chaining-strategy.md) — 漏洞利用链方法论与高赏金链式组合模式
> - [`_shared/references/elite-report-writing.md`](../_shared/references/elite-report-writing.md) — 面向 HackerOne 优化的报告写作、CWE 快速参考
> - [`_shared/references/real-world-bounties.md`](../_shared/references/real-world-bounties.md) — 按漏洞类别整理的已披露真实赏金案例

## 参考资料
- 来源：[Critical Thinking Ep. 166](http://www.youtube.com/watch?v=qTX9u-EsjmM) [25:55]
- ripgrep：[https://github.com/BurntSushi/ripgrep](https://github.com/BurntSushi/ripgrep)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/methodology/session-search-tool/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
