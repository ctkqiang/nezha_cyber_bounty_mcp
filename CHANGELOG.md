## [Unreleased]

- 品牌统一为「哪吒网络安全渗透MCP」（CLI 横幅、文档、扩展、Logo 元数据、MCP instructions）。
- README 安装/MCP 章节按 `nzhackeronemcp` 中文风格重写：环境要求、国内 Ruby 镜像、
  两命令安装、多客户端 MCP 配置矩阵、MCP 协议与能力；新增 `make setup` 一键安装。

## [1.8.0] - 2026-12-11

### 新增

- `--full-offensive` 模式（默认开启）：跳过授权问答/范围收集/计划批准，
  预算 480 分钟（`--time N` 覆盖），全部技能类别 × 最大深度；
  `NEZHA_FULL_OFFENSIVE=0` 关闭，`--full-offensive`/`--dangerous` 单次覆盖；
- 私网/保留地址仍要求 `scope_set` 显式登记；BAN=DDoS 与 `submit_confirm` 原样确认不变；
- 新增内置技能 `full-offensive`（技能总数 246）；
- 报告七道门在 full-offensive 下使用假定范围，私网目标仍拒绝；
- CLI 增加 `--full-offensive`/`--dangerous`/`--no-full-offensive`。

### 变更

- 版本 1.7.0 → 1.8.0；测试 127 runs / 1734 assertions；
- 文档、README、第三方声明补充 opencode-pentester MIT 语义来源。

## [1.7.0] - 2026-12-11

### 新增

- 启动客户端配置改为**单行 JSON + 日志前缀**：
  `CONFIG 客户端配置（...） {"mcpServers":{...}}`；
- 启动时自动复制客户端配置到剪贴板：
  - `NEZHA_COPY_CONFIG=claude`（默认）/`opencode`/`off`；
  - macOS `pbcopy`、Wayland `wl-copy`、X11 `xclip/xsel`、Windows `clip`；
  - 复制成功/失败均以 CONFIG/TRACE 行记录；
- `NEZHA_COPY_CONFIG=off` 关闭自动复制。

### 变更

- 请求/响应日志保持单行 JSON（JSON.generate + Redactor + 截断）；
- 移除 BEGIN/END 多行配置块，统一为 logger 风格；
- 测试 104 → 106，断言 1591 → 1600；版本 1.6.0 → 1.7.0。

### 质量

- 106 runs / 1600 assertions / 0 failures；
- 实际运行验证：CONFIG 单行、剪贴板内容为合法 JSON；
- stdout 仍只有 JSON-RPC。

## [1.6.0] - 2026-12-11

### 新增

- 完整交互日志（默认开启）：
  - `TRACE 请求体`：记录 id、方法、完整参数 JSON；
  - `TRACE 响应体`：记录 id、方法、完整响应 JSON；
  - `INIT`：客户端名称/版本/协议/能力、父进程 PID，以及
    `CLAUDE_CODE_*`/`OPENCODE_*` 等环境键提示（只记录键名）；
  - 便于在 Claude Code / OpenCode 日志中看到“谁调用、调什么、返回什么”。
- 敏感字段深度脱敏：`password/token/secret/cookie/authorization/csrf`
  等键的值统一显示为 `[REDACTED]`，包括数组/对象；
- `NEZHA_LOG_PAYLOAD`（默认 `full`；`off/summary` 关闭完整体）与
  `NEZHA_LOG_PAYLOAD_MAX`（默认 262144 字节，超出截断）。

### 变更

- 日志响应体在 `result_response/error_response` 中统一记录；
- 测试 103 → 104、断言 1581 → 1591；版本 1.5.0 → 1.6.0；
- 日志仍只走 stderr，stdout 仍只有 JSON-RPC。

### 质量

- 104 runs / 1591 assertions / 0 failures；
- 验证 password 日志显示 `[REDACTED]`；
- `NEZHA_LOG_PAYLOAD=off` 时无请求/响应体但保留 TOOL/RPC 摘要。

## [1.5.0] - 2026-12-11

### 新增

- MCP 启动时在 stderr 打印**可复制**的客户端配置：
  - Claude Desktop / Cursor / Gemini / VS Code（`mcpServers`）；
  - OpenCode（`mcp` 字段）；
  - 使用 `BEGIN NEZHA MCP CONFIG` / `END NEZHA MCP CONFIG` 标记，
    JSON 行不带日志前缀，可直接复制；
  - 内容包含当前 Ruby、exe 绝对路径、`NEZHA_HOME`、日志级别，不含凭证。
- 新增 `NEZHA_PRINT_CONFIG` 环境变量（默认开启，`0/false/no/off` 关闭）。
- 新增 `MCP::ClientConfig`，统一生成两种客户端配置。

### 变更

- 测试 99 → 103，断言 1551 → 1581；版本 1.4.0 → 1.5.0。
- 日志级别新增 `CONFIG`（青色），配置块仍写入 `mcp.log` 明文。
- 文档补充启动配置、环境变量与关闭方式。

### 质量

- 103 runs / 1581 assertions / 0 failures；
- stdout 仍只输出 JSON-RPC；配置块只走 stderr。

## [1.4.0] - 2026-12-11

### 新增

- 导入 `hypnguyen1209/offensive-claude` 的 38 个 `SKILL.md` 中文逐句翻译
  （MIT，上游提交 `7baa2fdea777f638a63b8a7071ef973881bdbfcc`）：
  AD 攻击、AI Agent 红队、AI 安全、浏览器利用、CI/CD 供应链、云安全、
  编码掌握、容器/K8s 逃逸、加密分析、EDR 规避、Engagement Flow、
  Exploit 开发、事件响应、初始访问、键盘记录、恶意分析、移动、网络、
  OPSEC、Linux/Windows 提权、侦察、红队运营、逆向、Scope/Finding/
  Threat-Model 纪律、Shellcode、威胁狩猎、漏洞分析、Web 渗透、
  Windows 边界/缓解、无线 RF 等。
