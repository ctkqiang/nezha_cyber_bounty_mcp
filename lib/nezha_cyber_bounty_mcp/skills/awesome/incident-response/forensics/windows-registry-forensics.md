---
name: windows-registry-forensics
title: Windows 注册表取证
description: 对 Windows 注册表结构（SAM、SYSTEM、SOFTWARE、NTUSER.DAT）进行专家级事件响应分析。提取关键工件，详述威胁行为者的执行活动（ShimCache、Amcache、UserAssist）、持久化机制（RunKeys）以及横向移动活动（RDP 连接、映射驱动器）。
platforms: [all]
severity_hint: 按实际影响评估（原难度：expert）
tags: [forensics, registry, incident-response, shimcache, amcache, userassist, lateral-movement]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/incident-response/forensics/windows-registry-forensics/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# Windows 注册表取证

## 使用场景
- 在重大事件中对受感染的 Windows 工作站进行分诊，以确定*确切*运行了哪些恶意可执行文件、何时运行，以及插入了哪些特定 USB 设备。
- 用于检测隐藏在 `SOFTWARE` 或 `SYSTEM` 配置单元深处的、使用冷门 "Run" 键或服务项的长期隐蔽恶意软件持久化。
- 用于通过解析域内历史 RDP 连接、MRU（最近使用）跳转列表以及 `NTUSER.DAT` 中输入的 URL，重建攻击者跨域的横向移动路径。


## 前置条件
- 受影响系统的取证镜像或实时访问权限
- 配备分析工具的取证工作站（Autopsy、Volatility、Timeline Explorer）
- 已启动用于证据处理的证据链保管文档
- 用于磁盘取证的写保护器，或内存获取工具（例如 DumpIt、WinPmem）

## 工作流程

### 阶段 1：获取配置单元（实时分诊）

```text
# 概念：操作系统运行时，注册表配置单元被 Windows 内核严格锁定。
# 你不能简单地“复制”它们。必须通过 KAPE、卷影副本（VSS）
# 或专门提取工具来获取。

# 系统级配置单元（位于 `C:\Windows\System32\config`）：
# - SYSTEM（系统配置、网络接口、设备）
# - SOFTWARE（已安装的应用程序、全局 Run 键）
# - SAM（本地用户账户与 NTLM 密码哈希）
# - SECURITY（LSA 策略、用户权限）
# - Amcache.hve（应用程序执行缓存）

# 用户级配置单元（位于 `C:\Users\<Username>\`）：
# - NTUSER.DAT（用户配置、输入路径、UserAssist、最近文档）

# 1. 通过 KAPE（Kroll Artifact Parser and Extractor）提取：
kape.exe --tsource C: --target RegistryHives --tdest C:\Triage_Data\
```

### 阶段 2：执行证据（Amcache 与 ShimCache）

```text
# 概念：恶意软件执行过吗？如果攻击者删除了 `malware.exe`，注册表
# 仍然通过兼容性缓存清晰地记得它*曾经*存在并*运行*过，哪怕是在几个月前。

# 1. 解析 Amcache（Amcache.hve）
# 该配置单元细致地记录 Windows 10/11 上几乎每一个可执行文件的 SHA1 哈希、绝对路径、
# 文件大小与首次执行时间。
# 分析工具：将 `Amcache.hve` 加载到 Eric Zimmerman 的 Registry Explorer，或运行 RegRipper。
# 路径：Root\InventoryApplicationFile
# 结果：发现 `C:\Windows\Temp\payload.exe` 于 2024-03-12 02:45 UTC 执行，SHA1 哈希为 `F8B...`。

# 2. 解析 ShimCache / AppCompatCache（SYSTEM 配置单元）
# 跟踪最近运行的可执行文件以确保操作系统兼容性。其价值在于可在重启后留存。
# 路径：SYSTEM\CurrentControlSet\Control\Session Manager\AppCompatCache
# 结果：发现攻击者将 `powershell.exe` 重命名为 `svchost.exe` 并执行。
```

### 阶段 3：横向移动与网络活动证据

```text
# 概念：攻击者攻陷一台工作站，然后通过 RDP 连接到域控制器。
# 即使他们删除了 Windows 事件日志，RDP 客户端也会将连接过的 IP 地址与用户名
# 永久记录在特定用户的注册表（NTUSER.DAT）中。

# 1. 分析 RDP 连接（NTUSER.DAT）
# 路径：Software\Microsoft\Terminal Server Client\Default
# 结果：列出 IP 地址 `10.1.5.55` 与 `MRU0`（最近使用）。
# 路径：Software\Microsoft\Terminal Server Client\Servers\<IP_Address>
# 结果：列出 `UsernameHint`（例如 `Administrator` 或 `SVC_Account`），确切证明他们使用了
# 哪一个被劫持的账户跳转至服务器。

# 2. 分析映射的网络驱动器（NTUSER.DAT）
# 路径：Software\Microsoft\Windows\CurrentVersion\Explorer\Map Network Drive MRU
# 结果：显示攻击者将 `\\Finance-Server\C$` 管理共享映射到本地 `Z:` 盘以外带数据。
```

### 阶段 4：证明持久化机制（RunKeys）

```text
# 概念：恶意软件必须在重启后存活。它会写入一个条目告诉 Windows“每次启动时运行我。”

# 1. 分析标准 Run / RunOnce 键（SOFTWARE 与 NTUSER.DAT）
# 系统级（影响所有用户）：SOFTWARE\Microsoft\Windows\CurrentVersion\Run
# 用户级：NTUSER.DAT\Software\Microsoft\Windows\CurrentVersion\Run
# 结果：发现一个名为 `Windows_Updater` 的条目指向 `C:\ProgramData\svchost.exe`。

# 2. 冷门持久化（SYSTEM 配置单元服务）
# 路径：SYSTEM\CurrentControlSet\Services
# 攻击者创建隐藏的恶意服务来执行 DLL。分析 `ImagePath` 与 `ErrorControl` 值
# 以判断 Payload 是否通过 ServiceHost 启动。
```

