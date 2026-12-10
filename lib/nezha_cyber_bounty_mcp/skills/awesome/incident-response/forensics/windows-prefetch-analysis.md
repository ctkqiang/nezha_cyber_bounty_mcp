---
name: windows-prefetch-analysis
title: Windows Prefetch 分析
description: 分析 Windows Prefetch 文件（.pf）以确定程序执行的证据。本技能详细说明如何提取执行时间、运行次数以及程序访问的文件路径，这对于事件响应与恶意软件时间线重建至关重要。
platforms: [all]
severity_hint: 按实际影响评估（原难度：intermediate）
tags: [forensics, dfir, prefetch, incident-response, program-execution, evidence]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/incident-response/forensics/windows-prefetch-analysis/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# Windows Prefetch 分析

## 使用场景
- 在调查被入侵的 Windows 系统以回答这个问题时：“攻击者究竟有没有运行过这个工具/恶意软件？”
- 通过检查执行时间戳与访问的文件，构建威胁行为者活动的时间线。
- 当攻击者已删除其恶意软件，但 Prefetch 文件仍作为证据保留时。


## 前置条件
- 受影响系统的取证镜像或实时访问权限
- 装有分析工具的取证工作站（Autopsy、Volatility、Timeline Explorer）
- 为证据处理启动了证据链（chain of custody）文档
- 用于磁盘取证的写保护器，或内存获取工具（例如 DumpIt、WinPmem）

## 工作流程

### 阶段 1：定位并理解 Prefetch 文件

Prefetch 文件通常位于 `C:\Windows\Prefetch`。
它们以 `.pf` 结尾命名（例如 `CMD.EXE-4A81B364.pf`）。

*注意：Prefetch 在 Windows 客户端操作系统架构上默认启用，但在 Windows Server 上可能被禁用。*

### 阶段 2：使用 PECmd（Eric Zimmerman 的工具）进行离线分析

```cmd
# 概念：解析单个 Prefetch 文件 PECmd.exe -f "C:\Windows\Prefetch\MIMIKATZ.EXE-53D22409.pf"

# PECmd.exe -d "C:\Windows\Prefetch\" -q --csv "C:\Forensics\Output" --csvf "prefetch_timeline.csv"
```

### 阶段 3：解读输出

检查解析输出时，重点关注：
- **运行次数（Run Count）**：该二进制文件被执行了多少次？
- **执行时间**：最多 8 个先前的执行时间戳（取决于操作系统版本）。最后执行时间对时间线构建至关重要。
- **访问的文件/目录**：程序加载的目录与文件（例如 DLL、配置文件、攻击者交互过的文本文件）。

### 阶段 4：基础实时系统检查（PowerShell）

```powershell
# Get-ChildItem -Path "C:\Windows\Prefetch" | Where-Object { $_.Name -match "MIMIKATZ|PSEXEC|NC.EXE" } | Select-Object Name, LastWriteTime
```

#### 决策点 🔀
```mermaid
flowchart TD
    A[定位 Prefetch 文件夹] --> B{Prefetch 是否启用？}
    B -->|是| C[提取 .pf 文件]
    B -->|否| D[检查 ShimCache/Amcache]
    C --> E[使用 PECmd 解析]
```

## 🔵 蓝队检测与防御
- **监控 Prefetch 文件的删除**：**集中式取证收集**：**通过文件路径进行威胁狩猎**：关键概念
| 概念 | 描述 |
|---------|-------------|
## 输出格式
```
Windows Prefetch 分析 — 评估报告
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
- SANS InfoSec Reading Room：[Prefetch Forensics](https://www.sans.org/white-papers/36972/)
- Eric Zimmerman Tools：[PECmd](https://ericzimmerman.github.io/#!index.md)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/incident-response/forensics/windows-prefetch-analysis/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
