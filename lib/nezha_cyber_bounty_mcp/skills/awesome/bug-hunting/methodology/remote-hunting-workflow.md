---
name: remote-hunting-workflow
title: 远程狩猎工作流
description: 为 Claude Code CLI 搭建 3 种远程控制模式 — 本地 iTerm 结对狩猎、用于手机控制的 Discord 机器人，以及 tmux 多窗格多目标工作流。包含 dangerouslySkipPermissions 安全加固。基于 Critical Thinking Bug Bounty Podcast 第 166 集。
platforms: [all]
severity_hint: 按实际影响评估（原难度：intermediate）
tags: [remote-hunting, discord-bot, tmux, vps, mobile-hacking, permissions, workflow, multi-target]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/methodology/remote-hunting-workflow/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# 远程狩猎工作流

## 使用场景
- 当你需要从手机或远程位置控制 Claude 狩猎会话时。
- 当同时测试多个目标、需要有条理的工作区管理时。
- 当把 VPS 搭建为 7×24 小时运行的持久狩猎环境时。
- 当需要安全配置 `dangerouslySkipPermissions` 而不暴露敏感数据时。

## 前置条件
- 在本地机器或 VPS 上已安装 Claude Code CLI
- 使用 Discord 时：Discord 账户 + 机器人令牌 + 含私有频道的服务器
- 使用 tmux 时：可 SSH 访问 VPS + 已安装 tmux
- 理解 Claude 的权限模型

## 核心概念：3 种狩猎模式

> **视频介绍了 3 种使用 Claude Code CLI 进行狩猎的方式，每种在控制性、
> 移动性与并行度上都有不同的取舍。**
> — 第 166 集

| 模式 | 用法 | 最适合 |
|------|-------|----------|
| **本地桌面（50%）** | iTerm / Windows Terminal | 交互式结对狩猎会话 |
| **Discord 机器人** | 从手机发送命令 → VPS 执行 | 随时随地远程控制 |
| **tmux 多窗格** | 4 个窗格 × 4 个目标 | 并行多目标狩猎 |

## 工作流程

### 模式 1：本地桌面（主要 — 占 50% 使用率）

最简单的配置。在终端中运行 Claude Code CLI，与浏览器和 Burp/Kaido 并排使用。

```
终端布局：
┌─────────────────────┬─────────────────────┐
│                     │                     │
│   Claude Code CLI   │   Burp Suite /      │
│   （主会话）        │   Kaido 代理        │
│                     │                     │
├─────────────────────┴─────────────────────┤
│                                           │
│   浏览器（目标应用）                      │
│                                           │
└───────────────────────────────────────────┘
```

**工作流程：**
1. 在浏览器中浏览目标 → 流量经过代理
2. 发现有趣的行为 → 在 CLI 中向 Claude 描述
3. Claude 编写脚本、测试端点、记录发现
4. 你审阅 Claude 的工作，提供创造性方向

### 模式 2：用于远程狩猎的 Discord 机器人

在 VPS 上搭建一个封装 Claude Code CLI 的 Discord 机器人。从手机发送狩猎命令。

