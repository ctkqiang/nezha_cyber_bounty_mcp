## [Unreleased]

## [1.0.0] - 2026-12-10

- 首个正式版本：纯 Ruby MCP（stdio，JSON-RPC 2.0）服务端。
- 内置 16 家中国平台适配器：补天、CNVD、腾讯 TSRC、小米 MiSRC、快手 KSRC、阿里 ASRC、字节 ByteSRC、百度 BSRC、京东 JSRC、美团 MSRC、滴滴 DSRC、华为 SRC、360 SRC、网易 NSRC、OPPO OSRC、vivo vSRC。
- 27 个解耦工具：授权范围、认证、桥接、技能、报告、提交、CVSS、去重、封禁检查。
- 运行时读取 `lib/nezha_cyber_bounty_mcp/skills/*.md`：13 个中文技能文件（总则 + 11 类漏洞 + 报告规范）。
- AES-256-GCM 加密保险库：账号密码、Cookie 登录态本地加密，支持口令派生（PBKDF2）。
- BAN=DDoS：`guards/ban_list.rb` 与报告校验器双重拦截压力测试/流量工具命令。
- 报告七道门校验：授权范围、标题、复现步骤、影响、证据、CVSS、合规与本地去重。
- 本地浏览器桥接（127.0.0.1 + Bearer Token）：登录态同步、表单填充命令、提交回执。
- Chrome/Edge MV3 扩展：同步 Cookie、按中文标签填表、可选自动提交、回执回传。
- MCP Resources（技能/平台/范围/报告/桥接）与 3 个中文 Prompts。
- 彩色中文结构化日志：stderr + 无 ANSI 的 `mcp.log` 明文副本；`NEZHA_LOG_COLOR`/`NO_COLOR` 控制颜色；不记录参数与凭证。
- 支持 MCP 协议版本 `2025-11-25`，并实现 `resources/templates/list`（技能/报告模板）。
- 66 个 minitest 用例，覆盖加密、守卫、技能、CVSS、报告、工具、桥接、日志和 MCP 协议。
