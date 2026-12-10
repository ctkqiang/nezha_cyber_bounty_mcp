---
name: macos-unified-log-analysis
title: macOS 统一日志分析
description: 对 macOS 统一日志系统（ULS）执行取证分析，以调查系统事件、应用崩溃、内核恐慌，以及潜在的失陷指标（IoCs），例如持久化机制或未授权访问。
platforms: [all]
severity_hint: 按实际影响评估（原难度：intermediate）
tags: [forensics, macos, unified-log, incident-response, log-analysis]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/incident-response/forensics/macos-unified-log-analysis/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# macOS 统一日志分析

## 使用场景
- 当调查 macOS 端点上的安全事件，需要追踪攻击者活动、恶意软件执行或系统异常时。
- 利用 Apple 的集中式日志架构诊断深层系统问题、应用崩溃或内核恐慌。
- 当传统日志文件（`/var/log/*`）不包含足够信息时，因为 macOS 已将大部分日志迁移到统一日志系统（内存中与二进制格式）。


## 前置条件
- 受影响系统的取证镜像或实时访问权限
- 配备分析工具的取证工作站（Autopsy、Volatility、Timeline Explorer）
- 已为证据处理启动的证据链（chain of custody）文档
- 用于磁盘取证的写保护器或内存采集工具（例如 DumpIt、WinPmem）

## 工作流程

### 阶段 1：理解统一日志系统（ULS）

```text
# 概念：ULS 在 macOS Sierra（10.12）中引入，取代了传统的基于文本的日志
# （如 system.log），成为一个高性能的集中式系统。日志以压缩的
# 专有二进制格式存储。
# 
# 关键位置：
# - 内存中：最近的易失性日志保存在内存中。
# - 磁盘上：`/var/db/diagnostics/` 与 `/var/db/uuidtext/`（需要很高的权限才能直接访问）。
# 
# 由于日志是二进制的，你不能直接 `cat` 或 `grep` 原始文件。你必须使用
# 内置的 `log` 命令行工具或 macOS Console 应用。
```

### 阶段 2：实时系统分类（使用 `log` 命令）

```bash
# 概念：使用 `log show` 命令查询 ULS。过滤至关重要，因为 ULS
# 会产生海量数据（每秒数千个事件）。

# 1. 查看过去 1 小时的日志
log show --last 1h

# 2. 按子系统与类别过滤（对降噪至关重要）
# 示例：仅查看认证事件（OpenDirectory/Authentication）
log show --predicate 'subsystem == "com.apple.opendirectoryd" AND category == "System"' --last 24h

# 3. 搜索特定关键词（例如可疑进程或 IP 地址）
log show --predicate 'eventMessage CONTAINS "sudo"' --last 2h
```

### 阶段 3：离线取证（分析日志归档）

```bash
# 概念：在 IR 过程中，你很少希望在实时系统上分析日志。相反，应收集一个
# `logarchive`（二进制日志的捆绑包），并在取证工作站上分析。

# 1. 在失陷的 Mac 上收集日志归档（需要 root）
sudo log collect --last 3d --output /tmp/compromised_mac.logarchive

# 2. 在取证 Mac 上分析该归档
log show --archive /path/to/compromised_mac.logarchive --predicate 'eventMessage CONTAINS "malware"'

# 3. 导出为 JSON，以便集成到 SIEM 或 Python 脚本中
log show --archive /path/to/compromised_mac.logarchive --style json > export.json
```

### 阶段 4：搜寻失陷指标（IoCs）

```text
# 概念：要找到恶意活动，你必须知道哪个子系统会产生相关日志。

# 1. 调查持久化（LaunchDaemons / LaunchAgents）
# 子系统：com.apple.xpc.launchd
log show --predicate 'subsystem == "com.apple.xpc.launchd" AND eventMessage CONTAINS "SubmitJob"' --last 24h

# 2. 调查终端 / Shell 执行
log show --predicate 'process == "Terminal" OR process == "bash" OR process == "zsh"'

# 3. 调查 Gatekeeper/XProtect（Apple 内置 AV）
log show --predicate 'subsystem == "com.apple.syspolicy" OR subsystem == "com.apple.xprotect"'
```

