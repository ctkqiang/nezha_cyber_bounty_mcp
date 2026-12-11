# CLI 参考

入口：`exe/nezha-cyber-bounty-mcp`（gem 安装后为 `nezha-cyber-bounty-mcp`）。

```bash
nezha-cyber-bounty-mcp [命令] [选项]
```

不带命令时默认启动 MCP stdio 服务端，因此可以直接作为 MCP 客户端命令。
交互式命令在终端输出彩色 UI；MCP 模式 stdout 只输出 JSON-RPC。

## 命令总览

| 命令 | 作用 |
| --- | --- |
| `mcp` / `serve` / 无参数 | 启动 MCP stdio 服务端 |
| `help [命令]` | 帮助总览或单命令说明 |
| `version` | 版本、Ruby、运行目录、技能/平台/工具统计 |
| `doctor` | 环境诊断（关键项失败退出码 1） |
| `status` | 授权、保险库、桥接、报告、活跃目标概览 |
| `platforms` | 33 家平台矩阵 |
| `skills [关键词]` | 浏览/搜索技能库 |
| `frameworks [类别]` | 安全框架目录/漏洞映射 |
| `goals [active\|done\|blocked]` | 目标列表 |
| `goal-create "目标"` | 自动设定目标并拆解步骤 |
| `goal-next [id]` | 只读查看下一步 |
| `goal-advance [id]` | 自动推进可判定步骤 |
| `goal-loop [id] [轮次]` | 循环推进直到完成/人工门 |

## 全局选项

| 选项 | 说明 |
| --- | --- |
| `--no-color` | 关闭 ANSI 颜色（等同 `NO_COLOR=1`） |
| `--color` | 强制颜色（即使输出到管道） |
| `--verbose` | MCP 日志级别设为 `trace`（默认已是 trace） |
| `--quiet` | MCP 日志级别设为 `warning` |
| `-h, --help` | 帮助 |
| `-v, --version` | 版本 |

颜色决策：`NO_COLOR` > `--no-color` > `NEZHA_COLOR` > TTY 检测。
非 TTY 默认纯文本，适合 CI 与管道。

## doctor

```bash
nezha-cyber-bounty-mcp doctor
```

检查项：

- Ruby >= 3.2（关键）
- 运行目录可写（关键）
- 保险库可读（关键，密钥/口令模式）
- 授权范围（未登记为警告，不影响启动）
- 技能库数量与路径
- 平台适配器数量
- 工具注册表数量
- 浏览器扩展 `extension/manifest.json`
- Node（可选，用于扩展语法检查）
- 桥接端口（运行中/可用/被占用）

退出码：关键项全部通过为 0，否则为 1。

## status

```bash
nezha-cyber-bounty-mcp status
```

输出示例（节选）：

```text
▌ 运行状态
  授权            有效
  授权域          example.com
  保险库          2 条记录（凭证 1 / 登录态 1）
  桥接            http://127.0.0.1:8720
  待处理命令      0
  报告            3 份 drafted:1 validated:1 submitted:1
  活跃目标        1 个；下一步 读取技能库并生成测试计划
```

## platforms

```bash
nezha-cyber-bounty-mcp platforms
```

表头：标识、平台、类型、登录、提交。类型包括公益/企业 SRC、国家平台、
企业 SRC；登录默认「手动」。

## skills

```bash
nezha-cyber-bounty-mcp skills                # 前 40 个
nezha-cyber-bounty-mcp skills --all          # 全部 246 个
nezha-cyber-bounty-mcp skills xss            # 搜索
nezha-cyber-bounty-mcp skills --limit 20
```

技能 id 支持嵌套路径，例如：

```
awesome/bug-hunting/web-vulnerabilities/xss-reflected-stored-dom
```

## goals

```bash
nezha-cyber-bounty-mcp goals
nezha-cyber-bounty-mcp goals active
nezha-cyber-bounty-mcp goal-create "对 example.com 完成授权测试并提交补天" \
  --platform butian --asset example.com --target https://example.com --mode bounty
nezha-cyber-bounty-mcp goal-next G-20261210-AB12CD
nezha-cyber-bounty-mcp goal-advance G-20261210-AB12CD
nezha-cyber-bounty-mcp goal-loop G-20261210-AB12CD 10
```

省略 `id` 时自动选择第一个 active 目标。`goal-create` 支持
`--mode bounty|report|recon`。

## 输出与退出码

| 退出码 | 含义 |
| --- | --- |
| 0 | 成功 |
| 1 | 命令失败 / doctor 关键项失败 / 未知命令 |
| 130 | 用户 Ctrl-C 中断 |

CLI 的中文对齐使用显示宽度（CJK/Emoji 记 2 列），表格不会因中文错位。

## MCP 模式与 stdout

```bash
# 直接接入客户端
ruby exe/nezha-cyber-bounty-mcp mcp
```

- stdout：只有 JSON-RPC 响应；
- stderr：彩色日志、提示与错误；
- 交互式 TTY 下会在 stderr 打一行启动提示，不会污染协议。

## 环境变量

见[安装](installation.md#环境变量)。常用：

```bash
NEZHA_HOME=/tmp/nezha-test \
NEZHA_LOG_LEVEL=warning \
NEZHA_LOG_COLOR=never \
ruby exe/nezha-cyber-bounty-mcp status
```
