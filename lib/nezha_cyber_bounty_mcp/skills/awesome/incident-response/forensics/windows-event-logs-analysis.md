---
name: windows-event-logs-analysis
title: Windows 事件日志分析
description: 对 Windows 事件日志（.evtx）进行全面取证分析，以追踪攻击者活动，包括横向移动、权限提升、凭证转储、持久化机制与远程代码执行。在事件响应、威胁狩猎或针对 Windows 系统与 Active Directory 环境的入侵后取证调查中使用本技能。
platforms: [all]
severity_hint: 按实际影响评估（原难度：intermediate）
tags: [forensics, event-logs, incident-response, sysmon, lateral-movement, active-directory, dfir, threat-hunting]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/incident-response/forensics/windows-event-logs-analysis/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# Windows 事件日志分析

## 使用场景
- 当响应涉及 Windows 系统被入侵的安全事件时。
- 当在 Active Directory 环境中进行威胁狩猎、寻找横向移动迹象时。
- 当进行入侵后取证分析以重建攻击者活动时间线时。
- 当调查疑似凭证窃取（Pass-the-Hash、Kerberoasting、DCSync）时。
- 当分析持久化机制（服务、计划任务、WMI 订阅）时。

**何时不要使用**：Linux/macOS 日志分析请使用相应的 syslog/auditd 技能。内存取证请使用 `volatility-memory-forensics`。

## 前置条件
- 可访问 Windows 事件日志文件（.evtx）—— 无论是实时系统还是已获取的取证镜像
- 用于自动化解析的 Chainsaw、Hayabusa 或 EvtxECmd
- 用于威胁检测的 Sigma 规则仓库
- 用于手工调查的 PowerShell 5.1+
- 已安装 Sysmon（建议用于增强日志记录）

## 工作流程

### 阶段 1：理解关键事件 ID

```text
# === 认证事件（Security.evtx） ===
事件 ID 4624 —— 登录成功
  登录类型 2：  Interactive（物理键盘/KVM）
  登录类型 3：  Network（SMB 共享访问、PSExec、WMI）
  登录类型 7：  Unlock（屏幕解锁）
  登录类型 9：  NewCredentials（RunAs /netonly —— 用于远程访问的凭证）
  登录类型 10： RemoteInteractive（RDP）

事件 ID 4625 —— 登录失败（暴力破解迹象）
  关注：多个 4625 后跟 4624 = 暴力破解成功

事件 ID 4648 —— 显式凭证登录（RunAs、PassTheHash 迹象）

事件 ID 4672 —— 授予特殊权限（管理员/SYSTEM 登录）
  告警：非预期用户获得 SeDebugPrivilege、SeTcbPrivilege 时

事件 ID 4776 —— NTLM 认证（本地 SAM 校验）
  关注："Error Code: 0xC0000064" = 用户名不存在
  关注："Error Code: 0xC000006A" = 密码错误

# === KERBEROS 事件（Security.evtx） ===
事件 ID 4768 —— TGT 请求（AS-REQ）
  AS-REProast 迹象：带 SPN 的账户使用加密类型 0x17（RC4）

事件 ID 4769 —— 服务票据请求（TGS-REQ）
  Kerberoasting 迹象：针对服务账户使用加密类型 0x17（RC4）

事件 ID 4771 —— Kerberos 预认证失败
  密码喷洒迹象：跨不同账户的多次失败

# === 进程与执行事件 ===
事件 ID 4688 —— 新进程创建（Security.evtx）
  启用"在进程创建事件中包含命令行"组策略
  关注：powershell.exe -enc、cmd.exe /c、wmic、certutil、bitsadmin

Sysmon 事件 ID 1 —— 进程创建（详细命令行 + 哈希）
  进程跟踪的黄金标准 —— 包含 ParentImage、Hashes、User

# === 横向移动指标 ===
事件 ID 7045 —— 新服务安装（System.evtx）
  PSExec 迹象：服务名 "PSEXESVC"，ImagePath 指向远程可执行文件
  关注：随机命名的服务、服务路径中的 Base64

事件 ID 5140 —— 访问网络共享（Security.evtx）
  关注：来自非预期来源的 \\*\ADMIN$、\\*\C$、\\*\IPC$ 访问

事件 ID 5145 —— 网络共享对象访问（文件级详细访问）

# === 持久化指标 ===
事件 ID 4698 —— 计划任务创建（Security.evtx）
事件 ID 4699 —— 计划任务删除
Sysmon 事件 ID 19/20/21 —— WMI 事件过滤器/消费者/绑定创建
事件 ID 7040 —— 服务启动类型变更（自动启动持久化）

# === POWERSHELL 日志记录 ===
事件 ID 4104 —— 脚本块日志（PowerShell/Operational）
  捕获去混淆后的脚本内容 —— 主要取证来源
事件 ID 4103 —— 模块日志
事件 ID 400/403 —— PowerShell 引擎启动/停止
```

