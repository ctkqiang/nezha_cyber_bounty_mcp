# nezha-cyber-bounty-mcp

> **哪吒网络安全渗透MCP** · 简体中文 · 面向中国漏洞赏金平台的授权测试工作台

<p align="center">
  <img src="assets/logo.svg" alt="哪吒网络安全渗透MCP" width="150">
</p>

<p align="center">
  <code>补天</code> · <code>CNVD</code> · <code>16 家 SRC</code> · <code>MCP stdio</code> · <code>Ruby 3.2+</code> · <code>BAN=DDoS</code>
</p>

<p align="center">
  <a href="https://github.com/ctkqiang/nezha_cyber_bounty_mcp/actions/workflows/ci.yml"><img src="https://github.com/ctkqiang/nezha_cyber_bounty_mcp/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <a href="CHANGELOG.md"><img src="https://img.shields.io/badge/version-1.1.0-red.svg" alt="version"></a>
  <a href="LICENSE.txt"><img src="https://img.shields.io/badge/license-MIT-blue.svg" alt="license"></a>
  <a href="https://www.ruby-lang.org/"><img src="https://img.shields.io/badge/Ruby-3.2%2B-CC342D.svg" alt="Ruby"></a>
  <a href="doc/mcp.md"><img src="https://img.shields.io/badge/MCP-stdio-8A2BE2.svg" alt="MCP"></a>
</p>

`nezha-cyber-bounty-mcp` 是面向 **补天 / CNVD / 腾讯 / 小米 / 快手等 16 家中国漏洞平台**
的授权安全测试工作台：授权登记、登录态同步、自动目标、技能驱动测试计划、
中文报告、七道门校验、浏览器填表与提交回执，全部通过一个 MCP 服务端完成。

- **纯 Ruby，零运行时依赖**：JSON-RPC stdio、AES-256-GCM、HTTP 桥接、CVSS、
  报告、目标引擎、CLI 全部用 Ruby 标准库实现；没有 Python，没有原生扩展。
- **35 个解耦工具**：授权 3、平台 2、认证 4、桥接 3、守卫 1、技能 4、目标 8、
  报告 7、提交 3。一文件一工具，统一入口做 BAN=DDoS 拦截与中文错误包装。
- **16 家平台适配器**：补天、CNVD、腾讯 TSRC、小米 MiSRC、快手 KSRC、阿里 ASRC、
  字节 ByteSRC、百度 BSRC、京东 JSRC、美团 MSRC、滴滴 DSRC、华为 SRC、360 SRC、
  网易 NSRC、OPPO OSRC、vivo vSRC；新增平台只需一个文件。
- **207 个技能**：13 个内置中文技能 + 194 个 `awesome-offensive-security-skills`
  中文逐句翻译（191 个 `SKILL.md` + 3 个共享参考），运行时从
  `lib/nezha_cyber_bounty_mcp/skills/**/*.md` 读取。