- 新增 `awesome/offensive-claude/**` 目录；每个文件保留 source/license/author
  与文末来源声明；上游 references/scripts 未导入，文末给出 source 链接。
- `THIRD_PARTY_NOTICES.md` 增加 offensive-claude MIT 署名与修改说明。

### 变更

- 技能总数 207 → 245（13 内置 + 194 awesome + 38 offensive-claude）。
- README/doc 计数、技能分类、第三方声明同步更新。
- 版本升至 1.4.0。

### 质量

- offensive-claude 38/38 通过结构 QA：标题/围栏/表格/链接/footer/元数据，
  `problems=0`；
- 全量 99 tests / 1551 assertions 通过；
- 194/194 awesome 翻译 QA 保持不变。

## [1.3.0] - 2026-12-10

### 新增

- 安全框架层：MITRE ATT&CK、STRIDE、PASTA、OWASP Top 10 2021、
  NIST CSF 2.0 与 NIST SP 800-115 映射。
- 工具：`framework_map`（漏洞类型映射/目录）、`threat_model`
  （中文威胁建模）、`report_enrich`（为已有报告补充框架）。
- 报告自动映射：`report_draft` 根据 `vuln_class` 写入 frameworks，
  `report_preview` 渲染“安全框架映射”章节。
- 新增 GitBook 文档 `doc/frameworks.md`。

### 变更

- 工具 41 → 44；测试 92 → 99；版本 1.2.0 → 1.3.0。
- README 增加安全框架章节与工具表。

### 质量

- 99 runs / 1437 assertions / 0 failures；
- 框架映射覆盖 22 类漏洞（含别名）；
- FOFA/Censys 测试仍使用 FakeHttp，不发真实请求。

## [1.2.0] - 2026-12-10

### 新增

- FOFA 与 Censys 被动侦察：`fofa_search`、`censys_search`，
  `recon_auth_set/status/clear` 加密保存 API 凭据；
  FOFA 使用 email+key+qbase64，Censys 支持 Platform API（PAT+org）
  与 Legacy API（Basic Auth）。
- 17 家中国 SRC 适配器：携程、唯品会、哔哩哔哩、微博、小红书、拼多多、
  荣耀、大疆、理想、微众银行、富途、东方财富、贝壳、58 同城、新浪、
  金山办公、用友，平台总数 16 → 33。
- 一键中文自动赏金：`bounty_auto` 创建/恢复目标并循环推进可判定步骤，
  返回中文进度、下一步动作与恢复提示；CLI `auto`、Prompt `auto_bounty`。
- `bounty_auto` 在未登记授权时返回 `blocked` + `scope_set` 动作，不会
  替用户声明授权；`submit_confirm` 永不自动执行。

### 变更

- 工具总数 35 → 41；MCP Prompts 4 → 5；测试 82 → 92。
- README 增加 FOFA/Censys 与一键自动赏金章节。
- 版本升至 1.2.0。

### 质量

- 92 runs / 1365 assertions / 0 failures；
- 194/194 技能翻译结构 QA 仍通过；
- FOFA/Censys 测试使用 FakeHttp，不发真实 API 请求。

## [1.1.0] - 2026-12-10

### 新增

- 彩色 CLI（`help`/`doctor`/`status`/`platforms`/`skills`/`goals` 等）：
  中英文混排宽度计算、ANSI 颜色、进度条、表格、`NO_COLOR`/`NEZHA_COLOR`。
- 自动目标引擎：`goal_create` 把高层目标拆成授权、登录态、技能计划、
  侦察、验证、报告、校验、提交、回执步骤并持久化到 `goals.json`。
- 循环工程：`goal_advance` 自动推进可判定步骤，`goal_loop` 反复推进直到
  完成或遇到人工门；`goal_next`/`goal_complete`/`goal_block`/`goal_status`/
  `goal_list` 配套。
- MCP `engineering_loop` 提示词与 `nezha://goals` 资源/模板。
- MCP 日志默认最大 verbosity（`trace`）：请求参数键、工具名、结果、
  大小、耗时、生命周期；`logging/setLevel` 可在运行时调整。
- 开发 Makefile：彩色 help、install/test/syntax/check/ci/build/doctor/
  platforms/skills/goals/docs-check/clean/release。
- GitBook 风格 `doc/` 文档站（架构、CLI、MCP、目标、报告、平台、技能、
  桥接、日志、安全、开发、FAQ、第三方声明）。
- GitHub Actions CI（Ruby 3.2/3.3/3.4）。
- 项目 SVG Logo 与 PwnCamera 风格中文 README。

### 技能

- 导入 awesome-offensive-security-skills 的 194 篇中文逐句翻译：
  191 个 SKILL.md + 3 个共享参考；覆盖 AI 红队、API 安全、Web 漏洞、
  深挖实验、AD/云、网络、移动、红队、应急响应、恶意分析、OSINT 等。
- 技能加载器支持嵌套目录、相对路径 id、`description/source/license/author`
  元数据与 `playbook_sources` 限流。
- 新增 `THIRD_PARTY_NOTICES.md`，保留 Apache-2.0/MIT 来源与修改说明。

### 变更

- 版本升至 1.1.0。
- `report_draft` 支持 `goal_id` 自动关联目标。
- MCP Resources 新增 `nezha://goals`、`nezha://goals/{id}` 与模板。
- 工具数量从 27 增至 35。

### 质量

- 82 个 minitest 用例、1241+ 断言通过。
- 194/194 翻译文件通过结构 QA（标题/围栏/表格/链接/footer/元数据）。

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
