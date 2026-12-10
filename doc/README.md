# 哪吒网络安全渗透MCP

> 面向中国漏洞赏金平台的授权测试、自动目标与报告提交工作台。

<p align="center">
  <img src="../assets/logo.svg" alt="哪吒网络安全渗透MCP" width="150">
</p>

<p align="center">
  <code>MCP</code> · <code>Ruby 3.2+</code> · <code>补天</code> · <code>CNVD</code> · <code>33 家 SRC</code> · <code>BAN=DDoS</code>
</p>

---

## 这是什么

`nezha-cyber-bounty-mcp` 是一个纯 Ruby 实现的 MCP（Model Context Protocol）
stdio 服务端，把中国漏洞赏金流程拆成可组合的工具：

- **授权范围守卫**：没有书面授权，不放行测试计划与提交；
- **BAN=DDoS 守卫**：入口拦截压测/流量攻击动作，报告校验器拦截流量工具命令；
- **245 个技能**：13 个内置中文技能 + 194 个 awesome-offensive-security-skills
  中文逐句翻译 + 38 个 offensive-claude 中文逐句翻译；
- **自动目标引擎**：一句目标自动拆成 10 个步骤，可判定步骤自动推进；
- **循环工程**：`goal_loop` 反复推进，直到完成或遇到必须人工确认的步骤；
- **报告七道门**：授权、标题、复现、影响、证据、CVSS、合规与本地去重；
- **加密保险库**：AES-256-GCM 保存账号与 Cookie，本地 0600；
- **浏览器桥接**：Chrome/Edge 扩展同步登录态、填表、可选自动提交、回传回执；
- **彩色 CLI + 最大日志**：默认 `trace`，中文、彩色、结构化，stdout 只走 JSON-RPC。

## 快速链接

| 目标 | 章节 |
| --- | --- |
| 5 分钟跑起来 | [安装](installation.md) → [快速开始](quickstart.md) |
| 接入 Claude / OpenCode | [MCP 协议与客户端](mcp.md) |
| 看全部工具 | [工具参考](tools.md) |
| 自动目标与循环 | [目标引擎](goals.md) |
| 写一份能过审的报告 | [报告与七道门](report.md) |
| 补天/CNVD/SRC 差异 | [平台矩阵](platforms.md) |
| 245 个技能怎么用 | [技能库](skills.md) |
| 安全框架映射 | [框架](frameworks.md) |
| FOFA / Censys 侦察 | [被动侦察](recon.md) |
| 浏览器扩展 | [桥接与扩展](bridge.md) |
| 日志/颜色/verbosity | [日志与可观测性](logging.md) |
| 安全边界 | [安全与合规](security.md) |
| 参与开发 | [架构与开发](development.md) |
| 报错排查 | [故障排查](troubleshooting.md) |

## 支持平台

补天、CNVD、腾讯 TSRC、小米 MiSRC、快手 KSRC、阿里 ASRC、字节 ByteSRC、
百度 BSRC、京东 JSRC、美团 MSRC、滴滴 DSRC、华为 SRC、360 SRC、网易 NSRC、
OPPO OSRC、vivo vSRC。

所有国内平台默认**手动登录**：验证码、2FA 与风控必须在浏览器完成，
扩展只负责把已登录的 Cookie 同步给本地保险库。

## 安全声明

> 本项目仅用于**已获得明确书面授权**的安全测试与漏洞报告。
> 禁止 DDoS、拒绝服务攻击、压力测试、流量攻击与任何破坏性验证。
> 使用前请阅读[安全与合规](security.md)。

## 版本

- 当前版本：`1.5.0`
- 工具：44 个
- 平台：33 家
- 技能：245 个（13 内置 + 232 上游翻译）
- 测试：103 个用例
- 许可证：MIT；第三方内容见 [第三方内容](third-party.md)