### 阶段 2：使用自动化工具快速分诊

```bash
# === CHAINSAW —— 基于 Sigma 的狩猎 ===
# 概念：对照社区 Sigma 规则快速扫描数千个 .evtx 文件。

# 1. 下载并结合 Sigma 规则运行 Chainsaw
git clone https://github.com/WithSecureLabs/chainsaw.git
git clone https://github.com/SigmaHQ/sigma.git

# 2. 对所有收集到的 .evtx 文件执行完整狩猎
chainsaw hunt C:\Forensics\EVTX\ \
  --sigma sigma/rules/ \
  --mapping sigma/tools/config/generic/windows-audit.yml \
  --csv output_chainsaw/ \
  --full

# 3. 搜索特定 IOC
chainsaw search "mimikatz" -i C:\Forensics\EVTX\ --timestamp
chainsaw search "vssadmin" -i C:\Forensics\EVTX\ --timestamp
chainsaw search "PSEXESVC" -i C:\Forensics\EVTX\ --timestamp
chainsaw search "certutil" -i C:\Forensics\EVTX\ --timestamp

# === HAYABUSA —— 基于时间线的分析 ===
# 概念：从 Windows 事件日志创建取证时间线。

# 4. 生成 CSV 时间线
hayabusa csv-timeline \
  -d C:\Forensics\EVTX\ \
  -o timeline.csv \
  --RFC-3339

# 5. 生成汇总指标
hayabusa metrics -d C:\Forensics\EVTX\

# 6. 检测登录异常
hayabusa logon-summary -d C:\Forensics\EVTX\ -o logon_summary.csv

# === EVTXECMD（Eric Zimmerman） ===
# 7. 使用自定义映射解析特定日志文件
EvtxECmd.exe -d C:\Forensics\EVTX\ --csv C:\Forensics\output\ --csvf parsed_logs.csv
# 在 Timeline Explorer 中打开 parsed_logs.csv 进行可视化分析
```

### 阶段 3：针对性的 PowerShell 深入分析

```powershell
# === 横向移动检测 ===

# 1. 查找网络登录（类型 3）—— 表明 SMB/WMI/PSExec 横向移动
Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4624} |
  Where-Object { $_.Properties[8].Value -eq 3 } |
  Select-Object TimeCreated,
    @{N='TargetUser'; E={$_.Properties[5].Value}},
    @{N='SourceIP'; E={$_.Properties[18].Value}},
    @{N='SourceHost'; E={$_.Properties[11].Value}},
    @{N='LogonProcess'; E={$_.Properties[9].Value}} |
  Sort-Object TimeCreated |
  Format-Table -AutoSize

# 2. 查找 RDP 登录（类型 10）—— 远程桌面连接
Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4624} |
  Where-Object { $_.Properties[8].Value -eq 10 } |
  Select-Object TimeCreated,
    @{N='TargetUser'; E={$_.Properties[5].Value}},
    @{N='SourceIP'; E={$_.Properties[18].Value}} |
  Format-Table -AutoSize

# === 服务安装（PSExec / 持久化） ===

# 3. 查找新安装的服务 —— 关键的横向移动指标
Get-WinEvent -FilterHashtable @{LogName='System'; Id=7045} |
  Select-Object TimeCreated,
    @{N='ServiceName'; E={$_.Properties[0].Value}},
    @{N='ImagePath'; E={$_.Properties[1].Value}},
    @{N='ServiceType'; E={$_.Properties[2].Value}},
    @{N='StartType'; E={$_.Properties[3].Value}},
    @{N='AccountName'; E={$_.Properties[4].Value}} |
  Format-Table -AutoSize

# === 凭证窃取检测 ===

# 4. 查找 Kerberoasting（使用 RC4 加密的 TGS 请求）
Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4769} |
  Where-Object { $_.Properties[5].Value -eq '0x17' } | # RC4 = Kerberoasting
  Select-Object TimeCreated,
    @{N='TargetUser'; E={$_.Properties[0].Value}},
    @{N='ServiceName'; E={$_.Properties[2].Value}},
    @{N='ClientIP'; E={$_.Properties[6].Value}} |
  Format-Table -AutoSize

# 5. 检测 DCSync（来自非 DC 来源的复制请求）
Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4662} |
  Where-Object {
    $_.Properties[8].Value -match '1131f6ad-9c07-11d1-f79f-00c04fc2dcd2' -or  # DS-Replication-Get-Changes-All
    $_.Properties[8].Value -match '1131f6aa-9c07-11d1-f79f-00c04fc2dcd2'       # DS-Replication-Get-Changes
  } |
  Select-Object TimeCreated,
    @{N='SubjectUser'; E={$_.Properties[1].Value}},
    @{N='ObjectName'; E={$_.Properties[6].Value}} |
  Format-Table -AutoSize

# === POWERSHELL 取证 ===

# 6. 提取所有 PowerShell 脚本块日志内容
Get-WinEvent -FilterHashtable @{LogName='Microsoft-Windows-PowerShell/Operational'; Id=4104} |
  Select-Object TimeCreated,
    @{N='ScriptBlock'; E={$_.Properties[2].Value}} |
  Where-Object { $_.ScriptBlock -match 'Invoke-|IEX|DownloadString|EncodedCommand|-enc ' } |
  Format-List

# === 计划任务取证 ===

# 7. 查找已创建的计划任务
Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4698} |
  Select-Object TimeCreated,
    @{N='Creator'; E={$_.Properties[1].Value}},
    @{N='TaskName'; E={$_.Properties[4].Value}},
    @{N='TaskContent'; E={$_.Properties[5].Value}} |
  Format-Table -AutoSize
```