- **自动目标 + 循环工程**：`goal_create` 把一句目标拆成 10 个步骤；
  `goal_advance` 自动推进授权/登录态/技能计划/报告关联/校验/回执；
  `goal_loop` 循环直到完成或遇到必须人工确认的提交步骤。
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
- [安装](#安装)
- [MCP 客户端](#mcp-客户端)
- [快速开始](#快速开始)
- [自动目标与循环工程](#自动目标与循环工程)
- [工具](#工具)
- [技能库](#技能库)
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

## 安装

### 从源码（推荐）

```bash
git clone https://github.com/ctkqiang/nezha_cyber_bounty_mcp.git
cd nezha_cyber_bounty_mcp
bundle install
bundle exec rake test        # 82 个用例
ruby exe/nezha-cyber-bounty-mcp --no-color version
ruby exe/nezha-cyber-bounty-mcp --no-color doctor
```

### 构建 gem

```bash
gem build nezha_cyber_bounty_mcp.gemspec
gem install ./nezha_cyber_bounty_mcp-1.1.0.gem
nezha-cyber-bounty-mcp --version
```

gem 打包 `lib/**`（含 207 个技能）、`exe/`、`extension/`、`doc/`、`assets/`、
`Makefile` 与 `THIRD_PARTY_NOTICES.md`。

### 环境要求

| 项目 | 要求 |
| --- | --- |
| Ruby | >= 3.2 |
| Bundler | >= 2.4（开发） |
| 浏览器 | Chrome/Edge（可选，扩展） |
| Node.js | 可选（扩展语法检查） |

完整说明见 [`doc/installation.md`](doc/installation.md)。

---

## MCP 客户端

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

### 通用 stdio

```bash
ruby /path/to/exe/nezha-cyber-bounty-mcp mcp
```

- stdout：JSON-RPC（ndjson）；
- stderr：彩色日志；
- 支持协议 `2025-11-25` 到 `2024-10-07`；
- 35 个工具、9 类 Resources、4 个 Prompts。

详见 [`doc/mcp.md`](doc/mcp.md)。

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
  技能库            正常  207 个
  平台适配器        正常  16 家
  工具注册表        正常  35 个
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

## 工具

共 **35 个**，一文件一工具，统一入口做封禁检查与错误包装。

| 分组 | 工具 |
| --- | --- |
| 授权 | `scope_status` `scope_set` `scope_check` |
| 平台 | `platform_list` `platform_info` |
| 认证 | `auth_status` `auth_login` `auth_import_session` `auth_clear` |
| 桥接 | `bridge_start` `bridge_status` `bridge_stop` |
| 守卫 | `guard_check` |
| 技能 | `skills_list` `skill_read` `skill_search` `pentest_plan` |
| 目标 | `goal_create` `goal_list` `goal_status` `goal_next` `goal_advance` `goal_loop` `goal_complete` `goal_block` |
| 报告 | `report_draft` `report_validate` `report_preview` `report_export` `report_list` `dedupe_check` `cvss_calc` |
| 提交 | `submit_prepare` `submit_confirm` `submit_status` |

完整参数、示例与安全门见 [`doc/tools.md`](doc/tools.md)。

---

## 技能库

### 13 个内置技能

`general`、`sqli`、`xss`、`ssrf`、`idor`、`rce`、`file-upload`、`auth-bypass`、
`info-disclosure`、`csrf`、`business-logic`、`unauthorized-access`、
`report-writing`。

### 194 个上游中文翻译

来自 [`awesome-offensive-security-skills`](https://github.com/akashrpatil/awesome-offensive-security-skills)：

| 类别 | 数量 |
| --- | --- |
| bug-hunting | 89 |
| penetration-testing | 40 |
| ai-red-teaming | 25 |
| red-teaming | 21 |
| incident-response | 10 |
| _shared | 3 |
| 报告写作/漏洞利用/取证/恶意分析/OSINT/Shodan | 6 |
| **合计** | **194** |

- 逐句翻译，不总结、不省略；
- 代码、命令、Payload、URL、CVE、工具名保持原文；
- 每文件保留 `source/license/author` 与文末声明；
- 194/194 结构 QA 通过；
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
| `platforms` | 16 家平台 |
| `skills [查询]` | 技能库 |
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
23:03:22.359 pid:37341 [opencode      ] START    nezha-cyber-bounty-mcp v1.1.0 传输=stdio 平台=16 技能=207 工具=35 语言=zh 数据目录=... 保险库=密钥文件 桥接=http://127.0.0.1:8720
23:03:22.359 pid:37341 [opencode      ] INIT     客户端="opencode 2.5.1" 协议=2025-11-25 分帧=ndjson 能力=[roots]
23:03:22.359 pid:37341 [opencode      ] NOTIFY   方法=notifications/initialized
23:03:22.359 pid:37341 [opencode      ] TRACE    收到请求 id=2 方法=tools/call 参数键=[name,arguments,arguments.report_id]
23:03:22.360 pid:37341 [opencode      ] TOOL     id=2 工具=report_validate 结果=成功 参数键=[arguments.report_id] (2.3 KB) [1.2ms]
23:03:22.360 pid:37341 [opencode      ] STOP     原因=eof 运行时长=0.0s 请求=1 工具调用=1 通知=1 错误=0
```

- 颜色：START 绿、INIT 青、NOTIFY 蓝、TRACE 灰、RPC 绿、TOOL 品红、
  RPC ERR 红、STOP 黄；
- 级别：`trace/debug/info/notice/warning/error`；
- 运行时 `logging/setLevel` 可调；
- 明文副本：`~/.nezha-cyber-bounty-mcp/mcp.log`（0600，无 ANSI）；
- 隐私：只记录方法/工具/参数键/大小/耗时，不记录参数值、密码、Cookie。

控制：

```bash
NEZHA_LOG_LEVEL=warning
NEZHA_LOG_COLOR=never
NO_COLOR=1
```

详见 [`doc/logging.md`](doc/logging.md)。

---

## Makefile

```bash
make            # 彩色帮助
make install    # bundle install
make test       # 82 个用例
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
├── tools/                # 35 个工具
├── platforms/            # 16 家平台（src/ 企业 SRC）
├── goals/                # 目标引擎
├── report/               # 报告/校验/CVSS/去重/提交包
├── skills/               # 13 内置 + awesome/** 194 翻译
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
- 35 个工具注册与完整流程；
- 桥接 HTTP/Bearer/Cookie/命令/回执；
- MCP initialize/tools/resources/prompts/templates/logging；
- Logger 颜色/级别/参数键/明文文件；
- 目标引擎/循环/阻塞；
- CLI 帮助/doctor/version/目标命令。

当前：**82 runs / 1241 assertions / 0 failures**。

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

**为什么有 207 个技能？**
13 内置 + 194 上游翻译；翻译保留来源与许可证，194/194 结构 QA 通过。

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