#### 决策点 🔀
```mermaid
flowchart TD
    A[Isolate macOS Endpoint] --> B{Live Analysis or Offline Triage?}
    B -->|Offline (Preferred)| C[Run `sudo log collect` to generate `.logarchive`]
    B -->|Live| D[Use `log show` or Console.app directly]
    C --> E[Transfer `.logarchive` to Forensic Workstation]
    E --> F[Construct precise Predicate filters]
    D --> F
    F --> G{Are relevant events found?}
    G -->|Yes| H[Export to JSON, timeline the events, correlate with file system artifacts e.g. fseventsd]
    G -->|No| I[Broaden predicate filters, check timestamps, or pivot to alternative artifacts like Browser History or Spotlight]
```

## 🔵 蓝队检测与防御
- **集中转发**：macOS ULS 原生极难转发到标准 SIEM，因为它是二进制格式。利用端点代理（如 CrowdStrike Falcon、Jamf Protect，或专门设计的转发器如支持 ULS 的 Splunk Universal Forwarder）解析关键 ULS 事件（如认证失败或 `launchd` 修改）并发送到你的集中式日志平台。
- **日志保留策略**：默认情况下，macOS 会快速轮换高容量的易失性日志（通常根据磁盘空间在数天或数小时内）。确保系统通过 MDM 配置文件配置为更长时间保留关键安全日志，以支持有效的回溯式事件响应。
- **私有数据混淆**：需要理解 macOS 会原生地从 ULS 中遮蔽“私有”数据（在日志中显示 `<private>` 而非文件名/IP），除非安装了特定的配置描述文件。在受管设备上的活跃事件期间，部署启用私有数据日志的描述文件对获得完整可见性至关重要。

## 关键概念
| 概念 | 描述 |
|---------|-------------|
| 统一日志系统（ULS） | Apple 的集中式、高性能、二进制格式日志架构，取代传统文本日志 |
| Predicate | `log` 命令使用的一种高度特定的 C 风格过滤语法，用于高效查询 ULS 数据库 |
| `.logarchive` | 一个便携式目录捆绑包，包含 ULS 二进制 tracev3 文件的快照，非常适合离线取证分析 |


## 输出格式
```
Macos Unified Log Analysis — 评估报告
============================================================
目标：[目标标识]
评估人员：[操作员姓名]
日期：[评估日期]
范围：[授权范围]
MITRE ATT&CK：[相关技术 ID]

发现摘要：
  [发现 1]：[严重程度] — [简要描述]
  [发现 2]：[严重程度] — [简要描述]

详细结果：
  阶段 1：[阶段名称]
    - 结果：[结果]
    - 证据：[截图/日志引用]
    - 影响：[业务影响评估]

  阶段 2：[阶段名称]
    - 结果：[结果]
    - 证据：[截图/日志引用]
    - 影响：[业务影响评估]

风险评级：[严重/高/中/低/信息]
建议：
  1. [立即修复步骤]
  2. [长期加固措施]
  3. [监控/检测改进]
```


## 📚 共享资源
> 关于适用于所有漏洞类别的跨领域方法论，请参阅：
> - [`_shared/references/elite-chaining-strategy.md`](../_shared/references/elite-chaining-strategy.md) — 漏洞利用链方法论与高赏金链式组合模式
> - [`_shared/references/elite-report-writing.md`](../_shared/references/elite-report-writing.md) — 面向 HackerOne 优化的报告写作、CWE 快速参考
> - [`_shared/references/real-world-bounties.md`](../_shared/references/real-world-bounties.md) — 按漏洞类别整理的已披露真实赏金案例

## 参考资料
- Apple Developer：[macOS 中的日志](https://developer.apple.com/documentation/os/logging)
- SANS：[macOS 统一日志分析](https://www.sans.org/blog/macos-unified-log-analysis/)
- Objective-See：[macOS 统一日志系统](https://objective-see.org/blog/blog_0x33.html)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/incident-response/forensics/macos-unified-log-analysis/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