### 阶段 4：构建攻击时间线

```powershell
# 概念：关联多个日志来源的事件，以重建
# 攻击者完整的杀伤链时间线。

# 1. 将所有相关事件连同时间戳导出为 CSV
$LogSources = @(
    @{LogName='Security'; Id=@(4624,4625,4648,4672,4768,4769,4688,4698,5140,5145)},
    @{LogName='System'; Id=@(7045,7040)},
    @{LogName='Microsoft-Windows-PowerShell/Operational'; Id=@(4104,4103)}
)

$AllEvents = @()
foreach ($source in $LogSources) {
    $events = Get-WinEvent -FilterHashtable $source -ErrorAction SilentlyContinue
    $AllEvents += $events
}

$AllEvents |
  Sort-Object TimeCreated |
  Select-Object TimeCreated, LogName, Id, Message |
  Export-Csv -Path "C:\Forensics\attack_timeline.csv" -NoTypeInformation

# 2. 识别初始入侵点（最早的可疑事件）
$AllEvents |
  Sort-Object TimeCreated |
  Select-Object -First 20 TimeCreated, LogName, Id, @{N='Summary';E={$_.Message.Substring(0,100)}} |
  Format-Table -AutoSize
```

#### 决策点 🔀
```mermaid
flowchart TD
    A[从受影响系统收集 .evtx 文件] --> B[运行 Chainsaw/Hayabusa 自动扫描]
    B --> C{Sigma 规则是否检测到已知 TTP？}
    C -->|是| D[调查被标记的事件 —— 提取 IOC]
    C -->|否| E[手工 PowerShell 深入分析 —— 按事件 ID 搜索]
    D --> F{是否检测到横向移动？类型 3 登录、7045 服务}
    E --> F
    F -->|是| G[识别来源 IP —— 确定其它受入侵主机的范围]
    F -->|否| H[聚焦本地持久化 —— 任务、服务、WMI、注册表]
    G --> I[在所有已确定范围的系统上构建完整攻击时间线]
    H --> I
    I --> J[生成包含 IOC 与建议的取证报告]
```

## 🔵 蓝队检测与防御

### 主动日志配置
- **启用 PowerShell 脚本块日志**：`GPO → Computer Configuration → Administrative Templates → Windows Components → Windows PowerShell → Turn on PowerShell Script Block Logging`
- **启用进程命令行审计**：`GPO → Computer Configuration → Administrative Templates → System → Audit Process Creation → Include command line in process creation events`
- **部署 Sysmon**：使用 SwiftOnSecurity 或 Olaf Hartong 配置安装，以获得全面的端点遥测
- **转发到 SIEM**：配置 Windows 事件转发（WEF）或基于代理的收集，以集中化日志

### 需要配置的关键告警
- 来自同一来源的多个 4625（登录失败）后跟 4624（成功）= 暴力破解
- 来自非服务账户、加密类型为 0x17 的 4769 = Kerberoasting
- 服务名为 PSEXESVC 或随机名称的 7045 = 横向移动
- 非预期用户获得 SeDebugPrivilege 的 4672 = 权限提升尝试
- 带编码命令或远程 URL 的 4698（计划任务）= 持久化

