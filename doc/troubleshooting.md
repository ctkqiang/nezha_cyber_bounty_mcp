# 故障排查

## 安装/启动

### `Ruby >= 3.2` 失败

```bash
ruby -v
```

使用 rbenv/asdf/homebrew 安装 3.2+，或：

```bash
rbenv install 3.4.0
rbenv local 3.4.0
```

### 客户端看不到工具

检查：

1. 命令是否为 `ruby /abs/path/exe/nezha-cyber-bounty-mcp mcp`；
2. 是否 `bundle install`；
3. 客户端配置 JSON 是否合法（Claude/OpenCode 对注释不友好）；
4. stdout 是否被 shell 启动脚本污染（只允许 JSON-RPC）。

手动验证：

```bash
printf '%s\n' \
  '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-11-25","capabilities":{},"clientInfo":{"name":"t","version":"1"}}}' \
  '{"jsonrpc":"2.0","id":2,"method":"tools/list"}' \
  | ruby exe/nezha-cyber-bounty-mcp mcp
```

### 初始化版本不匹配

服务端支持 2025-11-25 / 2025-06-18 / 2025-03-26 / 2024-11-05 / 2024-10-07；
请求不支持版本时回退 2025-11-25。若客户端坚持旧协议，升级客户端或显式指定。

## 保险库

### `保险库解密失败：密钥或口令与现有数据不匹配`

- 是否换过 `NEZHA_VAULT_PASSPHRASE`？
- 是否删除/替换了 `vault.key`/`vault.salt`？
- 恢复原密钥/口令；否则删除 `vault.json` 并重新同步登录态。

### `vault.key 长度无效`

`vault.key` 被编辑/截断。恢复备份，或删除后重新导入。

### 口令模式启动后 old data 读不出来

口令派生依赖 `vault.salt`。恢复 salt 与口令；不能只恢复其中一个。

## 桥接

### `端口 8720 已被占用`

```bash
NEZHA_BRIDGE_PORT=8721 ruby exe/nezha-cyber-bounty-mcp mcp
```

或查找占用：

```bash
lsof -i :8720
```

### 扩展 401

Endpoint/Token 不匹配。查看：

```bash
cat ~/.nezha-cyber-bounty-mcp/bridge.token
```

在扩展中重新填写。`bridge_start` 也会返回 token。

### 扩展不领取命令

- 扩展开启了吗？
- 是否在 30 秒轮询窗口内？
- 点「立即领取并执行命令」；
- 浏览器休眠会暂停 service worker，唤醒后重试。

### Cookie 同步为空

- 是否在对应平台域手动登录？
- 是否允许扩展读取 cookies？
- 平台是否使用第三方 SSO 域？扩展 host_permissions 是否覆盖？
- 可改用 `auth_import_session` 粘贴 Cookie 头。

### 提交后状态没变

- 扩展是否回传 `/submission_proof`？
- 网络/浏览器是否关闭？
- 手工在扩展弹窗「回传回执」；
- `submit_status` 查看命令结果；
- 仍失败则手工编辑报告状态（不推荐）或重新提交。

## 报告

### 七道门一直失败

逐项看 `report_validate.gates`：

- 「标题质量」：去掉疑似/可能，长度 ≥8；
- 「复现步骤」：≥40 字、≥2 编号步骤、包含 URL/请求；
- 「影响证明」：≥20 字，禁止暂无；
- 「证据」：≥8 字，去掉 TODO；
- 「合规」：删除 `hping3`/`ab -n`/`wrk` 等；
- 「去重」：`dedupe_check` 查历史；
- 「授权」：`scope_status` + `target_url`。

### `未知资源/技能不存在`

- `resources/templates/list` 的模板是 `nezha://skills/{id}`；
- id 用相对路径，如 `awesome/bug-hunting/...`；
- `skill_search` 先找准确 id。

### CNVD 邮件导出失败

- 只有 `supports_email=true` 的 CNVD 支持 `format=email`；
- 其他平台用 markdown；
- 导出后人工核对收件人与内容再发送。

## 日志/颜色

### 日志出现 ANSI 乱码

```bash
NO_COLOR=1
# 或
NEZHA_LOG_COLOR=never
```

### 日志太多

```bash
NEZHA_LOG_LEVEL=warning
```

或 MCP `logging/setLevel`。

### 想知道工具收到什么参数

日志只记录参数键，不记录值（安全设计）。需要调试时在客户端查看
`tools/call` 的请求体。

## CLI

### `make` 输出没有颜色

- 终端是否支持 ANSI？
- `NO_COLOR` 是否设置？
- `make help` 在 CI/管道中可能纯文本。

### `doctor` 退出码 1

看「状态」列的关键项：

- Ruby 版本；
- 运行目录可写；
- 保险库可读。

非关键项（授权、扩展、Node、端口）失败不影响启动。

## 性能

### `skills_list` 很慢/返回很大

246 个技能。用 `skill_search` 或 `skills --limit`；MCP `skills_list` 建议加
查询参数（后续版本支持分页）。

### `pentest_plan` 输出太长

`playbook_sources` 默认最多 6 个匹配 + general；用更具体的
`bug_classes` 缩小范围。

## 仍然无法解决

收集：

```bash
nezha-cyber-bounty-mcp doctor
NEZHA_LOG_LEVEL=trace ruby exe/nezha-cyber-bounty-mcp mcp
tail -n 100 ~/.nezha-cyber-bounty-mcp/mcp.log
```

提交 issue 时**不要**粘贴密码、Cookie、token 或真实用户数据。
