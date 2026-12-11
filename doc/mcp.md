# MCP 协议与客户端

## 传输与帧格式

- 传输：stdio
- 帧格式：换行分隔 JSON-RPC 2.0（ndjson）
- stdout：只写协议消息
- stderr：彩色日志（`MCP::Logger`）、启动提示、错误

## 协议版本

初始化时按客户端请求协商，支持：

```text
2025-11-25
2025-06-18
2025-03-26
2024-11-05
2024-10-07
```

请求了不支持版本时回退到 `2025-11-25`。

## 能力

`initialize` 返回：

```json
{
  "protocolVersion": "2025-11-25",
  "capabilities": {
    "tools": { "listChanged": false },
    "resources": { "subscribe": false, "listChanged": false },
    "prompts": { "listChanged": false },
    "logging": {}
  },
  "serverInfo": { "name": "nezha-cyber-bounty-mcp", "version": "1.8.0" },
  "instructions": "..."
}
```

## 方法

| 方法 | 说明 |
| --- | --- |
| `initialize` | 协商版本、返回能力与中文 instructions |
| `notifications/initialized` | 客户端就绪通知（只记录，不响应） |
| `ping` | 心跳 |
| `tools/list` | 44 个工具 |
| `tools/call` | 调用工具 |
| `resources/list` | 技能、平台、授权、报告、目标、桥接 |
| `resources/templates/list` | `skills/{id}`、`reports/{id}`、`goals/{id}` |
| `resources/read` | 读取资源 |
| `prompts/list` | 4 个中文提示词 |
| `prompts/get` | 获取提示词 |
| `logging/setLevel` | 运行时调整日志级别 |

JSON-RPC 错误码：

| 错误码 | 场景 |
| --- | --- |
| `-32700` | JSON 解析失败 |
| `-32601` | 未知方法 |
| `-32602` | 资源/提示词参数错误 |
| `-32603` | 服务端内部错误 |

工具业务错误不使用 JSON-RPC error，而是 `result.isError=true` + 中文文本，
方便客户端把错误展示给用户。

## Resources

| URI | 内容 |
| --- | --- |
| `nezha://skills` | 技能索引 JSON |
| `nezha://skills/{id}` | 技能 Markdown 正文 |
| `nezha://platforms` | 33 家平台元数据 |
| `nezha://scope` | 授权范围摘要 |
| `nezha://reports` | 报告摘要列表 |
| `nezha://reports/{id}` | 报告 Markdown |
| `nezha://goals` | 目标列表 |
| `nezha://goals/{id}` | 目标完整状态 |
| `nezha://bridge` | 桥接状态与最近命令 |

## Prompts

| 名称 | 用途 |
| --- | --- |
| `pre_submit_check` | 读取报告并跑七道门，列出修复项 |
| `plan_pentest` | 指引读取技能目录并生成计划 |
| `draft_report` | 按平台规范起草报告 |
| `engineering_loop` | 目标循环工程：advance → action → complete |
| `auto_bounty` | 一键中文自动赏金：创建/恢复目标并循环推进 |

## 日志与 tracing

默认 `NEZHA_LOG_LEVEL=trace`，MCP 客户端可通过：

```json
{
  "jsonrpc": "2.0",
  "id": 10,
  "method": "logging/setLevel",
  "params": { "level": "warning" }
}
```

降低 verbosity。日志只记录方法名、工具名、参数**键**、大小、耗时与错误，
不会记录参数值、密码、Cookie 或 token。

启动时默认输出单行 `CONFIG` 日志（Claude/Cursor/Gemini + OpenCode），
并默认把 Claude Desktop 配置复制到剪贴板；`NEZHA_PRINT_CONFIG=0` 关闭日志，
`NEZHA_COPY_CONFIG=off` 关闭复制。配置只包含运行路径、`NEZHA_HOME` 与
日志级别，不含凭证。

默认 `NEZHA_LOG_PAYLOAD=full` 会记录完整请求体/响应体（敏感字段
`[REDACTED]`），`NEZHA_LOG_PAYLOAD=off` 可关闭；`INIT` 记录客户端
名称/版本、父进程与 Claude/OpenCode 环境键。

详见[日志与可观测性](logging.md)。

## 客户端配置

### Claude Desktop

```json
{
  "mcpServers": {
    "nezha-cyber-bounty": {
      "command": "ruby",
      "args": ["/path/exe/nezha-cyber-bounty-mcp", "mcp"],
      "env": { "NEZHA_HOME": "/Users/you/.nezha-cyber-bounty-mcp" }
    }
  }
}
```

### OpenCode

```json
{
  "mcp": {
    "nezha-cyber-bounty": {
      "type": "local",
      "command": ["ruby", "/path/exe/nezha-cyber-bounty-mcp", "mcp"],
      "enabled": true
    }
  }
}
```

### 其它客户端

只要支持 MCP stdio 即可；启动命令为 `ruby exe/nezha-cyber-bounty-mcp mcp`。
浏览器自动化类客户端（Chrome DevTools MCP 等）可消费
`submit_prepare` 返回的 `browser_payload`，无需内置扩展。

## 安全

- 桥接只监听回环地址，Bearer token 校验；
- 无法通过 MCP 调用执行系统命令、安装依赖或访问任意网络；
- 所有测试/提交工具受授权范围守卫；
- BAN=DDoS 在工具入口与报告校验器双重拦截。

## 常见客户端问题

| 现象 | 处理 |
| --- | --- |
| 客户端看不到工具 | 确认命令带 `mcp`、路径正确、Gemfile 依赖已装 |
| 握手失败 | 检查客户端是否按 ndjson 发送、stdout 是否被 shell 混入文本 |
| 日志太多 | `NEZHA_LOG_LEVEL=warning` 或 `logging/setLevel` |
| 颜色乱码 | 设置 `NO_COLOR=1` 或 `NEZHA_LOG_COLOR=never` |
| 没有权限 | 检查 MCP 客户端是否允许本地进程与 `~/.nezha-cyber-bounty-mcp` |
