# 哪吒网络安全渗透MCP 提交助手（浏览器扩展）

与 `nezha-cyber-bounty-mcp` 的本地桥接服务配合使用，支持 Chrome / Edge（Manifest V3）。

## 功能

1. **同步登录态**：在浏览器中手动登录补天 / CNVD / 企业 SRC 后，读取 Cookie（含 HttpOnly）并加密保存到本机 MCP 保险库。
2. **自动填表**：MCP 执行 `submit_prepare` / `submit_confirm` 后，扩展领取 `fill_form` 命令，打开平台提交页并按中文标签填充字段。
3. **自动提交（可选）**：默认关闭；开启 `allowAutoSubmit` 后，`submit_confirm` 会触发点击提交按钮。请在确认平台条款允许后使用。
4. **回传回执**：提交后把页面 URL/标题回传，报告状态更新为 `submitted`。

## 安装

1. 启动 MCP 后调用工具 `bridge_start`，获得 Endpoint 与 Token（也可查看 `~/.nezha-cyber-bounty-mcp/bridge.token`）。
2. 打开 `chrome://extensions` → 右上角开启「开发者模式」→「加载已解压的扩展程序」→ 选择本目录 `extension/`。
3. 点击扩展图标，填写 Endpoint（默认 `http://127.0.0.1:8720`）与 Token，选择平台，保存。
4. 打开平台页面**手动登录**（验证码/2FA 无法自动化），点击「同步登录态」。
5. 回到 MCP：`report_validate` → `submit_prepare`，扩展弹窗点「立即领取并执行命令」或在 30 秒内自动领取。

## 安全说明

- 桥接只监听 `127.0.0.1`，带 Bearer Token 校验；Token 文件权限 0600。
- Cookie 只保存在本机加密保险库，不会上传到任何第三方。
- 扩展不会绕过验证码、2FA 或平台风控。
- `allowAutoSubmit` 默认关闭，建议保持关闭并人工确认后再提交。
- 禁止将本扩展用于未授权目标；DDoS/压力测试属于硬性封禁动作。

## 与其它浏览器 MCP 的关系

如果你使用 Chrome DevTools MCP 等浏览器自动化工具，可以跳过本扩展：
`submit_prepare` 返回的 `browser_payload` 包含字段名、中文标签与值，直接交给浏览器 MCP 执行填表即可。
