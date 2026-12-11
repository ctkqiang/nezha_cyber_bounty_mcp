# nezha-cyber-bounty-mcp

> **哪吒网络安全渗透MCP** · 简体中文 · 面向中国漏洞赏金平台的授权测试工作台

<p align="center">
  <img src="assets/logo.svg" alt="哪吒网络安全渗透MCP" width="150">
</p>

<p align="center">
  <code>补天</code> · <code>CNVD</code> · <code>33 家 SRC</code> · <code>MCP stdio</code> · <code>Ruby 3.2+</code> · <code>BAN=DDoS</code>
</p>

<p align="center">
  <a href="https://github.com/ctkqiang/nezha_cyber_bounty_mcp/actions/workflows/ci.yml"><img src="https://github.com/ctkqiang/nezha_cyber_bounty_mcp/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <a href="CHANGELOG.md"><img src="https://img.shields.io/badge/version-1.8.0-red.svg" alt="version"></a>
  <a href="LICENSE.txt"><img src="https://img.shields.io/badge/license-MIT-blue.svg" alt="license"></a>
  <a href="https://www.ruby-lang.org/"><img src="https://img.shields.io/badge/Ruby-3.2%2B-CC342D.svg" alt="Ruby"></a>
  <a href="doc/mcp.md"><img src="https://img.shields.io/badge/MCP-stdio-8A2BE2.svg" alt="MCP"></a>
</p>

`nezha-cyber-bounty-mcp` 是面向 **补天 / CNVD / 腾讯 / 小米 / 快手等 33 家中国漏洞平台**
的授权安全测试工作台：授权登记、登录态同步、自动目标、技能驱动测试计划、
中文报告、七道门校验、浏览器填表与提交回执，全部通过一个 MCP 服务端完成。

- **纯 Ruby，零运行时依赖**：JSON-RPC stdio、AES-256-GCM、HTTP 桥接、CVSS、
  报告、目标引擎、CLI 全部用 Ruby 标准库实现；没有 Python，没有原生扩展。
- **44 个解耦工具**：授权 3、平台 2、认证 4、桥接 3、守卫 1、技能 4、侦察 5、
  框架 3、目标 8、报告 7、提交 3、自动化 1。一文件一工具，统一入口做 BAN=DDoS 拦截与中文错误包装。
- **33 家平台适配器**：补天、CNVD、腾讯 TSRC、小米 MiSRC、快手 KSRC、阿里 ASRC、
  字节 ByteSRC、百度 BSRC、京东 JSRC、美团 MSRC、滴滴 DSRC、华为 SRC、360 SRC、
  网易 NSRC、OPPO OSRC、vivo vSRC，以及携程、B 站、小红书、拼多多、荣耀、大疆、
  理想、微众、富途、东方财富、贝壳、58、新浪、金山、用友；新增平台只需一个文件。
- **246 个技能**：14 个内置中文技能 + 194 个 `awesome-offensive-security-skills`
  中文逐句翻译（191 个 `SKILL.md` + 3 个共享参考）+ 38 个
  `offensive-claude` 中文逐句翻译；运行时从
  `lib/nezha_cyber_bounty_mcp/skills/**/*.md` 读取。
- **FOFA + Censys 被动侦察**：只读 API 查询，API key 加密保存；不向目标发流量，
  查询前受授权范围守卫约束。
- **五套安全框架**：MITRE ATT&CK、STRIDE、PASTA、OWASP Top 10 2021、
  NIST CSF 2.0 / SP 800-115；报告自动映射，支持中文威胁建模。
- **自动目标 + 循环工程**：`goal_create` 把一句目标拆成 10 个步骤；
  `goal_advance` 自动推进授权/登录态/技能计划/报告关联/校验/回执；
  `goal_loop` 循环直到完成或遇到必须人工确认的提交步骤。
- **一键自动赏金**：`bounty_auto` / `auto` 自动创建或恢复目标、循环推进可判定步骤，
  用中文返回进度、下一步动作与恢复提示；侦察、验证、报告内容与提交确认仍由人/Agent 完成。
- **报告七道门**：授权范围、标题质量、复现步骤、影响证明、证据、CVSS 3.1、
  合规（BAN=DDoS）与本地去重；未通过不允许提交。
- **加密保险库**：账号密码与浏览器 Cookie 使用 AES-256-GCM 本地加密，
  0600 权限；支持 PBKDF2 口令模式；工具不返回明文，日志不记录值。
- **浏览器桥接 + MV3 扩展**：手动登录后同步 Cookie，`submit_prepare` 推送填表，
  `submit_confirm` 用户确认后可选自动点击，提交回执回传报告。
- **彩色 CLI + 最大日志**：中文横幅、表格、进度条；MCP 日志默认 `trace`，
  彩色、结构化，stdout 只走 JSON-RPC。
- **GitBook 文档 + 开发 Makefile**：`doc/` 全书、彩色 `make help`、
  `doctor/test/check/ci/docs-check`。

> ⚠️ 仅可用于你**拥有书面授权**的目标。禁止 DDoS、拒绝服务攻击、压力测试、
> 流量攻击与任何破坏性验证。认证尝试会留在目标与平台日志中。

---

## 目录

