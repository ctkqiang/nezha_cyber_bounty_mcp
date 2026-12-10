# 哪吒网络安全赏金 MCP（中国平台版）

纯 Ruby 实现的 [MCP](https://modelcontextprotocol.io) 服务端，面向中国漏洞赏金平台：**补天、CNVD、腾讯 TSRC、小米 MiSRC、快手 KSRC** 等 16 家 SRC。提供授权范围守卫、BAN=DDoS 封禁、加密凭证保险库、技能驱动的测试计划、中文报告生成与校验，以及配合浏览器扩展的登录态同步和自动填表提交。

> 仅用于**已获得书面授权**的安全测试。项目不实现自动登录、验证码绕过或 DDoS/压力测试。

---

## 特性

- **纯 Ruby 数据层**：stdlib 实现 JSON-RPC stdio、AES-256-GCM、HTTP 桥接，无需 Python，无运行时 gem 依赖。
- **16 家平台适配器**：每个平台一个文件，`configure` 注册即用，新增平台无需改动核心。
- **27 个解耦工具**：一文件一工具，按 `scope_* / auth_* / bridge_* / skills_* / report_* / submit_*` 分域命名。
- **技能系统**：运行时读取 `lib/nezha_cyber_bounty_mcp/skills/*.md`，`pentest_plan` 强制读取技能目录后生成测试清单。
- **BAN=DDoS**：动作型参数（`test_types`/`action`/`planned_actions`）入口拦截；复现步骤中的流量工具命令会被报告校验器拒绝。
- **报告七道门**：授权范围、标题质量、复现步骤、影响证明、证据、CVSS 3.1、合规与本地去重。
- **浏览器桥接**：127.0.0.1 + Bearer Token；Chrome/Edge MV3 扩展同步 Cookie、填表、可选自动提交、回传回执。
- **中文优先**：工具描述、错误信息、提示词、技能、报告模板全部中文。

---

## 支持平台

| 平台 | 标识 | 类型 |
| --- | --- | --- |
| 补天漏洞响应平台 | `butian` | 公益/企业 SRC |
| 国家信息安全漏洞共享平台 | `cnvd` | 漏洞库（支持邮件草稿） |
| 腾讯安全应急响应中心 | `tencent` | SRC |
| 小米安全中心 | `xiaomi` | SRC |
| 快手安全应急响应中心 | `kuaishou` | SRC |
| 阿里、字节、百度、京东、美团、滴滴、华为、360、网易、OPPO、vivo | `alibaba` `bytedance` `baidu` `jd` `meituan` `didi` `huawei` `360` `netease` `oppo` `vivo` | SRC |

所有国内平台默认 `login_mode: manual`：登录普遍带验证码/风控/2FA，**必须浏览器手动登录**，再由扩展同步 Cookie。

---

## 架构

```
lib/nezha_cyber_bounty_mcp/
├── mcp/                  # JSON-RPC stdio 服务端、Resources、Prompts
├── tools/                # 27 个工具，一文件一工具
├── platforms/            # 平台适配器（base + registry + 16 家）
│   └── src/              # 企业 SRC 适配器
├── report/               # 报告构建/校验/存储/去重/CVSS/提交包
├── skills/               # 13 个中文技能文件（运行时读取）
├── browser_bridge/       # 本地桥接 HTTP 服务 + 命令队列
├── guards/               # BAN=DDoS 封禁守卫
├── scope/                # 授权范围守卫
├── crypto/ + vault.rb    # AES-256-GCM 保险库
└── registry/             # 工具注册表
extension/                # Chrome/Edge MV3 扩展
exe/nezha-cyber-bounty-mcp # MCP 启动入口
```

---

## 安装

```bash
git clone https://github.com/ctkqiang/nezha_cyber_bounty_mcp.git
cd nezha_cyber_bounty_mcp
bundle install
bundle exec rake test        # 66 个用例
ruby exe/nezha-cyber-bounty-mcp --version
```

或构建 gem：

```bash
gem build nezha_cyber_bounty_mcp.gemspec
gem install ./nezha_cyber_bounty_mcp-1.0.0.gem
nezha-cyber-bounty-mcp --version
```

---

## 客户端配置

### Claude Desktop

编辑 `claude_desktop_config.json`：

```json
{
  "mcpServers": {
    "nezha-cyber-bounty": {
      "command": "ruby",
      "args": ["/绝对路径/nezha_cyber_bounty_mcp/exe/nezha-cyber-bounty-mcp"],
      "env": {
        "NEZHA_HOME": "/Users/you/.nezha-cyber-bounty-mcp"
      }
    }
  }
}
```

### OpenCode

编辑 `opencode.json`（路径按实际项目调整）：

```json
{
  "mcp": {
    "nezha-cyber-bounty": {
      "type": "local",
      "command": ["ruby", "/绝对路径/nezha_cyber_bounty_mcp/exe/nezha-cyber-bounty-mcp"],
      "enabled": true
    }
  }
}
```

> 其它 MCP 客户端同理：stdio 启动 `ruby exe/nezha-cyber-bounty-mcp` 即可。

---

## 快速开始（标准工作流）

1. **登记授权**

   ```text
   scope_set(statement="我确认已获得目标所有者的书面授权", domains=["example.com"])
   ```

2. **手动登录 + 同步登录态**
   - 在浏览器打开补天/CNVD/SRC 并手动登录（含验证码/2FA）。
   - `bridge_start` 获取 Endpoint 与 Token；安装并配置 `extension/`。
   - 扩展弹窗点「同步登录态」（写入加密保险库），或 `auth_import_session` 粘贴 Cookie。

3. **生成测试计划**（强制读取技能目录）

   ```text
   pentest_plan(asset="api.example.com", target_url="https://api.example.com", bug_classes=["sqli","idor"])
   ```

4. **起草与校验报告**

   ```text
   report_draft(...) → report_validate(report_id) → report_preview(report_id)
   ```

5. **准备提交**

   ```text
   submit_prepare(report_id="RPT-20261210-AB12CD")
   ```

   扩展领取 `fill_form` 命令，打开平台提交页并按中文标签填表；人工复核。

6. **确认提交（可选自动点击）**

   ```text
   submit_confirm(report_id="...", confirm="确认提交")
   ```

   仅当扩展设置开启 `allowAutoSubmit` 时才会自动点击提交；默认只填充并高亮提交按钮。

7. **回执跟踪**

   ```text
   submit_status(report_id="...")   # 扩展回传后自动变为 submitted
   ```

---

## 浏览器扩展

1. 打开 `chrome://extensions` → 开启「开发者模式」→「加载已解压的扩展程序」→ 选择 `extension/` 目录。
2. 填入 `bridge_start` 返回的 Endpoint 与 Token（Token 也保存在 `~/.nezha-cyber-bounty-mcp/bridge.token`，权限 0600）。
3. 手动登录平台 → 点「同步登录态」。
4. 保持扩展可用：扩展每 30 秒轮询一次命令，也可点「立即领取并执行命令」。

**与其它浏览器 MCP 集成**：`submit_prepare` 返回的 `browser_payload` 包含 `submit_url`、`field_labels`、`values`，可直接交给 Chrome DevTools MCP 等浏览器自动化工具执行，无需本扩展。

---

## 彩色结构化日志

MCP 日志全部输出到 **stderr**（stdout 只承载 JSON-RPC 协议），中文、彩色、结构化。真实终端示例：

```text
23:02:59.391 pid:36725 [stdio         ] START    nezha-cyber-bounty-mcp v1.0.0 传输=stdio 平台=16 技能=13 工具=27 语言=zh
23:02:59.392 pid:36725 [opencode      ] INIT     客户端="opencode 2.5.1" 协议=2025-11-25 分帧=ndjson 能力=[roots]
23:02:59.392 pid:36725 [opencode      ] NOTIFY   方法=notifications/initialized
23:02:59.392 pid:36725 [opencode      ] RPC <-   id=2 方法=tools/list 27 个工具（scope=cn） (13.2 KB) [0.1ms]
23:02:59.394 pid:36725 [opencode      ] TOOL     id=5 工具=skills_list 结果=成功 (7.3 KB) [1.0ms]
23:02:59.394 pid:36725 [opencode      ] RPC ERR  id=6 方法=server/discover code=-32601 未知方法：server/discover [0.0ms]
23:02:59.394 pid:36725 [opencode      ] STOP     原因=eof 运行时长=0.0s 请求=6 工具调用=1 通知=1 错误=1
```

- 颜色：START 绿、INIT 青、NOTIFY 蓝、RPC 绿、TOOL 品红、RPC ERR 红、STOP 黄；客户端标签按名称着色，超过 14 字符自动截断。
- 控制：`NEZHA_LOG_COLOR=auto|always|never`（默认 `auto`，仅 TTY 上色）；`NO_COLOR=1` 强制关闭颜色。
- 明文审计：所有日志同时以无 ANSI 形式追加到 `~/.nezha-cyber-bounty-mcp/mcp.log`。
- 隐私：只记录方法名、工具名、响应大小、耗时和错误，不记录工具参数、密码或 Cookie 值。

---

## 工具清单（27）

| 分组 | 工具 |
| --- | --- |
| 授权 | `scope_status` `scope_set` `scope_check` |
| 平台 | `platform_list` `platform_info` |
| 认证 | `auth_status` `auth_login` `auth_import_session` `auth_clear` |
| 桥接 | `bridge_start` `bridge_status` `bridge_stop` |
| 守卫 | `guard_check` |
| 技能 | `skills_list` `skill_read` `skill_search` `pentest_plan` |
| 报告 | `report_draft` `report_validate` `report_preview` `report_export` `report_list` `dedupe_check` `cvss_calc` |
| 提交 | `submit_prepare` `submit_confirm` `submit_status` |

MCP Resources：`nezha://skills`、`nezha://skills/{id}`、`nezha://platforms`、`nezha://scope`、`nezha://reports`、`nezha://bridge`。

MCP Prompts：`pre_submit_check`、`plan_pentest`、`draft_report`。

---

## 技能目录

`lib/nezha_cyber_bounty_mcp/skills/*.md` — 每个文件包含 YAML front matter（`name/title/platforms/severity_hint/tags`）与中文正文：

`general`（总则）、`sqli`、`xss`、`ssrf`、`idor`、`rce`、`file-upload`、`auth-bypass`、`info-disclosure`、`csrf`、`business-logic`、`unauthorized-access`、`report-writing`。

新增技能只需放入新 `.md` 文件，`skills_list`/`skill_read`/`skill_search`/`pentest_plan` 会自动发现。`pentest_plan` 会打印技能目录与读取数量，确保计划基于本地技能生成。

---

## 数据与安全

| 数据 | 位置 | 保护 |
| --- | --- | --- |
| 凭证 / Cookie | `~/.nezha-cyber-bounty-mcp/vault.json` | AES-256-GCM；密钥 `vault.key`（0600）或 `NEZHA_VAULT_PASSPHRASE` PBKDF2 派生 |
| 授权范围 | `scope.json` | 0600；必须包含书面授权确认语句 |
| 报告 | `reports/*.json` | 0600；提交前七道门校验 |
| 桥接 Token | `bridge.token` | 0600；仅回环地址使用 |
| 导出 | `exports/*.{md,eml}` | 0600；不会自动发送邮件 |

- 工具不会返回明文密码或 Cookie 值；`auth_status` 只显示掩码与数量。
- 桥接只监听 `127.0.0.1`；配置非回环地址会直接报错。
- 测试完成建议 `auth_clear` 清除登录态、`bridge_stop` 停止桥接。

### 环境变量

| 变量 | 默认 | 说明 |
| --- | --- | --- |
| `NEZHA_HOME` | `~/.nezha-cyber-bounty-mcp` | 运行数据目录 |
| `NEZHA_SKILLS_DIR` | `lib/nezha_cyber_bounty_mcp/skills` | 技能目录覆盖 |
| `NEZHA_BRIDGE_HOST` | `127.0.0.1` | 仅允许回环地址 |
| `NEZHA_BRIDGE_PORT` | `8720` | 桥接端口；`0` 为随机端口 |
| `NEZHA_VAULT_PASSPHRASE` | 未设置 | 设置后使用 PBKDF2 派生密钥；更换口令将无法解密旧数据 |
| `NEZHA_LOG_COLOR` | `auto` | 日志颜色：`auto`/`always`/`never`；`NO_COLOR=1` 亦可关闭 |

---

## 测试

```bash
bundle exec rake test
# 或
ruby -Ilib -Itest -e 'Dir["test/test_*.rb"].sort.each { |f| require File.expand_path(f) }'
```

覆盖：保险库加解密/篡改检测、封禁规则、授权范围、技能加载、CVSS 评分、报告构建与校验、去重、全部工具注册与调用、桥接 HTTP 协议、MCP 协议（initialize/tools/resources/prompts/ping）。

---

## 常见问题

**为什么补天/CNVD 不能自动登录？**
登录含验证码与风控，且平台条款要求账号持有人本人操作。本工具只提供手动登录后的 Cookie 同步。

**自动提交安全吗？**
默认关闭。`submit_confirm` 需要用户原样传入「确认提交」，且扩展 `allowAutoSubmit` 开启才会点击按钮；否则只填表并高亮提交按钮，由人复核。

**会调用外部网络吗？**
除本地桥接（127.0.0.1）外，MCP 本身不发起任何外联请求；登录态由你的浏览器扩展推送。

**支持 Windows/Linux 吗？**
是。纯 Ruby + Chrome/Edge 扩展，跨平台。

**报告能直接提交到 CNVD 吗？**
CNVD 支持表单（扩展填表）与 `report_export(format=email)` 生成 `.eml` 草稿走官方邮件通道；工具不会自动发信。

---

## 免责声明

本项目仅用于**已获得明确书面授权**的安全测试与漏洞报告。使用者需遵守《网络安全法》《数据安全法》《个人信息保护法》及平台规则。**禁止 DDoS、拒绝服务攻击、压力测试、流量攻击与任何破坏性验证。** 因未授权或违规使用造成的后果由使用者自行承担。

## 许可证

[MIT](LICENSE.txt)