#### 决策点 🔀
```mermaid
flowchart TD
    A[获取被锁定的注册表配置单元] --> B{分析目标是什么？}
    B -->|证明执行| C[解析 Amcache.hve 与 SYSTEM 中的 ShimCache]
    B -->|查找持久化| D[解析 NTUSER.DAT 与 SOFTWARE 中的 Run 键、SYSTEM 中的 Services]
    B -->|追踪用户操作| E[解析 NTUSER.DAT 中的 UserAssist 与 TypedURLs]
    C --> F[恢复已删除恶意软件的 SHA1 哈希与编译时间戳]
    D --> G[识别在启动时静默运行的恶意 DLL 或 PowerShell 加载器]
    E --> H[证明攻击者访问过特定机密 PDF 文件或目录（`RecentDocs`）]
    F --> I[将哈希上传至 VirusTotal / 编写 YARA 规则以在全网扫荡]
```

## 🔵 蓝队检测与防御
- **自动化工件解析**：传统 IT 部门响应事件时，会通过网络对整块 1TB 硬盘做镜像（耗时 24 小时）。精英 IR 团队会快速在数千个端点部署 KAPE 或 Velociraptor，仅针对并提取注册表配置单元与事件日志（平均 50MB），在数秒内返回整个组织的取证数据与执行证据。
- **Sysmon 集成**：注册表极其复杂。部署 Microsoft Sysmon（System Monitor），优先关注事件 ID 12、13 和 14（注册表对象创建、修改与删除），特别监控 `\CurrentVersion\Run` 或 `\Services\` 等路径。Sysmon 会将冷门的注册表十六进制修改即时转换为易于解析的 JSON 字符串，并注入 SIEM。
- **限制管理员执行**：绝大多数根深蒂固的攻击者持久化都需要修改 `SYSTEM` 或 `SOFTWARE` 配置单元。实施端点权限管理（EPM），严格限制标准用户获得本地管理员权限，会迫使攻击者转向 `NTUSER.DAT` 持久化，从而同样简化分诊过程。

## 关键概念
| 概念 | 描述 |
|---------|-------------|
| 注册表配置单元 | Windows 注册表中键、子键与值的逻辑分组，永久由磁盘上的一组文件支撑 |
| Amcache | 一个明确跟踪应用程序执行配置文件的配置单元，为分析人员提供已删除可执行文件的确切首次运行时间戳与 SHA-1 算法哈希 |
| ShimCache / AppCompatCache | 一个监控与旧版软件兼容性问题的操作系统组件。它完整记录绝对路径以及文件最后修改/执行的确切时间 |
| MRU | 最近使用（Most Recently Used）；一种在注册表中广泛使用的跟踪概念，按时间顺序识别用户交互过的确切文件、文件夹与应用程序 |

## 输出格式
```
取证分诊简报：事件 #899 - 勒索软件前兆活动
=====================================================================
目标端点：`FIN-WORKSTATION-02`
评估的工件：`Amcache.hve`、`NTUSER.DAT`、`SYSTEM`

描述：
在杀毒软件发出可疑告警后，对 `FIN-WORKSTATION-02` 启动了数字取证分诊。使用 KAPE 提取了该端点的主要注册表配置单元，并使用 Registry Explorer 进行离线解析。

对 `Amcache.hve` 的分析立即确认了一个已删除二进制文件的执行，其位于 `C:\Users\Public\svchost.exe`，执行时间为 `2024-03-24 07:12:44Z`。恢复的 SHA-1 哈希（`8A2B...`）直接对应 Cobalt Strike 可执行 Beacon 平台。

审查受感染用户账户的 `NTUSER.DAT` 配置单元，映射出横向移动活动；具体而言，Terminal Server Client 子键表明使用 `Admin` 账户成功完成远程桌面协议（RDP）认证，并在初始执行后恰好 18 分钟 pivoting 至域控制器（`10.0.0.5`）。

结论：
攻击者通过伪装 Payload 建立初始访问，绕过本地防护，并明确 pivoting 至核心基础设施。需要立即隔离域控制器并大规模重置密码。
```

## 🛡️ 修复与缓解策略
- **输入验证：** 对所有输入进行清洗与严格的类型检查。
- **最小权限：** 约束组件的执行边界。


## 📚 共享资源
> 关于适用于所有漏洞类别的跨领域方法论，请参阅：
> - [`_shared/references/elite-chaining-strategy.md`](../_shared/references/elite-chaining-strategy.md) — 漏洞利用链方法论与高赏金链式组合模式
> - [`_shared/references/elite-report-writing.md`](../_shared/references/elite-report-writing.md) — 面向 HackerOne 优化的报告写作、CWE 快速参考
> - [`_shared/references/real-world-bounties.md`](../_shared/references/real-world-bounties.md) — 按漏洞类别整理的已披露真实赏金案例

## 参考资料
- SANS Institute：[Windows Registry Forensics Cheat Sheet](https://www.sans.org/posters/windows-registry-forensics/)
- Eric Zimmerman 工具：[Registry Explorer/RECmd](https://ericzimmerman.github.io/#!index.md)
- Harlan Carvey：[Windows Registry Forensics Book](https://www.amazon.com/Windows-Registry-Forensics-Advanced-Digital/)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/incident-response/forensics/windows-registry-forensics/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
