# 快速开始

目标：10 分钟内完成「授权登记 → 登录态同步 → 自动目标 → 测试计划 →
报告草稿 → 七道门 → 提交准备」。

> 以下示例使用 `example.com` 作为占位资产。请替换为你**真实获得书面授权**的目标。

## 0. 启动 CLI 与环境检查

```bash
cd nezha_cyber_bounty_mcp
bundle exec ruby exe/nezha-cyber-bounty-mcp doctor
```

应看到 Ruby、运行目录、保险库、技能、平台、工具、扩展、桥接端口等检查项。
`授权范围` 初始为「未登记」，下一步解决。

## 1. 登记书面授权

通过 MCP 工具：

```json
{
  "name": "scope_set",
  "arguments": {
    "statement": "我确认已获得目标所有者的书面授权",
    "domains": ["example.com"],
    "exclusions": ["admin.example.com"],
    "expires_at": "2026-12-31T23:59:59Z"
  }
}
```

或直接编辑 `~/.nezha-cyber-bounty-mcp/scope.json`（不推荐）。

验证：

```text
scope_status()
scope_check(target="https://api.example.com")
```

## 2. 手动登录 + 同步登录态

补天、CNVD 与企业 SRC 都有验证码/2FA，必须手动登录。

1. MCP 调用 `bridge_start`，记录 Endpoint 与 Token；
2. Chrome/Edge 打开 `chrome://extensions`，加载 `extension/`；
3. 扩展弹窗填 Endpoint/Token，选择平台；
4. 浏览器打开平台并手动登录；
5. 点「同步登录态」；
6. MCP 调用 `auth_status(platform="butian")` 确认 `has_session=true`。

## 3. 自动设定目标

```text
goal_create(
  objective="对 example.com 完成授权测试并提交补天",
  platform="butian",
  asset="example.com",
  target_url="https://example.com",
  mode="bounty"
)
```

返回 `G-20261210-XXXXXX` 与 10 个步骤。所有步骤持久化在 `goals.json`。

## 4. 自动推进 / 循环工程

```text
goal_advance(goal_id="G-...")
```

- 授权有效时，`s1` 自动完成；
- 登录态已同步时，`s2` 自动完成；
- `s3` 自动读取技能库并完成计划；
- 遇到侦察/验证/提交等人工步骤时返回 `waiting` 与 `action`。

循环：

```text
goal_loop(goal_id="G-...", max_iterations=10)
```

执行返回的 `action.tool` 后，用 `goal_complete` 标记，或再次 `goal_loop`。
直到 `goal_status.done=true` 或遇到必须人工确认的提交步骤。

## 5. 测试计划与技能

```text
pentest_plan(asset="example.com", target_url="https://example.com",
             platform="butian", bug_classes=["idor","sqli"])
```

它会打印技能目录与读取数量，并注入总则 + 匹配技能正文。

搜索技能：

```text
skill_search(query="IDOR")
skill_read(id="awesome/bug-hunting/web-vulnerabilities/idor-vulnerability-hunting")
```

## 6. 起草报告

```text
report_draft(
  platform="butian",
  asset="example.com 订单服务",
  target_url="https://api.example.com/orders/1001",
  title="example.com 订单接口存在 IDOR 可读取他人订单",
  vuln_class="IDOR",
  cvss_vector="CVSS:3.1/AV:N/AC:L/PR:L/UI:N/S:U/C:H/I:N/A:N",
  summary="订单详情仅校验登录态，未校验归属。",
  steps="1. 登录测试账号 A ...\n2. 替换订单号 ...\n3. 返回他人手机号与地址。",
  impact="可读取任意用户订单与手机号、地址，涉及全量订单。",
  evidence="Burp 请求/响应截图，PII 已打码。",
  goal_id="G-..."
)
```

## 7. 七道门校验

```text
report_validate(report_id="RPT-...")
```

任一门 fail 不允许提交。常见修复：

| 失败门 | 修复 |
| --- | --- |
| 授权范围 | `scope_set` 或修正 target_url |
| 标题质量 | 去掉「疑似/可能」，写资产+类型+影响 |
| 复现步骤 | 编号步骤 + 请求/响应 |
| 影响证明 | 写具体后果，不写「暂无」 |
| 证据 | 附请求记录/截图，去掉 TODO |
| 评分 | `cvss_calc` 重新计算 |
| 合规 | 删除流量工具命令（BAN=DDoS） |
| 去重 | 检查是否与历史报告重复 |

## 8. 提交准备

```text
submit_prepare(report_id="RPT-...")
```

- 桥接运行时推送 `fill_form` 命令，扩展打开提交页填表；
- 未运行时返回 `browser_payload`，可交给任意浏览器 MCP；
- 默认只填表，不自动点提交。

人工复核后：

```text
submit_confirm(report_id="RPT-...", confirm="确认提交")
```

只有扩展设置 `allowAutoSubmit=true` 才会自动点击；否则只高亮提交按钮。

## 9. 回执

```text
submit_status(report_id="RPT-...")
```

扩展回传后报告状态变为 `submitted`。也可在扩展弹窗手工回传。

## 10. 收尾

```text
auth_clear(platform="butian", target="all")
bridge_stop()
```

清除登录态、停止桥接，保留报告与目标记录。

## 命令行等价操作

```bash
# 彩色帮助
ruby exe/nezha-cyber-bounty-mcp help

# 环境诊断
ruby exe/nezha-cyber-bounty-mcp doctor

# 目标
ruby exe/nezha-cyber-bounty-mcp goal-create "对 example.com 做授权测试" \
  --platform butian --asset example.com --target https://example.com
ruby exe/nezha-cyber-bounty-mcp goals active
ruby exe/nezha-cyber-bounty-mcp goal-advance G-...
ruby exe/nezha-cyber-bounty-mcp goal-loop G-...
```

更多命令见 [CLI 参考](cli.md)。
