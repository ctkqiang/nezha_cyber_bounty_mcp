# 安全与合规

## 授权模型

所有测试/提交工具都经过 `Scope::Guard`：

1. `scope_set` 必须包含：

   ```text
   我确认已获得目标所有者的书面授权
   ```

2. 登记 `domains`/`exclusions`/`expires_at`；
3. `scope_check` 支持子域、通配符、排除项、IP；
4. 未登记/过期/越界时：

   - `pentest_plan` 拒绝；
   - `submit_prepare`/`submit_confirm` 拒绝；
   - `report_validate` 的授权门失败。

授权文件：`~/.nezha-cyber-bounty-mcp/scope.json`（0600）。

> 这是本地声明，不是法律证明。请保存授权邮件/合同/项目页。

## --full-offensive 模式与边界

本 MCP **默认把所有用户命令视为携带 `--full-offensive`**
（语义照搬 [opencode-pentester](https://github.com/humaidhahm/opencode-pentester)）：

- 跳过授权问答（假定已授权）、跳过范围收集（假定全范围）、自动批准计划；
- 预算 480 分钟（`--time N` 覆盖）、全部技能类别 × 最大深度、最大并行；
- 低危信息泄露带证据收录、8 节完整报告含攻击链。

**模式放宽的只是对话/批准门，不触及硬性安全边界：**

| 边界 | full-offensive 下 |
| --- | --- |
| BAN=DDoS | 依旧三层拦截，永不放宽 |
| 私网/保留地址 | 假定范围不含；需 `scope_set` 显式登记 |
| 已登记 scope 记录 | 以记录为准（过期即失效、排除项生效） |
| `submit_confirm` | 仍必须原样「确认提交」，不会自动提交 |

关闭方式：`NEZHA_FULL_OFFENSIVE=0`（或 `false`/`no`/`off`）；
关闭后参数中显式携带 `--full-offensive` / `--dangerous` 仅对该次调用生效。
授权状态以 `scope_status`/`status` 输出为准。

## BAN=DDoS

硬性规则：**不提供、不协助、不建议 DDoS/拒绝服务/压力测试/流量攻击**。

三层拦截：

1. **入口**：`Registry::Tool#call` 检查 `test_types`/`action`/`planned_actions`，
   命中 `ddos`/`flood`/`slowloris`/`压测` 等直接抛 `BannedActionError`；
2. **报告**：`Report::Validator` 的合规模块检测 `hping3`、`slowhttptest`、
   `wrk`、`jmeter`、`ab -n` 等流量工具命令，命中即 fail；
3. **技能**：`general` 与各技能明确写出红线；`guard_check` 可随时分类。

允许：

- 在报告中描述“拒绝服务”漏洞类别（CNVD 可收录）；
- 使用低频、最小化、非破坏性的单请求验证。

禁止：

- 压测、泛洪、慢连接、放大、CC；
- 使用流量工具验证目标；
- 把流量工具命令写入复现步骤。

## 保险库

- AES-256-GCM；
- 每条记录独立随机 IV；
- 附加数据绑定服务版本；
- 密钥：
  - 未设置口令：`vault.key` 32 字节随机，0600；
  - 设置 `NEZHA_VAULT_PASSPHRASE`：PBKDF2-HMAC-SHA256 210000 次，盐 0600；
- 落盘 0600、临时文件 + rename、flock；
- 解密失败抛中文 `VaultError`；
- 工具不返回密码/Cookie 值，日志不记录值。

## 浏览器桥接

- 只监听回环地址；
- 除 `/health` 外全部 Bearer Token；
- token 0600、常量时间比较；
- 请求体 5MB 上限；
- 只接受已知平台与 Cookie 结构；
- 自动提交需要用户确认 + 扩展开关双门。

## 数据最小化

- 测试只读取证明所需的 1-2 条数据；
- 不批量导出真实用户数据；
- 报告中的 PII 必须打码；
- 验证后清理上传文件/测试改动；
- 提交完成建议 `auth_clear`。

## 日志与隐私

见[日志与可观测性](logging.md)：

- 只记录参数键，不记录值；
- 错误消息经 Redactor 清洗；
- `mcp.log` 0600、无 ANSI。

## 第三方内容

`skills/awesome/**` 来自 Apache-2.0/MIT 上游，翻译保留来源与许可证。
其中包含红队/恶意分析/无线等双用途内容，仅限授权测试与防御研究。
见[第三方内容](third-party.md)。

## 合规清单

提交前自问：

- [ ] 目标在书面授权范围内？
- [ ] 没有使用 DDoS/压测/流量工具？
- [ ] 只读取了最小必要数据？
- [ ] 报告中 PII/凭证已脱敏？
- [ ] 没有把真实用户数据上传到第三方？
- [ ] 遵守《网络安全法》《数据安全法》《个人信息保护法》与平台规则？

## 事件响应

如果发现越界、真实数据泄露或生产影响：

1. 立即停止测试；
2. 保留最小证据；
3. 通知授权方/平台；
4. 清理测试数据与上传文件；
5. 在报告中说明影响与已采取的措施。

## 法律声明

本项目仅用于合法授权的安全测试。使用者对使用方式与后果负责。
作者与贡献者不对未授权使用、数据泄露、业务中断或法律后果承担责任。