## 关键概念
| 概念 | 描述 |
|---------|-------------|
| 事件 ID 4624 | 登录成功事件 —— LogonType 字段揭示登录是**如何**发生的（交互式、网络、RDP 等） |
| 事件 ID 7045 | 新服务安装 —— PSExec 及其它安装服务的横向移动工具的关键指标 |
| 事件 ID 4769 | Kerberos TGS 请求 —— 加密类型 0x17（RC4）表明可能存在 Kerberoasting 攻击 |
| 事件 ID 4104 | PowerShell 脚本块日志 —— 捕获已执行脚本实际的去混淆内容 |
| Sysmon | Microsoft Sysinternals 工具，在原生 Windows 日志之外提供增强的进程、网络与文件系统遥测 |
| Sigma Rules | 厂商无关的检测格式，Chainsaw/Hayabusa 用它匹配事件日志中的已知攻击模式 |
| LogonType 3 | 通过 SMB 的网络登录 —— 通过 PSExec、WMI 或映射驱动器进行横向移动的主要指标 |
| DCSync | 一种 Active Directory 攻击，通过滥用 DS-Replication 权限复制域凭证（事件 ID 4662） |

## 输出格式
```
取证分析报告 —— Windows 事件日志调查
============================================================
事件：疑似 Active Directory 入侵
分析系统：DC01、FS01、WS-ADMIN-PC（3 个系统，247 个 .evtx 文件）
分析时段：2024-01-15 02:00 UTC — 2024-01-17 18:00 UTC

攻击者活动时间线：
  2024-01-15 02:14 —— 通过来自 185.x.x.x 的 RDP（4624/Type 10）初始访问 → WS-ADMIN-PC
  2024-01-15 02:18 —— 检测到 Mimikatz 执行（4104 脚本块 + Sysmon ID 1）
  2024-01-15 02:22 —— 凭证转储：访问 lsass.exe（Sysmon ID 10）
  2024-01-15 03:01 —— 横向移动：类型 3 登录 WS-ADMIN-PC → FS01（NTLM 认证）
  2024-01-15 03:02 —— 在 FS01 上安装服务："PSEXESVC"（7045）
  2024-01-15 03:15 —— 检测到 Kerberoasting：针对 svc_backup 的 RC4 TGS 请求（4769）
  2024-01-16 01:00 —— 来自 WS-ADMIN-PC（非 DC 来源）的 DCSync 复制（4662）
  2024-01-16 01:05 —— 很可能已创建黄金票据（此后无 4768 TGT 请求）

提取的 IOC：
  来源 IP：185.x.x.x（外部）、10.0.1.50（WS-ADMIN-PC 内网）
  受入侵账户：admin_jsmith、svc_backup、krbtgt（DCSync）
  检测到的工具：Mimikatz、PSExec、SharpHound

建议：
  1. 重置 krbtgt 密码两次（使黄金票据失效）
  2. 重置所有受入侵账户的密码
  3. 阻断外部 RDP 访问，强制启用 MFA
  4. 部署带增强配置的 Sysmon
  5. 启用 PowerShell 受限语言模式
```

## 🛡️ 修复与缓解策略
- **输入校验：** 净化并对所有输入做严格类型检查。
- **最小权限：** 约束组件的执行边界。


## 📚 共享资源
> 关于适用于所有漏洞类别的跨领域方法论，请参阅：
> - [`_shared/references/elite-chaining-strategy.md`](../_shared/references/elite-chaining-strategy.md) — 漏洞利用链方法论与高赏金链式组合模式
> - [`_shared/references/elite-report-writing.md`](../_shared/references/elite-report-writing.md) — 面向 HackerOne 优化的报告写作、CWE 快速参考
> - [`_shared/references/real-world-bounties.md`](../_shared/references/real-world-bounties.md) — 按漏洞类别整理的已披露真实赏金案例

## 参考资料
- SANS：[Windows Logon Forensics Cheat Sheet (PDF)](https://www.sans.org/posters/windows-forensic-analysis/)
- Microsoft：[Security Audit Events Reference](https://learn.microsoft.com/en-us/windows/security/threat-protection/auditing/advanced-security-audit-policy-settings)
- Chainsaw：[Rapid Event Log Parsing](https://github.com/WithSecureLabs/chainsaw)
- Hayabusa：[Windows Event Log Timeline Generator](https://github.com/Yamato-Security/hayabusa)
- SwiftOnSecurity：[Sysmon Configuration](https://github.com/SwiftOnSecurity/sysmon-config)
- JPCERT/CC：[LogonTracer — AD Log Visualizer](https://github.com/JPCERTCC/LogonTracer)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/incident-response/forensics/windows-event-logs-analysis/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