```typescript
// discord-claude-bot/index.ts
#!/usr/bin/env npx tsx

import { Client, GatewayIntentBits, Message } from "discord.js";
import { execSync, spawn } from "child_process";

const DISCORD_TOKEN = process.env.DISCORD_BOT_TOKEN!;
const ALLOWED_USER_IDS = (process.env.ALLOWED_USERS || "").split(",");
const ALLOWED_CHANNEL_IDS = (process.env.ALLOWED_CHANNELS || "").split(",");
const MAX_OUTPUT_LENGTH = 1900; // Discord message limit

const client = new Client({
  intents: [
    GatewayIntentBits.Guilds,
    GatewayIntentBits.GuildMessages,
    GatewayIntentBits.MessageContent,
  ],
});

client.on("messageCreate", async (message: Message) => {
  // 安全：仅响应授权频道中的授权用户
  if (message.author.bot) return;
  if (!ALLOWED_USER_IDS.includes(message.author.id)) return;
  if (!ALLOWED_CHANNEL_IDS.includes(message.channel.id)) return;

  const content = message.content.trim();
  if (!content.startsWith("!hunt")) return;

  const command = content.replace("!hunt ", "").trim();
  
  // 安全：拦截危险命令
  const BLOCKED = ["rm -rf", "mkfs", "dd if=", "> /dev/", "passwd", "sudo"];
  if (BLOCKED.some((b) => command.toLowerCase().includes(b))) {
    await message.reply("⛔ Blocked: destructive command detected.");
    return;
  }

  await message.reply(`🔄 Executing: \`${command.substring(0, 100)}\``);

  try {
    // 以该命令运行 Claude CLI
    const output = execSync(
      `claude --print "${command.replace(/"/g, '\\"')}"`,
      { timeout: 120_000, maxBuffer: 5 * 1024 * 1024, cwd: process.env.HUNT_DIR || "/home/hunter/targets" }
    ).toString();

    // 为 Discord 截断输出
    const truncated = output.length > MAX_OUTPUT_LENGTH
      ? output.substring(0, MAX_OUTPUT_LENGTH) + "\n... (truncated)"
      : output;

    await message.reply(`\`\`\`\n${truncated}\n\`\`\``);
  } catch (error: any) {
    await message.reply(`❌ Error: ${error.message?.substring(0, 500) || "Unknown error"}`);
  }
});

client.login(DISCORD_TOKEN);
console.log("🤖 Discord Claude Bot running...");
```

**搭建步骤：**
1. 在 [discord.dev](https://discord.com/developers/applications) 创建 Discord 机器人
2. 创建一个含 `#hunting` 频道的私有服务器
3. 在 VPS 上设置环境变量：
   ```bash
   export DISCORD_BOT_TOKEN="your-bot-token"
   export ALLOWED_USERS="your-discord-user-id"
   export ALLOWED_CHANNELS="hunting-channel-id"
   export HUNT_DIR="/home/hunter/targets/current-target"
   ```
4. 使用以下命令运行：`npx tsx discord-claude-bot/index.ts`

**从手机使用：**
```
!hunt check findings/ for any new files in the last hour
!hunt test /api/v2/users/999 for IDOR — compare response with user 1
!hunt what's the status of overnight scan?
!hunt summarize all leads discovered today
```

### 模式 3：tmux 多目标狩猎

```bash
#!/bin/bash
# scripts/tmux-hunting-setup.sh
# 创建一个 4 窗格的 tmux 会话，每个窗格针对不同的项目

SESSION="hunting"
tmux new-session -d -s $SESSION

# 窗格 1：目标 A
tmux send-keys -t $SESSION "cd ~/targets/target-a && claude" Enter

# 窗格 2：目标 B
tmux split-window -h -t $SESSION
tmux send-keys -t $SESSION "cd ~/targets/target-b && claude" Enter

# 窗格 3：目标 C
tmux split-window -v -t $SESSION
tmux send-keys -t $SESSION "cd ~/targets/target-c && claude" Enter

# 窗格 4：目标 D
tmux select-pane -t 0
tmux split-window -v -t $SESSION
tmux send-keys -t $SESSION "cd ~/targets/target-d && claude" Enter

# 均匀布局
tmux select-layout -t $SESSION tiled

# 接入
tmux attach -t $SESSION
```

**结果：**
```
┌──────────────────┬──────────────────┐
│  目标 A          │  目标 B          │
│  （Claude CLI）  │  （Claude CLI）  │
│  .claudemd ✅    │  .claudemd ✅    │
├──────────────────┼──────────────────┤
│  目标 C          │  目标 D          │
│  （Claude CLI）  │  （Claude CLI）  │
│  .claudemd ✅    │  .claudemd ✅    │
└──────────────────┴──────────────────┘
```

每个窗格都有自己的 `.claudemd` 用于界定范围。各 Claude 实例相互独立。

### 安全：dangerouslySkipPermissions

