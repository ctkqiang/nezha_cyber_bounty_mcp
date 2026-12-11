# 日志与可观测性

## 默认最大 verbosity

MCP 日志默认 `trace`（最大），输出到 **stderr**：

```text
23:03:22.359 pid:37341 [stdio         ] START    nezha-cyber-bounty-mcp v1.8.0 传输=stdio 平台=33 技能=246 工具=44 语言=zh 数据目录=... 技能目录=... 保险库=密钥文件 桥接=http://127.0.0.1:8720 模式=full-offensive
23:03:22.359 pid:37341 [opencode      ] INIT     客户端="opencode 2.5.1" 协议=2025-11-25 分帧=ndjson 能力=[roots]
23:03:22.359 pid:37341 [opencode      ] NOTIFY   方法=notifications/initialized
23:03:22.359 pid:37341 [opencode      ] TRACE    收到请求 id=2 方法=tools/call 参数键=[name,arguments,arguments.report_id]
23:03:22.360 pid:37341 [opencode      ] TOOL     id=2 工具=report_validate 结果=成功 参数键=[arguments.report_id] (2.3 KB) [1.2ms]
23:03:22.360 pid:37341 [opencode      ] STOP     原因=eof 运行时长=0.0s 请求=1 工具调用=1 通知=1 错误=0
```

## 启动时客户端配置

MCP 启动时默认输出**单行** logger 风格的配置，并复制到剪贴板：

```text
00:06:42.252 pid:50178 [stdio] CONFIG   已复制 Claude Desktop 配置到剪贴板 {"mcpServers":{"nezha-cyber-bounty":{"command":"/opt/homebrew/opt/ruby/bin/ruby","args":["/path/exe/nezha-cyber-bounty-mcp","mcp"],"env":{"NEZHA_HOME":"/Users/you/.nezha-cyber-bounty-mcp","NEZHA_LOG_LEVEL":"trace"}}}}
00:06:42.252 pid:50178 [stdio] CONFIG   客户端配置（Claude Desktop / Cursor / Gemini / VS Code） {"mcpServers":{...}}
00:06:42.252 pid:50178 [stdio] CONFIG   OpenCode 配置（mcp 字段） {"mcp":{"nezha-cyber-bounty":{...}}}
```

- 单行 JSON，可直接选中复制；不再使用 BEGIN/END 多行块；
- 默认复制 Claude Desktop 配置；
- `NEZHA_COPY_CONFIG=claude`（默认）/`opencode`/`off`；
- 剪贴板：macOS `pbcopy`、Wayland `wl-copy`、X11 `xclip`/`xsel`、
  Windows `clip`；不可用时只记录 TRACE，不影响启动；
- 只包含 Ruby/exe 路径、`NEZHA_HOME`、日志级别，不含密码/Cookie/API key；
- 关闭日志：`NEZHA_PRINT_CONFIG=0`；关闭复制：`NEZHA_COPY_CONFIG=off`；
- 配置只走 stderr，stdout 仍只有 JSON-RPC。

## 完整交互日志

默认 `NEZHA_LOG_PAYLOAD=full`，每次请求/响应都会记录完整 JSON（已脱敏）：

```text
TRACE    请求体 id=2 方法=tools/call 参数={"name":"scope_check","arguments":{"target":"https://example.com"}}
TOOL     id=2 工具=scope_check 结果=成功 参数键=[target] (213 B) [0.1ms]
TRACE    响应体 id=2 方法=tools/call 结果={"jsonrpc":"2.0","id":2,"result":{"content":[...],"isError":false}}
```

- `INIT` 记录客户端名称/版本、协议、能力、父进程 PID 与
  `CLAUDE_CODE_*`/`OPENCODE_*` 环境键（不记录值）；
- 敏感键（password/token/secret/cookie/authorization/csrf）统一
  `[REDACTED]`，包括数组/对象；
- 单条 payload 默认 262144 字节，超出标注 `…[truncated]`；
- 关闭：`NEZHA_LOG_PAYLOAD=off`（仍保留 RPC/TOOL 摘要）；
- 调整上限：`NEZHA_LOG_PAYLOAD_MAX=524288`；
- 日志只写 stderr 与 `mcp.log`，stdout 仍只有 JSON-RPC。

