# 目标引擎与循环工程

目标引擎解决两个问题：

1. **自动设定目标**：一句高层目标 → 可执行步骤；
2. **循环工程**：自动推进可判定步骤，直到完成或遇到必须人工确认的步骤。

## 数据模型

持久化文件：`~/.nezha-cyber-bounty-mcp/goals.json`（0600，flock + 原子写）。

```json
{
  "version": 1,
  "goals": [
    {
      "id": "G-20261210-AB12CD",
      "objective": "对 example.com 完成授权测试并提交补天",
      "mode": "bounty",
      "platform": "butian",
      "asset": "example.com",
      "target_url": "https://example.com",
      "report_id": null,
      "status": "active",
      "steps": [
        {
          "id": "s1",
          "key": "scope",
          "title": "登记书面授权范围",
          "tool": "scope_set",
          "auto": "scope",
          "status": "pending",
          "evidence": null,
          "started_at": null,
          "completed_at": null
        }
      ],
      "created_at": "2026-12-10T10:00:00Z",
      "updated_at": "2026-12-10T10:00:00Z"
    }
  ]
}
```

步骤状态：`pending` / `in_progress` / `done` / `blocked`。
目标状态：`active` / `done` / `blocked`。

## 三种模式

| 模式 | 步骤数 | 适用 |
| --- | --- | --- |
| `bounty` | 10 | 从授权到提交回执的完整赏金流程 |
| `report` | 6 | 已有发现，只需报告与提交 |
| `recon` | 3 | 只做授权、计划与侦察 |

### bounty 步骤

| id | 标题 | 建议工具 | 自动判定 |
| --- | --- | --- | --- |
| s1 | 登记书面授权范围 | `scope_set` | 授权有效 |
| s2 | 手动登录并同步登录态 | `bridge_start` | 存在 session |
| s3 | 读取技能库并生成测试计划 | `pentest_plan` | 自动读取技能目录 |
| s4 | 资产侦察与攻击面梳理 | `skill_read` | 人工/Agent |
| s5 | 最小化漏洞验证与证据固定 | `guard_check` | 人工/Agent |
| s6 | 起草中文漏洞报告 | `report_draft` | 已存在关联报告 |
| s7 | 执行七道门校验 | `report_validate` | validator 通过 |
| s8 | 生成平台提交包 | `submit_prepare` | 报告状态 prepared+ |
| s9 | 用户确认并提交 | `submit_confirm` | 必须人工确认 |
| s10 | 回执归档与目标收尾 | `submit_status` | 报告 submitted |

## 自动推进规则

`goal_advance` 最多连续自动推进 12 步：

| 自动类型 | 判定 |
| --- | --- |
| `scope` | `scope.authorized?` 为 true |
| `session` | 保险库存在 `session:<platform>` |
| `plan` | 读取技能库，记录读取数量与关联技能 |
| `draft` | 已关联报告，或按平台+资产找到最新报告 |
| `validate` | `Report::Validator#validate` 全部通过 |
| `prepare` | 报告状态为 prepared/awaiting_manual/submitted |
| `receipt` | 报告状态为 submitted |

> full-offensive 模式下（默认开启），`scope` 步骤在未登记 scope 文件时
> 按“假定全范围授权”自动完成（证据注明 full-offensive），其余步骤不变。

遇到人工步骤时返回：

```json
{
  "status": "waiting",
  "next_step": { "id": "s4", "title": "资产侦察与攻击面梳理" },
  "action": {
    "tool": "skill_read",
    "reason": "该步骤需要人工或 Agent 执行",
    "arguments": {},
    "requires_human": true
  },
  "progress": { "done": 3, "total": 10, "percent": 30 }
}
```

## 循环协议

`goal_loop(goal_id, max_iterations=10)` 反复调用 `advance`，返回：

```json
{
  "iterations": 2,
  "events": [
    { "iteration": 1, "status": "waiting", "next_step": {"id":"s4"} }
  ],
  "final": { "status": "waiting", "action": { "tool": "skill_read" } },
  "should_continue": true
}
```

调用方（Claude/OpenCode/自建 Agent）的执行协议：

```text
1. goal_status / goal_loop
2. 若 waiting：执行 action.tool
3. 把结果通过 goal_complete(evidence=...) 记录
4. 再次 goal_loop
5. 重复直到 goal_status.done == true
```

MCP 服务端不能自己调用 LLM 或浏览器，因此“循环”由调用方驱动；
可判定步骤由服务端自动完成，人工步骤必须停下来。

## CLI 示例

```bash
# 创建
nezha-cyber-bounty-mcp goal-create "对 example.com 完成授权测试并提交补天" \
  --platform butian --asset example.com --target https://example.com

# 查看
nezha-cyber-bounty-mcp goals active
nezha-cyber-bounty-mcp goal-next G-20261210-AB12CD

# 自动推进
nezha-cyber-bounty-mcp goal-advance G-20261210-AB12CD

# 循环
nezha-cyber-bounty-mcp goal-loop G-20261210-AB12CD 10
```

## MCP 示例

```json
{ "name": "goal_create", "arguments": {
  "objective": "对 example.com 完成授权测试并提交补天",
  "platform": "butian", "asset": "example.com",
  "target_url": "https://example.com", "mode": "bounty"
}}
```

```json
{ "name": "goal_loop", "arguments": {
  "goal_id": "G-20261210-AB12CD", "max_iterations": 10
}}
```

## 提交步骤的安全限制

- `s9`（提交）永远需要人工：`goal_advance` 不会自动调用 `submit_confirm`；
- `submit_confirm` 本身还要求原样传入「确认提交」；
- 扩展 `allowAutoSubmit` 默认关闭；
- 任何步骤都不得跳过七道门；
- `BAN=DDoS` 对目标引擎同样生效（`test_types` 被入口守卫拦截）；
- full-offensive 模式放宽的只是授权/范围/计划批准门，不触及上述限制。

## 阻塞与恢复

```text
goal_block(goal_id="G-...", step_id="s2", reason="平台登录需要人工处理")
```

目标变为 `blocked`，`goal_advance` 返回 `status=blocked` 不再继续。
处理后需要重新创建目标（当前版本不提供 unblock 工具），或直接编辑
`goals.json`（不推荐）。

## 设计边界

- 目标模板是确定性的，不依赖 LLM；
- 自动判定只读本地状态与报告校验，不发起攻击流量；
- 不会自动提交、自动点击或绕过验证码；
- 所有证据保留在目标步骤中，便于审计。

## 资源

- `nezha://goals`：目标列表；
- `nezha://goals/{id}`：完整状态；
- Prompt `engineering_loop`：把循环协议注入客户端。
