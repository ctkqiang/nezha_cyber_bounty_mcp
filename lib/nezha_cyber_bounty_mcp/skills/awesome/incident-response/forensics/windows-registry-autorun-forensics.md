---
name: windows-registry-autorun-forensics
title: Windows 注册表自启动取证
description: 分析 Windows 注册表以发现恶意持久化机制。本技能详细说明如何调查 Run 键、服务、计划任务注册表键以及映像文件执行选项（IFEO），以定位隐藏后门。
platforms: [all]
severity_hint: 按实际影响评估（原难度：intermediate）
tags: [registry, forensics, incident-response, autoruns, dfir, persistence, ifeo]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/incident-response/forensics/windows-registry-autorun-forensics/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# Windows 注册表自启动取证

## 使用场景
- 在对可能已失陷的 Windows 系统进行初步排查时，用于识别恶意软件如何在重启后存活。
- 在从取证磁盘镜像中提取注册表配置单元（SAM、SYSTEM、SOFTWARE、NTUSER.DAT）以进行离线分析之后。

## 前置条件
- 受影响系统的取证镜像或实时访问权限
- 配备分析工具（Autopsy、Volatility、Timeline Explorer）的取证工作站
- 为证据处理而启动的证据链（chain of custody）文档
- 用于磁盘取证的写保护器，或内存采集工具（例如 DumpIt、WinPmem）

## 工作流程

### 阶段 1：识别 Run / RunOnce 键

```powershell
# 概念：Windows 注册表 Get-ItemProperty -Path "HKLM:\Software\Microsoft\Windows\CurrentVersion\Run"
Get-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"
```

### 阶段 2：检测 IFEO（映像文件执行选项）注入

```powershell
# Get-ChildItem -Path "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options" | Select-Object Name | Where-Object { $_.Name -match "sethc.exe|utilman.exe" }
# ```

### 阶段 3：检查服务注册表键

```powershell
# Get-ChildItem -Path "HKLM:\SYSTEM\CurrentControlSet\Services" | Where-Object { (Get-ItemProperty $_.PSPath).ImagePath -match "C:\\Users\\|C:\\ProgramData\\" } | Select-Object Name, @{Name="ImagePath"; Expression={(Get-ItemProperty $_.PSPath).ImagePath}}
```

### 阶段 4：使用 RegRipper 进行离线分析

```bash
# # rip.pl -r /mnt/evidence/Windows/System32/config/SOFTWARE -p run
rip.pl -r /mnt/evidence/Users/Bob/NTUSER.DAT -p userinit
```

#### 决策点 🔀
```mermaid
flowchart TD
    A[Extract Hives ] --> B{Parse Keys ]}
    B -->|Yes| C[Identify Anomalies ]
    B -->|No| D[Check Alternate ]
    C --> E[Extract Artifacts ]
```

## 🔵 蓝队检测与防御
- **Sysinternals Autoruns**：**注册表键审计（GPO）**：**注册表活动监控（Sysmon 事件 ID 12、13、14）**：关键概念
| 概念 | 描述 |
|---------|-------------|
## 输出格式
```
Windows 注册表自启动取证 — 评估报告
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
- SANS: [Windows Registry Forensics](https://www.sans.org/posters/windows-forensic-analysis/)
- Microsoft Sysinternals: [Autoruns](https://docs.microsoft.com/en-us/sysinternals/downloads/autoruns)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/incident-response/forensics/windows-registry-autorun-forensics/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