## 字段

| 字段 | 说明 |
| --- | --- |
| 时间 | `HH:MM:SS.mmm` |
| pid | 进程号 |
| 客户端标签 | 初始化后为客户端名，固定 14 列，超长截断 |
| 级别 | START/STOP/INIT/NOTIFY/TRACE/RPC <-/TOOL/RPC ERR |
| 方法/工具 | 协议方法或工具名 |
| 参数键 | 仅键名，不记录值 |
| 大小 | 响应 JSON 字节数 |
| 耗时 | 毫秒，一位小数 |
| STOP 统计 | 原因、运行时长、请求、工具调用、通知、错误 |

## 级别

| 级别 | 显示内容 |
| --- | --- |
| `trace` | 全部：START/STOP/INIT/NOTIFY/TRACE/RPC/TOOL/ERROR |
| `debug` | 去掉 TRACE，保留 RPC/TOOL/NOTIFY |
| `info` | START/STOP/INIT + 错误 |
| `notice` | 同上 |
| `warning` | 仅错误 |
| `error` | 仅错误 |

MCP 标准级别映射：

```text
debug → debug
info → info
notice → notice
warning/warn → warning
error/critical/alert/emergency → error
```

设置方式：

```bash
NEZHA_LOG_LEVEL=warning ruby exe/nezha-cyber-bounty-mcp mcp
```

或 MCP：

```json
{ "jsonrpc": "2.0", "id": 10, "method": "logging/setLevel",
  "params": { "level": "warning" } }
```

## 颜色

| 级别 | 颜色 |
| --- | --- |
| START | 绿 |
| INIT | 青 |
| NOTIFY | 蓝 |
| TRACE | 灰 |
| RPC <- | 绿 |
| TOOL | 品红 |
| RPC ERR | 红 |
| STOP | 黄 |

客户端标签按名称哈希取色。

控制：

```bash
NEZHA_LOG_COLOR=always   # 强制颜色
NEZHA_LOG_COLOR=never    # 关闭
NO_COLOR=1               # 关闭（优先）
```

默认 `auto`：只在 stderr 是 TTY 时上色，避免客户端日志出现 ANSI。

## 明文审计

所有日志同时以无 ANSI 形式追加到：

```text
~/.nezha-cyber-bounty-mcp/mcp.log
```

- 0600；
- 追加写；
- 不轮转（当前版本）；长期运行请自行 logrotate/清理；
- 只记录方法名、工具名、参数键、大小、耗时与错误。

## 隐私

不会记录：

- 参数值（域名、URL、报告正文、账号、密码、Cookie）；
- 保险库内容；
- 桥接 token；
- 报告全文。

会记录：

- 方法名/工具名；
- 参数键名（如 `arguments.report_id`）；
- 响应大小；
- 错误消息（经 Redactor 清洗 Cookie/Authorization/Bearer）。

## 调试建议

```bash
# 只看错误
NEZHA_LOG_LEVEL=error ruby exe/nezha-cyber-bounty-mcp mcp

# 强制彩色观察完整流程
NEZHA_LOG_COLOR=always ruby exe/nezha-cyber-bounty-mcp mcp

# 查看明文审计
tail -f ~/.nezha-cyber-bounty-mcp/mcp.log

# 检查失败工具
grep 'RPC ERR\|TOOL' ~/.nezha-cyber-bounty-mcp/mcp.log | tail
```

## 与 CLI 的关系

- CLI 交互命令使用 `CLI::UI`，颜色由 `NEZHA_COLOR`/`NO_COLOR` 控制；
- MCP 模式使用 `MCP::Logger`，颜色由 `NEZHA_LOG_COLOR`/`NO_COLOR` 控制；
- 两者都写中文，但 CLI 输出到 stdout，MCP 日志只写 stderr。

## 设计约束

- stdout 永远只有 JSON-RPC；
- 日志写入失败（如磁盘满）不会影响协议处理；
- 参数值绝不进入日志，避免用户在聊天里贴日志时泄露凭证。