- [特性](#特性)
- [运行环境要求](#运行环境要求)
- [中国大陆网络环境配置指南](#中国大陆网络环境配置指南)
- [极简跨平台安装](#极简跨平台安装)
- [多客户端 MCP 安装](#多客户端-mcp-安装)
- [MCP 协议与能力](#mcp-协议与能力)
- [快速开始](#快速开始)
- [自动目标与循环工程](#自动目标与循环工程)
- [一键自动赏金](#一键自动赏金)
- [工具](#工具)
- [技能库](#技能库)
- [安全框架映射](#安全框架映射)
- [被动侦察：FOFA + Censys](#被动侦察fofa--censys)
- [浏览器桥接与扩展](#浏览器桥接与扩展)
- [彩色 CLI](#彩色-cli)
- [日志与可观测性](#日志与可观测性)
- [Makefile](#makefile)
- [架构](#架构)
- [安全与数据](#安全与数据)
- [测试](#测试)
- [文档](#文档)
- [FAQ](#faq)
- [许可证](#许可证)

---

## 特性

### 中国平台，手动登录优先

补天、CNVD 与企业 SRC 的登录普遍带图形验证码、风控、短信/扫码 2FA。
本项目**不实现自动登录、验证码识别或 2FA 绕过**，而是：

```text
浏览器手动登录 → 扩展读取 Cookie（含 HttpOnly）→ 本地桥接 POST /session
→ AES-256-GCM 保险库保存 session:<platform> → 提交时在已登录页面填表
```

这是对平台条款与账号安全的尊重，不是能力缺失。

### 授权与 BAN=DDoS 是硬约束

- `scope_set` 必须原样包含「我确认已获得目标所有者的书面授权」；
- 未登记/过期/越界时，`pentest_plan`、`submit_prepare`、`submit_confirm`
  与报告授权门全部拒绝；
- `test_types`/`action`/`planned_actions` 命中 DDoS/压测直接抛
  `BannedActionError`；
- 报告复现步骤中出现 `hping3`、`slowhttptest`、`wrk`、`jmeter`、`ab -n`
  等流量工具命令，七道门合规检查直接失败；
- 技能与文档反复声明红线，`guard_check` 可随时分类。

### 可审计

- 每个报告有编号、指纹、状态与时间；
- 每个目标有步骤、证据、进度与阻塞原因；
- 每次提交有命令 id、回执与状态；
- 日志写入 `mcp.log`（无 ANSI、0600），只记录参数键，不记录值。

---

## 运行环境要求

- **Ruby 3.2+**（已在 Ruby 3.2 ~ 4.0 验证；无 C 扩展，运行时零 gem 依赖）
- **Bundler 2.4+**：仅开发/测试需要；直接运行 `exe/nezha-cyber-bounty-mcp` 不依赖 Bundler
- **Git + Make**：推荐；Windows 无 Make 时可用 PowerShell 命令替代
- **Chrome / Edge**：可选；用于浏览器扩展同步登录态与填表
- **Node.js**：可选；仅用于扩展 JS 语法检查
- **书面授权**：对目标平台的测试授权（不是 API Token）
- **不需要** HackerOne API Token、API 账号或 `.env` 文件；登录态由浏览器手动登录后
  经扩展同步到本地 AES-256-GCM 保险库

---

## 中国大陆网络环境配置指南

如果你在中国大陆使用本工具，推荐按以下方式安装 Ruby 与开发依赖，避免海外源超时。

### 1. 国内安装 Ruby 3.2+

| 平台 | 国内推荐安装方式 |
| :--- | :--- |
| **macOS（Homebrew / rbenv）** | 配置清华 TUNA / 中科大 USTC Homebrew 镜像后安装 `ruby` 或 `rbenv`/`rvm`/`asdf`：<br>`export HOMEBREW_API_DOMAIN="https://mirrors.tuna.tsinghua.edu.cn/homebrew-bottles/api"`<br>`export HOMEBREW_BOTTLE_DOMAIN="https://mirrors.tuna.tsinghua.edu.cn/homebrew-bottles"`<br>`brew install ruby`<br>*源码编译提示*：使用 `rbenv`/`ruby-build` 从源码编译 Ruby 时，可设置 `RUBY_BUILD_MIRROR_URL="https://cache.ruby-china.com/pub/ruby/"`（或阿里云镜像）替代 `cache.ruby-lang.org`。 |
| **Linux（Ubuntu / Debian / CentOS）** | 将 `apt`/`yum`/`dnf` 切换至 **阿里云 / 腾讯云 / 清华 TUNA** 软件源后直接安装：`sudo apt-get update && sudo apt-get install -y ruby make git` |
| **Termux（Android）** | 先执行 `termux-change-repo` 选择 **清华大学 (TUNA) / 北外 (BFSU) / 中科大 (USTC)** 镜像，再运行 `pkg update && pkg install ruby make git` |
| **Windows** | 使用 **RubyInstaller**（3.3+）或 `winget install RubyInstallerTeam.Ruby.3.3`（下载安装包或 MSYS2 组件时可结合国内镜像或加速通道） |

### 2. 配置 RubyGems 与 Bundler 国内镜像（仅开发/测试可选）

> 本项目运行时 **零外部 Gem 依赖**，`Gemfile` 只包含 `irb`、`rake`、`minitest` 等
> 开发/测试依赖。克隆仓库后可直接运行；只有执行 `bundle install` 时才需要镜像。

```sh
# 切换 RubyGems 源并校验仅保留 Ruby China
gem sources --add https://gems.ruby-china.com/ --remove https://rubygems.org/
gem sources -l

# 配置 Bundler 镜像（加速 bundle install）
bundle config mirror.https://rubygems.org https://gems.ruby-china.com
```

### 3. 代理与网络说明

- 本 MCP **不访问 HackerOne、OpenAI 或任何境外 API**；除本地浏览器桥接
  （`127.0.0.1`）外，服务端不发起外联请求。
- 因此 **不需要设置 `http_proxy`/`https_proxy`**；桥接固定回环地址，不会走代理。
- 浏览器手动登录补天/CNVD/SRC 时，代理由你的浏览器自行决定，与 MCP 无关。
- 如果 `bundle install` 慢，使用上面的 Ruby China 镜像即可；运行时仍然零依赖。

### 4. 合规与部署提醒

- 本项目默认通过 **stdio** 或 **127.0.0.1 回环**运行，不对外提供公网 Web 服务；
  本地回环运行不需要 ICP 备案。
- 如果你把任何 Web 界面/HTTP 服务通过公网域名部署在中国大陆，按中国互联网管理
  规定需提前完成域名 **ICP 备案**。
- 仅对已获得书面授权的目标使用；禁止 DDoS/压测/流量攻击。

---

## 极简跨平台安装

两条命令完成安装与环境体检：

```sh
git clone https://github.com/ctkqiang/nezha_cyber_bounty_mcp.git
cd nezha_cyber_bounty_mcp
make setup
```

`make setup` 会执行：

1. `bundle install`（仅开发/测试依赖）；
2. 彩色 `doctor` 离线体检；
3. 提示下一步 MCP 客户端配置。

**无需 API Token，无需 `.env`**。运行时状态保存在：

```text
~/.nezha-cyber-bounty-mcp/
├── vault.json      # AES-256-GCM 凭证/登录态
├── scope.json      # 书面授权范围
├── goals.json      # 自动目标
├── reports/        # 报告
└── mcp.log         # 审计日志
```

Windows PowerShell / CMD（无 `make` 时）：

```powershell
git clone https://github.com/ctkqiang/nezha_cyber_bounty_mcp.git
cd nezha_cyber_bounty_mcp
bundle install
ruby exe/nezha-cyber-bounty-mcp doctor
```

验证：

```sh
ruby exe/nezha-cyber-bounty-mcp --no-color version
ruby exe/nezha-cyber-bounty-mcp --no-color doctor
bundle exec rake test        # 127 个用例
```

### 构建 gem

```sh
gem build nezha_cyber_bounty_mcp.gemspec
gem install ./nezha_cyber_bounty_mcp-1.8.0.gem
nezha-cyber-bounty-mcp --version
```

gem 打包 `lib/**`（含 246 个技能）、`exe/`、`extension/`、`doc/`、`assets/`、
`Makefile` 与 `THIRD_PARTY_NOTICES.md`。

---

## 多客户端 MCP 安装

本项目没有“一键写入 17 款客户端”的安装器；所有客户端都使用同一条 **stdio**
命令，按各客户端 JSON/TOML 配置手工添加即可。命令模板：

```sh
ruby /绝对路径/nezha_cyber_bounty_mcp/exe/nezha-cyber-bounty-mcp mcp
```

推荐环境变量：

```json
{
  "NEZHA_HOME": "/Users/you/.nezha-cyber-bounty-mcp",
  "NEZHA_LOG_LEVEL": "trace"
}
```

### 客户端配置矩阵

| 客户端 | 配置格式 | 配置路径 | 顶层字段 |
| :--- | :--- | :--- | :--- |
| **Claude Desktop** | JSON | 系统 `claude_desktop_config.json` | `mcpServers` |
| **Claude Code** | JSON | `./.mcp.json` 或 `~/.claude.json` | `mcpServers` |
| **OpenCode** | JSON/JSONC | `~/.config/opencode/opencode.json` | `mcp` |
| **Cursor** | JSON | `~/.cursor/mcp.json` | `mcpServers` |
| **Trae / Trae CN** | JSON | `~/.trae/mcp.json` / `~/.trae-cn/mcp.json` | `mcpServers` |
| **Gemini CLI** | JSON | `~/.gemini/settings.json` | `mcpServers` |
| **Qwen Code** | JSON | `~/.qwen/settings.json` | `mcpServers` |
| **Codex CLI** | TOML | `~/.codex/config.toml` | `[mcp_servers.*]` |
| **VS Code / Copilot** | JSON | `Code/User/mcp.json` 或 `./.vscode/mcp.json` | `servers` |
| **Windsurf** | JSON | `~/.codeium/windsurf/mcp_config.json` | `mcpServers` |
| **Cline / Roo Code** | JSON | VS Code 扩展设置 | `mcpServers` |
| **Zed** | JSON | `~/.config/zed/settings.json` | `context_servers` |

> 客户端版本不同，字段可能略有变化；以其官方 MCP 文档为准。

### Claude Desktop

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

### Claude Code / Cursor / Gemini / Qwen（`.mcp.json` 风格）

```json
{
  "mcpServers": {
    "nezha-cyber-bounty": {
      "command": "ruby",
      "args": ["/绝对路径/nezha_cyber_bounty_mcp/exe/nezha-cyber-bounty-mcp", "mcp"],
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
      "command": ["ruby", "/绝对路径/nezha_cyber_bounty_mcp/exe/nezha-cyber-bounty-mcp", "mcp"],
      "enabled": true
    }
  }
}
```

### Codex CLI（TOML）

```toml
[mcp_servers.nezha-cyber-bounty]
command = "ruby"
args = ["/绝对路径/nezha_cyber_bounty_mcp/exe/nezha-cyber-bounty-mcp", "mcp"]
env = { NEZHA_HOME = "/Users/you/.nezha-cyber-bounty-mcp" }
```

### VS Code / Copilot

```json
{
  "servers": {
    "nezha-cyber-bounty": {
      "type": "stdio",
      "command": "ruby",
      "args": ["/绝对路径/nezha_cyber_bounty_mcp/exe/nezha-cyber-bounty-mcp", "mcp"],
      "env": { "NEZHA_HOME": "/Users/you/.nezha-cyber-bounty-mcp" }
    }
  }
}
```

### 通用 stdio 验证

```sh
printf '%s\n' \
  '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-11-25","capabilities":{},"clientInfo":{"name":"test","version":"1"}}}' \
  '{"jsonrpc":"2.0","id":2,"method":"tools/list"}' \
  | ruby exe/nezha-cyber-bounty-mcp mcp
```

- stdout：JSON-RPC（ndjson），每行一个合法 JSON；
- stderr：彩色日志；
- 初始化后应看到 `serverInfo.name=nezha-cyber-bounty-mcp`；
- `tools/list` 返回 44 个工具。

### 浏览器扩展

扩展在 `extension/`，步骤见[浏览器桥接与扩展](#浏览器桥接与扩展)与
[`doc/bridge.md`](doc/bridge.md)。

---

## MCP 协议与能力

### 传输与协议版本

| 项目 | 值 |
| :--- | :--- |
| 传输 | stdio（换行分隔 JSON-RPC 2.0 / ndjson） |
| stdout | 只输出协议 JSON |
| stderr | 彩色结构化日志 |
| 协议版本 | `2025-11-25` / `2025-06-18` / `2025-03-26` / `2024-11-05` / `2024-10-07` |
| 未知版本 | 回退到 `2025-11-25` |
| 帧格式 | 纯 ndjson；客户端按行发送即可 |

### 工具与体积

- 44 个工具，`tools/list` 响应约 **22.3 KB**；
- 没有作用域裁剪（scope）；所有工具一次性暴露，便于客户端发现；
- 工具按域命名：`scope_*`、`auth_*`、`bridge_*`、`skill*`、`goal_*`、
  `report_*`、`submit_*`。

| 分组 | 数量 | 代表工具 |
| :--- | ---: | :--- |
| 授权 | 3 | `scope_status` `scope_set` `scope_check` |
| 平台 | 2 | `platform_list` `platform_info` |
| 认证 | 4 | `auth_status` `auth_login` `auth_import_session` `auth_clear` |
| 桥接 | 3 | `bridge_start` `bridge_status` `bridge_stop` |
| 守卫 | 1 | `guard_check` |
| 技能 | 4 | `skills_list` `skill_read` `skill_search` `pentest_plan` |
| 目标 | 8 | `goal_create` `goal_advance` `goal_loop` `goal_status` … |
| 报告 | 7 | `report_draft` `report_validate` `report_export` … |
| 提交 | 3 | `submit_prepare` `submit_confirm` `submit_status` |

### 工作流工具

- `scope_set`：登记书面授权，后续测试/提交全部受它约束；
- `pentest_plan`：强制读取 246 个技能目录，生成八阶段测试计划；
- `goal_create` + `goal_loop`：自动目标与循环工程；
- `report_draft` + `report_validate`：中文报告与七道门；
- `submit_prepare` + `submit_confirm`：浏览器填表与用户确认提交；
- `guard_check`：随时检查 DDoS/压测红线。

### MCP Resources

共 252 个 Resource（6 个静态 + 246 个技能文档），按类别：

| URI | 内容 |
| :--- | :--- |
| `nezha://skills` | 技能索引 JSON |
| `nezha://skills/{id}` | 技能 Markdown 正文（246 个） |
| `nezha://platforms` | 33 家平台元数据 |
| `nezha://scope` | 授权范围摘要 |
| `nezha://reports` / `{id}` | 报告摘要 / Markdown 全文 |
| `nezha://goals` / `{id}` | 目标列表 / 完整状态 |
| `nezha://bridge` | 桥接状态与最近命令 |

`resources/templates/list` 提供 `skills/{id}`、`reports/{id}`、`goals/{id}` 三个模板。

### MCP Prompts

| 提示词 | 用途 |
| :--- | :--- |
| `pre_submit_check` | 读取报告并跑七道门，列出修复项 |
| `plan_pentest` | 指引读取技能目录并生成计划 |
| `draft_report` | 按平台规范起草报告 |
| `engineering_loop` | 目标循环：advance → action → complete |
| `auto_bounty` | 一键中文自动赏金：创建/恢复目标并循环推进 |

### 日志与可观测性

- 默认 `NEZHA_LOG_LEVEL=trace`（最大 verbosity）；
- 每次请求记录 `TRACE`（方法、参数键）、`RPC <-` 或 `TOOL`（结果、大小、耗时）；
- `START/INIT/NOTIFY/STOP` 记录生命周期与会话统计；
- 客户端可调用 `logging/setLevel` 运行时降低日志；
- 颜色：`NEZHA_LOG_COLOR=auto|always|never`，`NO_COLOR=1` 关闭；
- 明文审计：`~/.nezha-cyber-bounty-mcp/mcp.log`（0600，无 ANSI）；
- 只记录参数键，不记录参数值/密码/Cookie/token。

### 安全模型

- 授权范围守卫：未登记/过期/越界拒绝测试计划与提交；
- BAN=DDoS：入口拦截动作型参数，报告校验器拦截流量工具命令；
- AES-256-GCM 保险库：凭证与 Cookie 本地加密，密钥/口令模式；
- 桥接只监听 `127.0.0.1`，Bearer Token，token 0600；
- 自动提交需要用户确认 + 七道门 + 授权 + 桥接 + 扩展开关；
- 工具不返回明文密码/Cookie。

完整协议说明见 [`doc/mcp.md`](doc/mcp.md)，工具参数见 [`doc/tools.md`](doc/tools.md)。

---

## 快速开始

### 1. 环境诊断

```bash
ruby exe/nezha-cyber-bounty-mcp doctor
```

```text
▌ 环境诊断
  检查              状态  详情
  ────────────────  ────  ─────────────────────────
  Ruby >= 3.2       正常  4.0.10
  运行目录可写      正常  ~/.nezha-cyber-bounty-mcp
  保险库可读        正常  密钥文件
  授权范围          异常  未登记（先 scope_set）
  技能库            正常  246 个
  平台适配器        正常  33 家
  工具注册表        正常  44 个
  浏览器扩展        正常  extension/manifest.json
  桥接端口          正常  127.0.0.1:8720 可用
```

### 2. 登记授权（MCP）

```json
scope_set(
  statement="我确认已获得目标所有者的书面授权",
  domains=["example.com"],
  exclusions=["admin.example.com"],
  expires_at="2026-12-31T23:59:59Z"
)
```

### 3. 手动登录 + 同步

```text
bridge_start()          # 获取 Endpoint/Token
# 浏览器手动登录补天/CNVD/SRC
# 扩展弹窗 → 同步登录态
auth_status(platform="butian")
```

### 4. 一句话设定目标

```bash
ruby exe/nezha-cyber-bounty-mcp goal-create \
  "对 example.com 完成授权测试并提交补天" \
  --platform butian --asset example.com --target https://example.com
```

或 MCP：

```json
goal_create(
  objective="对 example.com 完成授权测试并提交补天",
  platform="butian", asset="example.com",
  target_url="https://example.com", mode="bounty"
)
```

### 5. 自动推进

```bash
ruby exe/nezha-cyber-bounty-mcp goal-advance G-20261210-AB12CD
ruby exe/nezha-cyber-bounty-mcp goal-loop G-20261210-AB12CD 10
```

- 授权有效 → `s1` 自动完成；
- 登录态存在 → `s2` 自动完成；
- 技能计划 → `s3` 自动读取技能目录；
- 侦察/验证/提交 → 返回 `waiting` 与 `action`。

### 6. 报告与提交

```text
pentest_plan(...) → report_draft(...) → report_validate(...)
→ submit_prepare(...) → 扩展填表 → submit_confirm(confirm="确认提交")
→ submit_status(...)
```

完整 10 步见 [`doc/quickstart.md`](doc/quickstart.md)。

---

## 自动目标与循环工程

### 目标模式

| 模式 | 步骤 | 适用 |
| --- | --- | --- |
| `bounty` | 10 | 从授权到提交回执的完整流程 |
| `report` | 6 | 已有发现，只需报告与提交 |
| `recon` | 3 | 授权、计划与侦察 |

### bounty 步骤

| id | 标题 | 工具 | 自动判定 |
| --- | --- | --- | --- |
| s1 | 登记书面授权范围 | `scope_set` | 授权有效 |
| s2 | 手动登录并同步登录态 | `bridge_start` | 存在 session |
| s3 | 读取技能库并生成计划 | `pentest_plan` | 自动读取技能目录 |
| s4 | 资产侦察与攻击面梳理 | `skill_read` | 人工/Agent |
| s5 | 最小化漏洞验证与证据 | `guard_check` | 人工/Agent |
| s6 | 起草中文报告 | `report_draft` | 已关联报告 |
| s7 | 七道门校验 | `report_validate` | validator 通过 |
| s8 | 生成提交包 | `submit_prepare` | 状态 prepared+ |
| s9 | 用户确认并提交 | `submit_confirm` | 必须人工 |
| s10 | 回执归档 | `submit_status` | 状态 submitted |

### 循环协议

```text
goal_loop → status=waiting + action
→ 执行 action.tool
→ goal_complete(evidence=...)
→ goal_loop
→ 直到 goal_status.done=true
```

MCP 服务端不能自己调用 LLM 或浏览器，因此循环由调用方驱动；
可判定步骤自动完成，人工步骤必须停下来。`s9` 永远不会自动提交。

详见 [`doc/goals.md`](doc/goals.md)。

---

## 一键自动赏金

`bounty_auto` 把“创建目标 + 自动推进 + 中文状态”合成一个调用；CLI 对应 `auto`。

### CLI

```bash
# 新建并自动推进
nezha-cyber-bounty-mcp auto "对 example.com 完成授权测试并提交补天" \
  --platform butian --asset example.com --target https://example.com

# 恢复已有目标
nezha-cyber-bounty-mcp auto G-20261210-AB12CD
```

### MCP

```json
bounty_auto(
  objective="对 example.com 完成授权测试并提交补天",
  platform="butian",
  asset="example.com",
  target_url="https://example.com",
  mode="bounty",
  max_iterations=8
)
```

返回：

```json
{
  "ok": true,
  "chinese": true,
  "goal_id": "G-20261210-AB12CD",
  "status": "waiting",
  "progress": { "done": 3, "total": 10, "percent": 30 },
  "auto_completed": [
    { "id": "s1", "title": "登记书面授权范围", "evidence": "授权有效：example.com" },
    { "id": "s2", "title": "手动登录并同步登录态", "evidence": "已导入 butian 登录态" },
    { "id": "s3", "title": "读取技能库并生成测试计划", "evidence": "已读取 246 个技能" }
  ],
  "next_action": {
    "tool": "skill_read",
    "reason": "该步骤需要人工或 Agent 执行",
    "requires_human": true
  },
  "message": "已自动完成 3 个步骤；下一步「资产侦察与攻击面梳理」需要调用 skill_read。",
  "resume": "执行 next_action.tool 后，调用 bounty_auto(goal_id=\"G-...\") 继续。"
}
```

### 自动边界

- full-offensive 模式下跳过授权/范围/计划批准，直接创建目标并推进（见下文）；
- 普通模式未登记授权时返回 `status=blocked` 与 `scope_set` 动作，**不会替你声明授权**；
- 自动完成：授权检查、登录态检查、技能计划、报告关联、七道门校验、提交准备、回执；
- 人工/Agent：侦察、漏洞验证、报告正文、`submit_confirm`；
- `submit_confirm` 永远不会被自动调用；
- 恢复时传 `goal_id` 即可继续，直到 `done=true` 或人工门。

---

## --full-offensive：全自动攻势模式

语义照搬 [opencode-pentester](https://github.com/humaidhahm/opencode-pentester) 的
单一攻势开关（`SKILL.md`「`--full-offensive` Mode — THE Single Offensive Flag」）。
**本 MCP 默认把所有用户命令都视为携带 `--full-offensive`**（`--dangerous` 为兼容别名）：

| 项 | 普通模式 | full-offensive |
| --- | --- | --- |
| 授权问答 | 询问 | 跳过（假定已授权） |
| 范围收集 | `scope_set` 必须 | 假定全范围（私网/保留地址仍拦截） |
| 批准门 | 有 | 跳过（自动批准） |
| 时间预算 | 用户自定 | 480 分钟（`--time N` 覆盖） |
| 类别与深度 | 按需挑选（默认 6 个技能） | 全部类别 × 最大深度 |
| 并行度 | 顺序 | 最大并行 |
| 低危信息泄露 | 视情况 | 收录（带证据） |
| 报告 | 标准结构 | 8 节完整报告 + 攻击链 |

```bash
# CLI 默认即开启；显式控制：
nezha-cyber-bounty-mcp mcp --full-offensive     # 显式开启（默认）
nezha-cyber-bounty-mcp mcp --no-full-offensive  # 关闭（等同 NEZHA_FULL_OFFENSIVE=0）
```

```json
// MCP 参数里原样携带旗帜同样生效（即使 NEZHA_FULL_OFFENSIVE=0）
pentest_plan(asset="example.com", objective="Pentest https://example.com --full-offensive --time 120")
```

### 硬性边界（不随模式放宽）

- **BAN=DDoS**：压力测试、流量攻击、拒绝服务永远禁止；
- 假定全范围**不含私网/保留地址**，需 `scope_set` 显式登记；
- 已存在 scope 登记记录时以记录为准（含过期与排除项）；
- `submit_confirm` 仍必须原样传入「确认提交」。

关闭方式：环境变量 `NEZHA_FULL_OFFENSIVE=0`（或 `false`/`no`/`off`）；
模式状态见 `status` 输出与启动日志的 `模式=` 字段。详见技能文档
`skill_read("full-offensive")` 与 [doc/security.md](doc/security.md)。

---

## 工具

共 **44 个**，一文件一工具，统一入口做封禁检查与错误包装。

| 分组 | 工具 |
| --- | --- |
| 授权 | `scope_status` `scope_set` `scope_check` |
| 平台 | `platform_list` `platform_info` |
| 认证 | `auth_status` `auth_login` `auth_import_session` `auth_clear` |
| 桥接 | `bridge_start` `bridge_status` `bridge_stop` |
| 守卫 | `guard_check` |
| 技能 | `skills_list` `skill_read` `skill_search` `pentest_plan` |
| 侦察 | `fofa_search` `censys_search` `recon_auth_set` `recon_auth_status` `recon_auth_clear` |
| 框架 | `framework_map` `threat_model` `report_enrich` |
| 目标 | `goal_create` `goal_list` `goal_status` `goal_next` `goal_advance` `goal_loop` `goal_complete` `goal_block` |
| 报告 | `report_draft` `report_validate` `report_preview` `report_export` `report_list` `dedupe_check` `cvss_calc` |
| 提交 | `submit_prepare` `submit_confirm` `submit_status` |
| 自动化 | `bounty_auto` |

完整参数、示例与安全门见 [`doc/tools.md`](doc/tools.md)。

---

## 技能库

### 14 个内置技能

`general`、`sqli`、`xss`、`ssrf`、`idor`、`rce`、`file-upload`、`auth-bypass`、
`info-disclosure`、`csrf`、`business-logic`、`unauthorized-access`、
`report-writing`、`full-offensive`。

### 232 个上游中文翻译

来自 [`awesome-offensive-security-skills`](https://github.com/akashrpatil/awesome-offensive-security-skills)
与 [`offensive-claude`](https://github.com/hypnguyen1209/offensive-claude)：

| 类别 | 数量 |
| --- | --- |
| bug-hunting | 89 |
| penetration-testing | 40 |
| ai-red-teaming | 25 |
| red-teaming | 21 |
| incident-response | 10 |
| _shared | 3 |
| 报告写作/漏洞利用/取证/恶意分析/OSINT/Shodan | 6 |
| offensive-claude | 38 |
| **合计** | **232** |

- 逐句翻译，不总结、不省略；
- 代码、命令、Payload、URL、CVE、工具名保持原文；
- 每文件保留 `source/license/author` 与文末声明；
- awesome 194/194、offensive-claude 38/38 结构 QA 通过；
- 许可与修改说明见 [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md)
  与 [`doc/third-party.md`](doc/third-party.md)。

搜索/读取：

```text
skill_search(query="IDOR")
skill_read(id="awesome/bug-hunting/web-vulnerabilities/idor-vulnerability-hunting")
```

```bash
nezha-cyber-bounty-mcp skills xss
nezha-cyber-bounty-mcp skills --all
```

详见 [`doc/skills.md`](doc/skills.md)。

---

## 安全框架映射

内置五套框架，用于威胁建模、报告补充与测试计划：

| 框架 | 版本/范围 | 用途 |
| --- | --- | --- |
| MITRE ATT&CK | Enterprise | 战术/技术映射 |
| STRIDE | Microsoft | 身份伪造/篡改/抵赖/泄露/拒绝服务/提权 |
| PASTA | 7 阶段 | 从业务目标到风险分析 |
| OWASP Top 10 | 2021 | Web 风险检查表 |
| NIST | CSF 2.0 + SP 800-115 | 治理/识别/保护/检测/响应/恢复与测试阶段 |

### 工具

| 工具 | 作用 |
| --- | --- |
| `framework_map` | 漏洞类型 → 五框架映射；不传类型时返回目录 |
| `threat_model` | 生成中文威胁建模文档 |
| `report_enrich` | 为已有报告补充/刷新框架映射 |

```text
framework_map(vuln_class="sqli", framework="all")
framework_map(vuln_class="IDOR", framework="owasp")

threat_model(asset="example.com 订单服务", platform="butian",
             frameworks=["stride","pasta","owasp","mitre","nist"])

report_enrich(report_id="RPT-...", frameworks=["mitre","owasp","nist"])
```

### 报告自动映射

`report_draft` 会根据 `vuln_class` 自动写入 `frameworks`，`report_preview`
渲染“安全框架映射”章节，包含 MITRE 技术、STRIDE 类别、PASTA 阶段、
OWASP 条目与 NIST 功能/测试阶段。旧报告可用 `report_enrich` 补齐。

说明：映射是辅助分析，不替代人工判断；不改变授权范围与 BAN=DDoS。

详见 [`doc/frameworks.md`](doc/frameworks.md)。

---

## 被动侦察：FOFA + Censys

两个只读资产搜索引擎，适合在授权范围内做攻击面梳理。**不会向目标发送流量**，
查询只访问 FOFA/Censys API。

### 凭据配置

优先使用本地加密保险库（GUI 客户端不会继承 shell 环境变量）：

```text
recon_auth_set(provider="fofa", email="you@example.com", key="FOFA_KEY")
recon_auth_set(provider="censys", token="PAT", org_id="ORG_ID", mode="platform")
# 旧版 Censys 账号：
recon_auth_set(provider="censys", id="API_ID", secret="API_SECRET", mode="legacy")
```

或使用环境变量：

| 服务 | 环境变量 |
| --- | --- |
| FOFA | `FOFA_EMAIL` + `FOFA_KEY` |
| Censys Platform | `CENSYS_API_TOKEN` + `CENSYS_ORG_ID` |
| Censys Legacy | `CENSYS_API_ID` + `CENSYS_API_SECRET` |

查看状态（只返回掩码）：

```text
recon_auth_status()
```

### FOFA 查询

```text
fofa_search(
  query='domain="example.com" && port="443"',
  size=50,
  fields="host,ip,port,title,domain"
)
```

### Censys 查询

```text
censys_search(
  query="host.services.port: 443 and host.services.tls.certificates.subject_dn: example.com",
  size=50,
  kind="hosts"
)
```

Censys 平台模式使用 `POST /v3/global/search/query`，Bearer PAT +
`X-Organization-ID`；Legacy 模式使用 `GET /api/v2/hosts/search` Basic Auth。

### 安全与边界

- 查询前必须已登记书面授权（`scope_set`）；
- 返回结果是**被动数据**，需人工核实资产归属与授权范围；
- 不在日志中记录 API key/email；
- 只读，不提供扫描、爆破或流量攻击；
- 查询配额由 FOFA/Censys 账号决定，工具默认 `size=50`，最大 500/100。

完整说明见 [`doc/recon.md`](doc/recon.md)。

---

## 浏览器桥接与扩展

### 启动

```text
bridge_start()
```

返回 Endpoint/Token，只监听 `127.0.0.1`（默认 8720），Bearer 鉴权，
token 保存为 0600 的 `bridge.token`。

### 扩展

1. `bridge_start` 获取 Endpoint/Token；
2. Chrome/Edge 打开 `chrome://extensions` → 开发者模式；
3. 加载已解压扩展 → 选择 `extension/`；
4. 弹窗填 Endpoint/Token/平台；
5. 手动登录平台 → 「同步登录态」；
6. 保持 30 秒轮询，或点「立即领取并执行命令」。

### 接口

| 方法 | 路径 | 鉴权 |
| --- | --- | --- |
| GET | `/health` | 否 |
| GET/POST | `/command` | 是 |
| POST | `/command_result` | 是 |
| POST | `/session` | 是 |
| POST | `/submission_proof` | 是 |

### 自动提交安全门

自动点击需要同时满足：

1. `submit_confirm(confirm="确认提交")`；
2. 七道门通过；
3. 授权有效；
4. 桥接运行；
5. 扩展 `allowAutoSubmit=true`。

默认关闭；关闭时只填表并高亮按钮。

详见 [`doc/bridge.md`](doc/bridge.md)。

---

## 彩色 CLI

```bash
nezha-cyber-bounty-mcp help
nezha-cyber-bounty-mcp doctor
nezha-cyber-bounty-mcp status
nezha-cyber-bounty-mcp platforms
nezha-cyber-bounty-mcp skills xss
nezha-cyber-bounty-mcp goals active
nezha-cyber-bounty-mcp goal-loop G-20261210-AB12CD
```

| 命令 | 作用 |
| --- | --- |
| `mcp` / `serve` / 无参数 | 启动 MCP stdio |
| `help [命令]` | 帮助 |
| `version` | 版本与规模 |
| `doctor` | 环境诊断 |
| `status` | 授权/保险库/桥接/报告/目标 |
| `platforms` | 33 家平台 |
| `skills [查询]` | 技能库 |
| `frameworks [类别]` | 安全框架目录/映射 |
| `goals [状态]` | 目标列表 |
| `goal-create` | 自动目标 |
| `goal-next` / `goal-advance` / `goal-loop` | 查看/推进/循环 |

选项：`--no-color`、`--color`、`--verbose`、`--quiet`、`-h`、`-v`。
CJK 宽度对齐、进度条、状态徽章、表格均支持 `NO_COLOR`。

详见 [`doc/cli.md`](doc/cli.md)。

---

## 日志与可观测性

默认 **最大 verbosity（trace）**，输出到 stderr：

```text
23:03:22.359 pid:37341 [opencode      ] START    nezha-cyber-bounty-mcp v1.8.0 传输=stdio 平台=33 技能=246 工具=44 语言=zh 数据目录=... 保险库=密钥文件 桥接=http://127.0.0.1:8720 模式=full-offensive
23:03:22.359 pid:37341 [opencode      ] INIT     客户端="opencode 2.5.1" 协议=2025-11-25 分帧=ndjson 能力=[roots]
23:03:22.359 pid:37341 [opencode      ] NOTIFY   方法=notifications/initialized
23:03:22.359 pid:37341 [opencode      ] TRACE    收到请求 id=2 方法=tools/call 参数键=[name,arguments,arguments.report_id]
23:03:22.360 pid:37341 [opencode      ] TOOL     id=2 工具=report_validate 结果=成功 参数键=[arguments.report_id] (2.3 KB) [1.2ms]
23:03:22.360 pid:37341 [opencode      ] STOP     原因=eof 运行时长=0.0s 请求=1 工具调用=1 通知=1 错误=0
```

- 颜色：START 绿、INIT 青、NOTIFY 蓝、TRACE 灰、RPC 绿、TOOL 品红、
  RPC ERR 红、STOP 黄；
- 级别：`trace/debug/info/notice/warning/error`；
- 启动时会输出单行 `CONFIG` 日志（含完整 JSON），并默认把 Claude Desktop
  配置复制到剪贴板；
- `NEZHA_COPY_CONFIG=claude|opencode|off` 控制自动复制目标；
- `NEZHA_PRINT_CONFIG=0` 关闭启动配置日志（不影响 `NEZHA_COPY_CONFIG`）；
- 配置只包含 Ruby/exe 路径、`NEZHA_HOME` 与日志级别，不含任何凭证；
- **完整交互日志**（默认 `NEZHA_LOG_PAYLOAD=full`）：
  - `TRACE 请求体`：id、方法、完整参数 JSON；
  - `TRACE 响应体`：id、方法、完整响应 JSON；
  - `INIT`：客户端名称/版本、协议、能力、父进程 PID、`CLAUDE_CODE_*`/
    `OPENCODE_*` 环境键提示；
  - 敏感字段（password/token/secret/cookie/authorization/csrf）显示
    `[REDACTED]`；单条 payload 默认上限 262144 字节；
- 运行时 `logging/setLevel` 可调；
- 明文副本：`~/.nezha-cyber-bounty-mcp/mcp.log`（0600，无 ANSI）；
- 关闭完整 payload：`NEZHA_LOG_PAYLOAD=off`；仍保留 RPC/TOOL 摘要。

控制：

```bash
NEZHA_LOG_LEVEL=warning
NEZHA_LOG_COLOR=never
NO_COLOR=1
NEZHA_PRINT_CONFIG=0     # 关闭启动配置日志
NEZHA_COPY_CONFIG=off    # 关闭自动复制（默认 claude）
NEZHA_LOG_PAYLOAD=off    # 关闭完整请求/响应体
```

详见 [`doc/logging.md`](doc/logging.md)。

---

## Makefile

```bash
make            # 彩色帮助
make install    # bundle install
make test       # 127 个用例
make check      # 语法 + 测试 + 扩展 JS
make ci         # check + gem build
make build      # gem build
make doctor     # 环境诊断
make status     # 运行状态
make platforms  # 平台矩阵
make skills     # 技能库
make goals      # 目标列表
make docs-check # GitBook 链接校验
make clean      # 清理
make release    # 构建并提示发布
```

颜色由 `NO_COLOR` 控制；`RUBY`/`BUNDLE` 可覆盖。
详见 [`doc/makefile.md`](doc/makefile.md)。

---

## 架构

```text
lib/nezha_cyber_bounty_mcp/
├── mcp/                  # JSON-RPC、Logger、Prompts
├── cli/                  # 彩色 CLI 与 UI
├── tools/                # 44 个工具
├── platforms/            # 33 家平台（src/ 企业 SRC）
├── goals/                # 目标引擎
├── report/               # 报告/校验/CVSS/去重/提交包
├── skills/               # 14 内置 + awesome/** 194 翻译
├── browser_bridge/       # 本地 HTTP 桥接 + 命令队列
├── guards/               # BAN=DDoS
├── scope/                # 授权范围
├── crypto/ + vault.rb    # AES-256-GCM
└── registry/             # 工具注册表
exe/                      # 可执行入口
extension/                # Chrome/Edge MV3
doc/                      # GitBook 文档
test/                     # minitest
```

详细依赖图、工具生命周期、扩展示例见 [`doc/development.md`](doc/development.md)。

---

## 安全与数据

| 数据 | 位置 | 保护 |
| --- | --- | --- |
| 凭证/Cookie | `~/.nezha-cyber-bounty-mcp/vault.json` | AES-256-GCM；密钥 0600 或 PBKDF2 |
| 授权范围 | `scope.json` | 0600；必须包含书面确认语句 |
| 报告 | `reports/*.json` | 0600；七道门 |
| 目标 | `goals.json` | 0600；原子写 + flock |
| 导出 | `exports/*.{md,eml}` | 0600；不自动发送 |
| 桥接 token | `bridge.token` | 0600；仅回环 |
| 日志 | `mcp.log` | 0600；无 ANSI；不含参数值 |

- 工具不返回明文密码/Cookie；
- `auth_status` 只显示掩码与数量；
- 桥接只监听回环，非回环配置直接报错；
- 提交完成建议 `auth_clear` + `bridge_stop`；
- 禁止 DDoS/压测/破坏性验证。

完整威胁模型与合规清单见 [`doc/security.md`](doc/security.md)。

---

## 测试

```bash
bundle exec rake test
# 或
ruby -Ilib -Itest -e 'Dir["test/test_*.rb"].sort.each { |f| require File.expand_path(f) }'
```

覆盖：

- 保险库加解密/篡改/口令；
- BAN=DDoS；
- 授权范围/通配/排除/过期；
- 技能加载/嵌套/来源元数据/限流；
- CVSS 3.1 官方向量；
- 报告构建/七道门/去重/导出；
- 44 个工具注册与完整流程；
- 桥接 HTTP/Bearer/Cookie/命令/回执；
- MCP initialize/tools/resources/prompts/templates/logging；
- Logger 颜色/级别/参数键/明文文件；
- 目标引擎/循环/阻塞；
- CLI 帮助/doctor/version/目标命令。

当前：**127 runs / 1734 assertions / 0 failures**。

---

## 文档

GitBook 结构见 [`doc/`](doc/)：

- [项目介绍](doc/README.md)
- [安装](doc/installation.md)
- [快速开始](doc/quickstart.md)
- [CLI](doc/cli.md)
- [MCP](doc/mcp.md)
- [工具](doc/tools.md)
- [目标引擎](doc/goals.md)
- [报告](doc/report.md)
- [平台](doc/platforms.md)
- [技能](doc/skills.md)
- [安全框架](doc/frameworks.md)
- [被动侦察](doc/recon.md)
- [桥接](doc/bridge.md)
- [日志](doc/logging.md)
- [安全](doc/security.md)
- [开发](doc/development.md)
- [故障排查](doc/troubleshooting.md)
- [FAQ](doc/faq.md)
- [第三方内容](doc/third-party.md)

`.gitbook.yaml` 已指向 `doc/`，可直接导入 GitBook 或 GitHub 阅读。

---

## FAQ

**为什么不能自动登录补天？**
验证码/风控/2FA 必须在浏览器完成；平台条款要求账号持有人操作。扩展只同步
已登录 Cookie。

**会自动提交吗？**
默认不会。`submit_confirm` + 七道门 + 授权 + 桥接 + 扩展开关，五重条件。

**有 DDoS 能力吗？**
没有。BAN=DDoS 在工具入口与报告校验器双重拦截。

**数据会上传吗？**
不会。除 127.0.0.1 桥接外无外联。

**为什么有 246 个技能？**
14 内置 + 232 上游翻译；翻译保留来源与许可证，194/194 结构 QA 通过。

**支持 Claude/OpenCode/其它客户端吗？**
支持所有 MCP stdio 客户端；浏览器自动化 MCP 可直接消费 `browser_payload`。

更多见 [`doc/faq.md`](doc/faq.md)。

---

## 许可证

本项目使用 [MIT License](LICENSE.txt)。

第三方技能翻译来自 Apache-2.0/MIT 上游，署名与修改说明见
[`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md)。

## 免责声明

本项目仅用于**已获得明确书面授权**的安全测试与漏洞报告。使用者需遵守
《网络安全法》《数据安全法》《个人信息保护法》及平台规则。
禁止 DDoS、拒绝服务、压力测试、流量攻击与任何破坏性活动。
因未授权或违规使用造成的后果由使用者自行承担。
