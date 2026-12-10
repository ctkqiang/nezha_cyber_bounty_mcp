---
name: sysmon-process-creation-analysis
title: Sysmon 进程创建分析（事件 ID 1）
description: 分析 Sysmon 事件 ID 1（进程创建）日志，以识别恶意执行、就地取材二进制文件（LOLBins）、命令行混淆以及可疑的父子进程关系。
platforms: [all]
severity_hint: 按实际影响评估（原难度：intermediate）
tags: [sysmon, dfir, process-creation, event-id-1, threat-hunting, blue-teaming, lolbins]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/incident-response/forensics/sysmon-process-creation-analysis/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# Sysmon 进程创建分析（事件 ID 1）

## 使用场景
- 在主动威胁狩猎或被动事件响应期间，追踪恶意软件、脚本或攻击者活动的执行流程。
- 用于检测 LOLBins（如 PowerShell、cmd、certutil）的使用，并识别表明恶意意图的混淆命令行参数。


## 前置条件
- 受影响系统的取证镜像或实时访问权限
- 配备分析工具的取证工作站（Autopsy、Volatility、Timeline Explorer）
- 已启动用于证据处理的证据链保管文档
- 用于磁盘取证的写保护器，或内存获取工具（例如 DumpIt、WinPmem）

## 工作流程

### 阶段 1：理解事件 ID 1 的字段

```text
# 概念：Sysmon 事件 ID 1 ```

### 阶段 2：搜寻可疑的父子关系

```powershell
# Get-WinEvent -LogName "Microsoft-Windows-Sysmon/Operational" | Where-Object { 
  $_.Id -eq 1 -and $_.Message -match "ParentImage:.*winword.exe" -and $_.Message -match "Image:.*(?:powershell\.exe|cmd\.exe|wscript\.exe|cscript\.exe)" 
} | Select-Object TimeCreated, Message | Format-List
```

### 阶段 3：检测命令行混淆与编码

```splunk
# index=sysmon EventCode=1 (CommandLine="*-e*" OR CommandLine="*-enc*" OR CommandLine="*-EncodedCommand*") Image="*\\powershell.exe"
| table _time, User, ParentImage, Image, CommandLine
```

### 阶段 4：搜寻已知 LOLBins（就地取材）

```spl
# index=sysmon EventCode=1 (Image="*\\certutil.exe" AND (CommandLine="*-urlcache*" OR CommandLine="*-f*" OR CommandLine="*-split*"))
| stats count by CommandLine, User, Computer
```

#### 决策点 🔀
```mermaid
flowchart TD
    A[分析事件 ] --> B{可疑指示符？ ]}
    B -->|是| C[调查上下文 ]
    B -->|否| D[记录为良性 ]
    C --> E[提取工件 ]
```

## 🔵 蓝队检测与防御
- **过滤器调优**：**上下文基线**：- **关联规则**：关键概念
| 概念 | 描述 |
|---------|-------------|
## 输出格式
```
Sysmon 进程创建分析 —— 评估报告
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
- Microsoft：[Sysmon Setup and Configuration](https://docs.microsoft.com/en-us/sysinternals/downloads/sysmon)
- JPCERT：[Tool Analysis Result Sheet](https://jpcertcc.github.io/ToolAnalysisResultSheet/)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/incident-response/forensics/sysmon-process-creation-analysis/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
