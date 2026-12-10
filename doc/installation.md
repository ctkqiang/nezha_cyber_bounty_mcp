# 安装

## 环境要求

| 项目 | 要求 | 说明 |
| --- | --- | --- |
| Ruby | >= 3.2 | 使用 stdlib：JSON、OpenSSL、Socket、YAML、Net::HTTP |
| Bundler | >= 2.4 | 开发与测试依赖 |
| 操作系统 | macOS / Linux / Windows(WSL) | 纯 Ruby，无原生扩展 |
| 浏览器 | Chrome/Edge 最新版 | 可选；用于登录态同步与填表 |
| Node.js | 可选 | 仅用于扩展 JS 语法检查 |

Ruby 依赖为空（gemspec 无 runtime dependency），测试依赖为 `rake`、`minitest`、`irb`。

## 从源码安装

```bash
git clone https://github.com/ctkqiang/nezha_cyber_bounty_mcp.git
cd nezha_cyber_bounty_mcp
make setup            # bundle install + 彩色 doctor 体检
```

或手动执行：

```bash
bundle install
bundle exec rake test
```

验证 CLI：

```bash
ruby exe/nezha-cyber-bounty-mcp --no-color version
ruby exe/nezha-cyber-bounty-mcp --no-color doctor
```

验证 MCP 模式：

```bash
printf '%s\n' \
  '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-11-25","capabilities":{},"clientInfo":{"name":"test","version":"1"}}}' \
  '{"jsonrpc":"2.0","id":2,"method":"tools/list"}' \
  | ruby exe/nezha-cyber-bounty-mcp mcp
```

> stdout 只输出 JSON-RPC；日志与彩色事件走 stderr。管道中看到的彩色文本属于 stderr，不影响协议。

## 构建并安装 gem

```bash
gem build nezha_cyber_bounty_mcp.gemspec
gem install ./nezha_cyber_bounty_mcp-1.7.0.gem
nezha-cyber-bounty-mcp --version
```

gem 会打包 `lib/**`（含 245 个技能）、`exe/`、`extension/`、`doc/`、
`assets/`、`Makefile`、`THIRD_PARTY_NOTICES.md` 与 README。

## MCP 客户端配置

### Claude Desktop

编辑 `claude_desktop_config.json`（macOS 通常在
`~/Library/Application Support/Claude/`）：

```json
{
  "mcpServers": {
    "nezha-cyber-bounty": {
      "command": "ruby",
      "args": ["/绝对路径/nezha_cyber_bounty_mcp/exe/nezha-cyber-bounty-mcp", "mcp"],
      "env": {
        "NEZHA_HOME": "/Users/you/.nezha-cyber-bounty-mcp",
        "NEZHA_LOG_LEVEL": "trace"
      }
    }
  }
}
```

### OpenCode

编辑项目或全局 `opencode.json`：

```json
{
  "mcp": {
    "nezha-cyber-bounty": {
      "type": "local",
      "command": ["ruby", "/绝对路径/nezha_cyber_bounty_mcp/exe/nezha-cyber-bounty-mcp", "mcp"],
      "enabled": true
    }
  }
}
```

### 通用 stdio 客户端

- 命令：`ruby /path/to/exe/nezha-cyber-bounty-mcp mcp`
- 传输：stdio（换行分隔 JSON-RPC）
- 不要给命令加 `--no-color` 之外的参数；`mcp` 可省略（默认命令）
- 环境变量按需设置 `NEZHA_HOME`、`NEZHA_LOG_LEVEL`、`NEZHA_VAULT_PASSPHRASE`

### 浏览器扩展

扩展在 `extension/`，安装步骤见[浏览器桥接与扩展](bridge.md)。

> MCP 启动时会在 stderr 输出单行客户端配置，并默认复制 Claude Desktop 配置到
> 剪贴板（含当前 Ruby/exe 路径、`NEZHA_HOME` 与日志级别）。可用
> `NEZHA_PRINT_CONFIG=0` 关闭日志，`NEZHA_COPY_CONFIG=off` 关闭复制。

## 环境变量

| 变量 | 默认 | 说明 |
| --- | --- | --- |
| `NEZHA_HOME` | `~/.nezha-cyber-bounty-mcp` | 保险库、报告、目标、日志根目录 |
| `NEZHA_SKILLS_DIR` | `lib/nezha_cyber_bounty_mcp/skills` | 技能目录覆盖 |
| `NEZHA_BRIDGE_HOST` | `127.0.0.1` | 只允许回环地址 |
| `NEZHA_BRIDGE_PORT` | `8720` | 桥接端口；`0` 为随机端口 |
| `NEZHA_VAULT_PASSPHRASE` | 未设置 | 设置后用 PBKDF2 派生保险库密钥 |
| `NEZHA_LOG_LEVEL` | `trace` | `trace/debug/info/notice/warning/error` |
| `NEZHA_LOG_COLOR` | `auto` | `auto/always/never`；`NO_COLOR=1` 亦可关闭 |
| `NEZHA_PRINT_CONFIG` | `1` | 启动时打印客户端配置；`0/false/no/off` 关闭 |
| `NEZHA_COPY_CONFIG` | `claude` | 自动复制 `claude`/`opencode`/`off` |
| `NEZHA_LOG_PAYLOAD` | `full` | 完整请求/响应体；`off/summary` 关闭完整体 |
| `NEZHA_LOG_PAYLOAD_MAX` | `262144` | 单条 payload 最大字节，超出截断 |
| `NEZHA_COLOR` | `auto` | CLI 颜色策略 |
| `NO_COLOR` | 未设置 | 任意非空值关闭 CLI/MCP 颜色 |

> 更换 `NEZHA_VAULT_PASSPHRASE` 后旧数据无法解密。请先导出/重新同步登录态。

## 目录结构（运行时）

```
~/.nezha-cyber-bounty-mcp/
├── vault.json      # AES-256-GCM 加密的凭证/会话
├── vault.key       # 0600 随机密钥（未设置口令时）
├── vault.salt      # 口令模式的 PBKDF2 盐
├── scope.json      # 书面授权范围
├── goals.json      # 自动目标与步骤
├── reports/        # RPT-YYYYMMDD-XXXXXX.json
├── exports/        # .md / .eml 导出
├── bridge.token    # 桥接 Bearer token（0600）
└── mcp.log         # 无 ANSI 明文审计日志
```

## 升级

```bash
git pull
bundle install
bundle exec rake test
```

运行时数据兼容 1.0.0 → 1.7.0；新增的 `goals.json` 会自动创建。升级前建议备份
`~/.nezha-cyber-bounty-mcp/`。

## 卸载

```bash
gem uninstall nezha_cyber_bounty_mcp
rm -rf ~/.nezha-cyber-bounty-mcp
```

删除运行目录会同时删除保险库、报告与目标；请先确认已归档。