> **“我们使用 `dangerouslySkipPermissions`，这样 Claude 不会每次都请求权限。
> 但我们绝不让 Claude 访问 1Password 或个人邮箱。”**
> — 第 166 集

```bash
# 启用（谨慎使用）：
claude --dangerously-skip-permissions

# 或在配置中设置：
# ~/.claude/settings.json
{
  "permissions": {
    "dangerouslySkipPermissions": true
  }
}
```

**使用该标志时的安全加固：**

| 规则 | 原因 |
|------|-----|
| ❌ 不访问 1Password / 凭据管理器 | Claude 可能读取所有密码 |
| ❌ 不访问个人邮箱 | Claude 可能发送/读取邮件 |
| ❌ 不访问生产系统的 SSH 密钥 | 防止横向移动 |
| ❌ 不访问带管理员凭据的云厂商 CLI | 防止基础设施被破坏 |
| ✅ 在专用 VPS 用户账户中沙箱运行 | 限制影响范围 |
| ✅ 仅允许访问范围内目标的网络 | 防火墙仅放行到范围的出站流量 |
| ✅ 对源代码目录只读 | 防止修改 |
| ✅ 仅对 findings/notes/leads 可写 | 受控输出 |

**推荐的 VPS 用户配置：**
```bash
# 为 Claude 狩猎创建一个沙箱用户
useradd -m -s /bin/bash hunter
# 限制网络访问（iptables 示例）
iptables -A OUTPUT -m owner --uid-owner hunter -d <target-ip-range> -j ACCEPT
iptables -A OUTPUT -m owner --uid-owner hunter -j DROP  # 拦截其他所有流量
```

## 决策点 🔀

```mermaid
flowchart TD
    A{Where are you?} -->|At desk| B[Mode 1: Local Desktop]
    A -->|On phone / traveling| C[Mode 2: Discord Bot]
    A -->|At desk, multiple targets| D[Mode 3: tmux Multi-Pane]
    B --> E[Interactive pair hacking]
    C --> F[Remote commands via Discord]
    D --> G[4 parallel Claude sessions]
    E --> H{Need overnight?}
    F --> H
    G --> H
    H -->|Yes| I[Set overnight prompt + dangerouslySkipPermissions]
    H -->|No| J[Continue interactive session]
```

## 创造性指令

> **重要**：构建更多远程控制接口 — Slack 机器人、
> Telegram 机器人、Web 仪表盘。创建告警机制，在记录到关键发现时
> 通过 Discord 通知你。在 tmux 中自动化目标轮换。
> **像攻击者一样思考。适应。即兴发挥。**

## 🔵 蓝队
- 部署健壮的 WAF 规则以检测异常。
- 监控日志中的异常访问模式。

## 🛡️ 修复与缓解策略
- **输入验证：** 净化并严格对所有输入进行类型检查。
- **最小权限：** 限制组件的执行边界。


## 📚 共享资源
> 关于适用于所有漏洞类别的跨领域方法论，请参阅：
> - [`_shared/references/elite-chaining-strategy.md`](../_shared/references/elite-chaining-strategy.md) — 漏洞利用链方法论与高赏金链式组合模式
> - [`_shared/references/elite-report-writing.md`](../_shared/references/elite-report-writing.md) — 面向 HackerOne 优化的报告写作、CWE 快速参考
> - [`_shared/references/real-world-bounties.md`](../_shared/references/real-world-bounties.md) — 按漏洞类别整理的已披露真实赏金案例

## 参考资料
- 来源：[Critical Thinking Ep. 166](http://www.youtube.com/watch?v=qTX9u-EsjmM)
- tmux Cheat Sheet：[https://tmuxcheatsheet.com/](https://tmuxcheatsheet.com/)
- Discord.js Docs：[https://discord.js.org/](https://discord.js.org/)
- Claude CLI Permissions：[https://docs.anthropic.com/en/docs/claude-code](https://docs.anthropic.com/en/docs/claude-code)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/methodology/remote-hunting-workflow/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
