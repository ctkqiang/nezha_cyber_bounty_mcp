# FAQ

## 通用

### 这是 Python 项目吗？

不是。纯 Ruby 实现，运行时零 gem 依赖，MCP 的 JSON-RPC、加密、HTTP 桥接、
CLI、报告与目标引擎全部用 Ruby 标准库。

### 支持哪些平台？

补天、CNVD、腾讯、小米、快手、阿里、字节、百度、京东、美团、滴滴、华为、
360、网易、OPPO、vivo、携程、B 站、小红书、拼多多、荣耀、大疆、理想、微众、
富途、东方财富、贝壳、58、新浪、金山、用友，共 33 家。新增平台见[平台矩阵](platforms.md#新增平台)。

### 为什么补天/CNVD 不能自动登录？

登录包含图形验证码、风控与 2FA；平台条款也要求账号持有人操作。本工具只做
“手动登录后的 Cookie 同步”。

### 会自动提交吗？

默认不会。`submit_prepare` 只填表；`submit_confirm` 需要：

1. 用户原样传入「确认提交」；
2. 报告七道门通过；
3. 授权有效；
4. 桥接运行；
5. 扩展 `allowAutoSubmit=true`。

### 会发起 DDoS/压测吗？

不会。BAN=DDoS 是硬性红线：入口拦截动作型参数，报告校验器拦截流量工具命令，
技能与文档反复声明。项目没有任何攻击流量能力。

### 数据会上传吗？

不会。除本地桥接（127.0.0.1）外，MCP 不发起外联请求。凭证、Cookie、报告、
目标都在 `~/.nezha-cyber-bounty-mcp/`。

### 密码安全吗？

AES-256-GCM + 0600；可用 `NEZHA_VAULT_PASSPHRASE` 走 PBKDF2。工具不返回明文，
日志不记录值。仍建议优先用 Cookie 登录态，并在测试后 `auth_clear`。

## MCP

### 客户端如何接入？

见[安装](installation.md#mcp-客户端配置)与 [MCP 协议](mcp.md)。

### 为什么默认日志这么详细？

用户要求“调用时最大 verbosity”。默认 `trace`，记录方法、工具、参数键、大小、
耗时、生命周期；需要安静时：

```bash
NEZHA_LOG_LEVEL=warning
```

### 日志会泄露参数吗？

不会记录参数值。只记录键名，错误消息也会清洗 Cookie/Authorization/Bearer。

### 支持 2025-11-25 协议吗？

支持，并兼容 2025-06-18/2025-03-26/2024-11-05/2024-10-07。

### 可以接入其它浏览器 MCP 吗？

可以。`submit_prepare` 返回 `browser_payload`，任何能打开页面、填表的浏览器
MCP 都能消费。

## 目标引擎

### “循环工程”会自动做完所有事吗？

自动推进只覆盖可判定步骤（授权、登录态、技能计划、报告关联、校验、回执）。
侦察、验证、提交确认等人/Agent 步骤会返回 `waiting` 与 `action`。
MCP 服务端不能自己调用 LLM 或浏览器，因此循环由调用方驱动。

### 目标存储在哪？

`~/.nezha-cyber-bounty-mcp/goals.json`（0600，原子写，flock）。

### 可以中断/恢复吗？

目标持久化；删除进程不会丢失。当前版本支持 `goal_block` 暂停，不提供
unblock 工具；可重新创建目标。

### 会跳过提交确认吗？

不会。`s9` 永远需要人工，`submit_confirm` 还要求确认短语与扩展开关。

## 技能

### 为什么有 245 个技能？

13 个内置中文技能 + 194 个 `awesome-offensive-security-skills` 中文逐句翻译
+ 38 个 `offensive-claude` 中文逐句翻译。翻译保留来源、许可证与作者。

### 翻译是机翻吗？

不是简单机翻。逐句人工/模型翻译，保留 Markdown 结构、代码、Payload、URL、
CVE 与工具名；awesome 194/194、offensive-claude 38/38 通过结构 QA。仍建议
对关键技术点核对英文原文。

### 如何新增技能？

放入 `lib/nezha_cyber_bounty_mcp/skills/` 或子目录，写 front matter 即可，
无需改代码。见[技能库](skills.md#新增内置技能)。

### 为什么 `pentest_plan` 不包含所有匹配技能？

避免 245 个技能导致输出爆炸；默认 general + 最多 6 个匹配。
用更具体的 `bug_classes` 缩小范围。

## 报告

### 支持 CVSS 4.0 吗？

当前实现 CVSS 3.1 基础评分。上游报告写作技能提到 CVSS 4.0 作为参考，
但内置计算器/校验器使用 3.1。

### 报告能直接发到 CNVD 邮箱吗？

`report_export(format="email")` 生成 `.eml` 草稿，不会自动发送。需要人工核对
收件人、正文与附件后发送。

### 重复漏洞怎么办？

`dedupe_check` 查本地指纹；平台侧仍需人工搜索历史漏洞。重复时校验器会 fail。

## 平台

### 支持 GitHub HackerOne/Bugcrowd 吗？

本项目定位中国平台；工具与技能可复用，但平台适配器目前只有中国平台。

### Windows 能用吗？

可以（Ruby 3.2+，WSL 或原生）。CLI 颜色与路径处理使用标准库；浏览器扩展
在 Chrome/Edge 上通用。

## 开发

### 如何运行测试？

```bash
bundle exec rake test
make check
```

### 如何构建 gem？

```bash
make build
```

### 文档在哪？

`doc/`（GitBook 结构），入口 `doc/README.md`，目录 `doc/SUMMARY.md`。

## 许可

MIT。第三方技能内容 Apache-2.0/MIT，见
[第三方内容](third-party.md) 与 `THIRD_PARTY_NOTICES.md`。
