---
name: volatility-memory-forensics
title: Volatility 内存取证（RAM 分析）
description: 分析完整的 RAM 捕获（内存转储），提取取证痕迹、检测隐蔽恶意软件、恢复注入的 shellcode，并识别可绕过传统磁盘杀毒扫描的 rootkit。在事件响应与高级威胁狩猎项目中，使用本技能确定受陷系统在特定时间点上正在运行什么。
platforms: [all]
severity_hint: 按实际影响评估（原难度：advanced）
tags: [volatility, memory-forensics, incident-response, malware-analysis, rootkit, process-injection, ram-dump]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/forensics-ir/memory-analysis/volatility-memory-forensics/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# Volatility 内存取证（RAM 分析）

## 使用场景
- 在关键事件之后，机器已被隔离，并在关机前获取了 RAM 转储（`.dmp`、`.raw`、`.vmem`）。
- 当搜寻无文件恶意软件（Fileless Malware）、高级持续性威胁（APT）或内存内执行（例如 Cobalt Strike Beacon、Meterpreter）时。
- 用于恢复曾存放于 RAM 且从未写入磁盘的解密密码、注册表键或历史命令行。
- 当分析疑似藏匿内核级 Rootkit 的系统时。


## 前置条件
- 从受陷系统获取的内存转储或取证镜像
- 已安装 Volatility 2/3 框架及相应操作系统 profile
- 为满足法律可采性而维护的证据链（chain of custody）文档
- 理解目标操作系统的内存管理与进程架构

## 工作流程

### 阶段 1：环境搭建与 Profile 识别

```bash
# 概念：Volatility 3（Python 3）不需要像 Volatility 2 那样的 "profiles"，
# 它会根据操作系统内核结构自动下载符号表。

# 确保 Volatility 3 已更新
python3 vol.py -h

# 1. 识别内存转储的操作系统与架构
python3 vol.py -f suspicious_machine.raw windows.info

# 输出将确认是 Windows 10、Windows 7、Linux 等，并列出
# 深度分析所需的关键内核指针（KDBG、PsActiveProcessHead）。
```

### 阶段 2：进程枚举与异常狩猎

```bash
# 概念：我们需要查看哪些程序在运行。恶意软件常常
# 伪装成合法的 Windows 进程（例如 svchost.exe），或完全隐藏。

# 1. 列出所有活动进程（相当于任务管理器）
python3 vol.py -f suspicious_machine.raw windows.pslist

# 2. 发现隐藏进程（Rootkit 从活动进程链表中摘除自身）
# 对比 pslist（标准链表）与 psscan（在内存中雕取进程头）。
# 如果某个进程出现在 psscan 中但不在 pslist 中 -> 它是隐藏的 / 恶意的。
python3 vol.py -f suspicious_machine.raw windows.psscan

# 3. 查看进程树（父子关系）
# 异常：`explorer.exe` 派生 `cmd.exe` 是正常的。
# `services.exe` 或 `spoolsv.exe` 派生 `cmd.exe` 则高度可疑。
# `svchost.exe` 由 `services.exe` 之外的任何进程派生都是恶意的。
python3 vol.py -f suspicious_machine.raw windows.pstree

# 4. 查看传递给运行中进程的详细命令行参数
# 例如，发现 `powershell -enc JABzAD0ATgBlAHcALQBPAGIAagBl...`
python3 vol.py -f suspicious_machine.raw windows.cmdline
```

### 阶段 3：恶意注入检测

```bash
# 概念：高级恶意软件会将自身注入合法进程（Process Hollowing、
# DLL 注入）以躲避防御方的审视。

# 1. Malfind（Malware Find）
# 扫描内存以查找注入代码（具体而言，是包含可执行代码、且
# 在磁盘上没有对应物理文件支撑的内存段）。
# 对发现 Cobalt Strike beacon 与 shellcode 至关重要！
python3 vol.py -f suspicious_machine.raw windows.malfind

# 警告：Malfind 会产生误报（.NET 或浏览器等 JIT 编译器）。
# 审阅十六进制转储输出：寻找注入段开头的 "MZ" 头（4D 5A）。

# 2. 转储可疑的注入内存段以供逆向分析
python3 vol.py -f suspicious_machine.raw windows.malfind --dump --pid 4452
# 生成的文件（process.4452.0xXYZ.dmp）可载入 IDA Pro 或 Ghidra。
```

### 阶段 4：网络痕迹恢复

```bash
# 概念：当前与已终止的网络连接可揭示命令与控制（C2）IP。

# 1. 获取活动与已终止的 TCP/UDP 连接
python3 vol.py -f suspicious_machine.raw windows.netstat

# 将阶段 2/3 中发现的可疑进程 PID 与其活动网络连接进行比对。
# 例如：如果 `notepad.exe`（PID 1234）与某个俄罗斯 IP 的 443 端口存在已建立连接，则可确定其已被攻陷。

# 2. 检查历史 DNS 缓存内存（需要自定义插件或 Vol2）
# 常能揭示机器在转储发生前不久查询过的域名。
```

