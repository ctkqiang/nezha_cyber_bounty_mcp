# 工具参考

当前共 **44 个工具**，按职责分域命名。所有工具：

- 受 `BAN=DDoS` 入口守卫；
- 业务错误以 `isError=true` + 中文文本返回；
- 不返回明文密码/Cookie；
- 输入 schema 均为 `additionalProperties: false`。

## 授权（3）

| 工具 | 作用 | 关键参数 |
| --- | --- | --- |
| `scope_status` | 查看授权、排除项、有效期 | — |
| `scope_set` | 登记书面授权范围 | `statement`、`domains`、`exclusions`、`expires_at` |
| `scope_check` | 检查 URL/域名/IP 是否在范围内 | `target` |

`scope_set` 的 `statement` 必须原样包含：

```text
我确认已获得目标所有者的书面授权
```

示例：

```json
scope_set(statement="我确认已获得目标所有者的书面授权",
          domains=["example.com"], exclusions=["admin.example.com"])
```

## 平台（2）

| 工具 | 作用 |
| --- | --- |
| `platform_list` | 查看 33 家平台及登录/提交方式 |
| `platform_info` | 单个平台的完整元数据、表单字段与注意事项 |

## 认证（4）

| 工具 | 作用 | 说明 |
| --- | --- | --- |
| `auth_status` | 凭证/登录态/同步时间 | 用户名掩码，不返回密码 |
| `auth_login` | 保存账号密码 | AES-256-GCM；`store=false` 不落盘 |
| `auth_import_session` | 导入 Cookie 数组/Cookie 头 | 自动去重，不返回 Cookie 值 |
| `auth_clear` | 清除 session/credentials/all | 建议提交后清理 |

> 本工具**不自动登录**。补天、CNVD、企业 SRC 的验证码/2FA 必须手动完成。

## 桥接（3）

| 工具 | 作用 |
| --- | --- |
| `bridge_start` | 启动本地桥接，返回 Endpoint/Token/扩展配置步骤 |
| `bridge_status` | 运行状态、掩码 token、待处理命令、最近命令 |
| `bridge_stop` | 停止桥接（保险库/报告不受影响） |

## 守卫（1）

`guard_check(input=..., test_types=[...])`：

- 返回是否命中 DDoS/压测/流量工具；
- 命中时禁止执行，也不得写入复现步骤；
- 本身不会被入口守卫拦截，方便做分类。

## 技能（4）

| 工具 | 作用 | 关键参数 |
| --- | --- | --- |
| `skills_list` | 技能索引 | — |
| `skill_read` | 读取完整技能正文 | `id` |
| `skill_search` | 标题/描述/标签/正文搜索 | `query` |
| `pentest_plan` | 强制读取技能目录并生成测试计划 | `asset`、`target_url`、`platform`、`bug_classes`、`test_types` |

`pentest_plan` 要求授权有效；`test_types` 命中 DDoS/压测会直接拒绝。

## 目标（8）

| 工具 | 作用 |
| --- | --- |
| `goal_create` | 自动拆解目标（bounty/report/recon） |
| `goal_list` | 目标列表 |
| `goal_status` | 单目标完整状态/进度/下一步 |
| `goal_next` | 只读查看下一步动作 |
| `goal_advance` | 自动推进可判定步骤 |
| `goal_loop` | 循环推进直到完成/人工门 |
| `goal_complete` | 标记步骤完成 + 证据 |
| `goal_block` | 阻塞步骤并记录原因 |

示例：

```json
goal_create(
  objective="对 example.com 完成授权测试并提交补天",
  platform="butian",
  asset="example.com",
  target_url="https://example.com",
  mode="bounty"
)
```

详见[目标引擎与循环工程](goals.md)。

## 侦察（5）

| 工具 | 作用 | 关键参数 |
| --- | --- | --- |
| `fofa_search` | FOFA 被动资产搜索（只读） | `query`、`size`、`fields` |
| `censys_search` | Censys 被动资产搜索（只读） | `query`、`size`、`kind` |
| `recon_auth_set` | 加密保存 FOFA/Censys 凭据 | `provider`、`email/key` 或 `token/org_id` |
| `recon_auth_status` | 查看掩码与来源 | — |
| `recon_auth_clear` | 清除凭据 | `provider` |

查询前必须已登记授权；不会向目标发送流量。详见[被动侦察](recon.md)。

## 自动化（1）

| 工具 | 作用 |
| --- | --- |
| `bounty_auto` | 一键创建/恢复目标并循环推进，中文返回进度与下一步 |

`bounty_auto` 不会自动提交；`submit_confirm` 仍需用户确认。

## 框架（3）

| 工具 | 作用 |
| --- | --- |
| `framework_map` | 漏洞类型 → MITRE/STRIDE/PASTA/OWASP/NIST |
| `threat_model` | 中文威胁建模文档 |
| `report_enrich` | 为已有报告补充框架映射 |

详见[安全框架映射](frameworks.md)。

## 报告（7）

| 工具 | 作用 | 关键参数 |
| --- | --- | --- |
| `report_draft` | 创建报告草稿 | 平台/资产/标题/类型/概述/步骤/影响 + 可选 CVSS、证据、`goal_id` |
| `report_validate` | 七道门校验 | `report_id` |
| `report_preview` | Markdown 预览 | `report_id` |
| `report_export` | 导出 .md / .eml | `report_id`、`format` |
| `report_list` | 列表/过滤 | `platform`、`status` |
| `dedupe_check` | 本地去重 | `report_id` 或平台/资产/类型/路径/参数 |
| `cvss_calc` | CVSS 3.1 计算 | `vector` |

详见[报告与七道门](report.md)。

## 提交（3）

| 工具 | 作用 | 说明 |
| --- | --- | --- |
| `submit_prepare` | 生成提交包并推送填表命令 | 默认 `auto_submit=false` |
| `submit_confirm` | 用户确认后推送自动提交 | 必须传 `confirm="确认提交"` |
| `submit_status` | 查看提交状态/回执/命令结果 | — |

`submit_confirm` 的三个前置条件：

1. 报告通过七道门；
2. 目标在授权范围内；
3. 桥接正在运行。

扩展 `allowAutoSubmit` 默认关闭：关闭时只填充并高亮提交按钮，由用户人工点击。

## 工具与 CLI 对应

| CLI | MCP 工具 |
| --- | --- |
| `doctor` | —（本地诊断） |
| `status` | `scope_status`/`auth_status`/`bridge_status`/`report_list` |
| `platforms` | `platform_list` |
| `skills` | `skills_list`/`skill_search` |
| `goals` | `goal_list` |
| `goal-create` | `goal_create` |
| `goal-next` | `goal_next` |
| `goal-advance` | `goal_advance` |
| `goal-loop` | `goal_loop` |