### 阶段 5：凭据提取（内存中的 Mimikatz）

```bash
# 概念：密码与 NTLM 哈希会临时存储在 LSASS.exe 进程内存中。

# 1. 从注册表转储缓存密码（RAM 中的 SAM 与 SYSTEM 配置单元）
python3 vol.py -f suspicious_machine.raw windows.hashdump

# 2. 直接从 LSASS 转储明文密码与 Kerberos 票据（mimikatz 封装）
python3 vol.py -f suspicious_machine.raw windows.lsadump.lsa
```

### 阶段 6：深度取证痕迹

```bash
# 1. 从 RAM 提取完整的 Master File Table（MFT）以重建文件系统
python3 vol.py -f suspicious_machine.raw windows.mftscan

# 2. 查看可疑进程加载的 DLL（寻找无磁盘支撑的恶意 DLL）
python3 vol.py -f suspicious_machine.raw windows.dlllist --pid 4452

# 3. YARA 扫描
# 扫描整个内存转储以查找特定恶意软件特征
python3 vol.py -f suspicious_machine.raw windows.vadyarascan --yara-file lokibot.yara
```

## 🔵 蓝队检测与防御
- 内存分析主要是一种事后工具。不过，防御方依赖端点检测与响应（EDR）平台执行微型、实时的 "malfind" 检查（监控带 `PAGE_EXECUTE_READWRITE` 权限的 `VirtualAlloc` 调用）。
- **Credential Guard**：Windows 10/11 企业版功能，利用基于虚拟化的安全（VBS）隔离 LSASS 进程，可完全挫败阶段 5 的提取技术。

## 关键概念
| 概念 | 描述 |
|---------|-------------|
| RAM / 内存转储 | 某一瞬间计算机物理 RAM 的完整、逐字节快照 |
| Process Hollowing | 一种恶意软件技术：启动一个合法进程，将其暂停、清空，并替换为恶意代码 |
| VAD | Virtual Address Descriptor；Windows 用于跟踪分配给进程的内存的存储结构 |
| 无文件恶意软件 | 完全在内存（RAM）中运行、不在硬盘上留下永久可执行文件的恶意软件 |

## 输出格式
```
事件响应内存取证报告
=========================================
资产 ID：WIN-ACCTG-04
获取日期：2024-X-X
分析引擎：Volatility 3

执行摘要：
对所提供的内存转储的分析确认，该主机通过无文件恶意软件（疑似 Cobalt Strike Beacon）被攻陷。

关键发现：
1. 异常进程：进程 `spoolsv.exe`（PID 3342）的父进程不是 `services.exe`，违反了 Windows 核心架构。父进程被识别为 `powershell.exe`，该进程在转储之前已终止。
2. 代码注入：`windows.malfind` 插件在 PID 3342 内地址 `0x60000` 处发现了一个隐藏的可执行内存页（`PAGE_EXECUTE_READWRITE`）。该段以 `MZ` 头（Portable Executable）开头，且在磁盘上没有对应文件。
3. 网络流量：`windows.netstat` 确认 PID 3342 持有一条到 `192.168.x.x:443` 的已建立 HTTPS 连接。
4. 凭据窃取：另一项发现是，`windows.hashdump` 成功提取了 5 个标准用户的 NTLM 哈希，表明存在横向移动风险。

取证处置：
地址 `0x60000` 处的注入 shellcode 已转储到文件（`pid.3342.dmp`），并提交给逆向工程团队以提取 C2 配置。
```

## 🛡️ 修复与缓解策略
- **输入校验：** 清洗并严格对所有输入进行类型检查。
- **最小权限：** 约束组件的执行边界。


## 📚 共享资源
> 关于适用于所有漏洞类别的跨领域方法论，请参阅：
> - [`_shared/references/elite-chaining-strategy.md`](../_shared/references/elite-chaining-strategy.md) — 漏洞利用链方法论与高赏金链式组合模式
> - [`_shared/references/elite-report-writing.md`](../_shared/references/elite-report-writing.md) — 面向 HackerOne 优化的报告写作、CWE 快速参考
> - [`_shared/references/real-world-bounties.md`](../_shared/references/real-world-bounties.md) — 按漏洞类别整理的已披露真实赏金案例

## 参考资料
- Volatility Foundation：[Volatility 3 文档](https://github.com/volatilityfoundation/volatility3)
- SANS FOR508：[高级事件响应、威胁狩猎与数字取证](https://www.sans.org/cyber-security-courses/advanced-incident-response-threat-hunting-training/)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/forensics-ir/memory-analysis/volatility-memory-forensics/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
