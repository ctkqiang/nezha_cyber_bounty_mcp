---
name: windows-boundaries
title: Windows 安全边界
description: 当跨越 Windows 安全边界或逃逸沙箱时使用 —— 内核/用户态跨越（win32k/dxgkrnl UAF CVE-2025-24983）、BYOVD 内核 R/W、UAC/COM 提权、AppContainer/LPAC 与 Chromium-Mojo 沙箱逃逸（CVE-2025-2783）、PPL 绕过、RPC/ALPC 与命名管道模拟
platforms: [all]
severity_hint: 按实际影响评估
tags: [offensive-claude, windows-boundaries]
source: https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/windows-boundaries/SKILL.md
license: MIT
author: hypnguyen1209
---

# Windows 安全边界

## 何时启用

- 规划跨越 Windows 安全边界（完整性级别、AppContainer/LPAC、PPL，或内核/用户态分界线）的提权路径
- 沙箱逃逸研究：浏览器渲染进程（Chromium/Edge Mojo）、Office WebView、打包应用、AppContainer/LPAC broker
- 通过 win32k/dxgkrnl 漏洞或 BYOVD 获得内核读/写原语以到达 Ring 0
- 击败 PPL 以 dump LSASS 或篡改 EDR 自我保护
- 从 `SeImpersonate` 服务账号通过 RPC/ALPC/命名管道滥用提升到 SYSTEM
- 通过自动提权 COM 或注册表劫持实现 UAC 绕过（Medium → High）

## 边界栈（高 → 低）：VTL1（安全内核/Cred Guard）> Ring 0（ntoskrnl/win32k/驱动）> Ring 3：System > High > Medium > Low > AppContainer/LPAC。PPL 是一道正交的墙，即使对 SYSTEM 也守护 LSASS/EDR。

## 技术映射

| 技术 | ATT&CK | CWE | 参考 | 脚本 |
|-----------|--------|-----|-----------|--------|
| win32k / dxgkrnl UAF → 内核 R/W → 窃取 token | T1068 | CWE-416 | references/kernel-user-boundary.md | scripts/ioctl_fuzzer.py |
| 驱动 IOCTL 滥用（METHOD_NEITHER 任意 R/W） | T1068 | CWE-781 | references/kernel-user-boundary.md | scripts/ioctl_fuzzer.py |
| BYOVD 加载 + MSR/LSTAR 或物理内存 R/W → SYSTEM | T1068, T1543.003 | CWE-1188 | references/byovd-kernel-rw.md | scripts/byovd_kernel_rw.c |
| BYOVD 杀 EDR（回调置空） | T1562.001, T1014 | CWE-1188 | references/byovd-kernel-rw.md | scripts/byovd_kernel_rw.c |
| UAC 绕过 —— ICMLuaUtil 提权 COM moniker | T1548.002 | CWE-269 | references/integrity-uac-com.md | scripts/uac_com_elevate.cpp |
| UAC 绕过 —— fodhelper HKCU 注册表劫持 | T1548.002, T1112 | CWE-269 | references/integrity-uac-com.md | scripts/uac_com_elevate.cpp |
| AppContainer/LPAC broker 滥用 / 能力过度授予 | T1211 | CWE-668 | references/sandbox-appcontainer-escape.md | scripts/sandbox_escape_probe.py |
| Chromium/Edge Mojo IPC 沙箱逃逸 | T1211 | CWE-501 | references/sandbox-appcontainer-escape.md | scripts/sandbox_escape_probe.py |
| 命名对象 / 符号链接抢占 | T1211 | CWE-59 | references/sandbox-appcontainer-escape.md | scripts/sandbox_escape_probe.py |
| PPL 绕过 —— BYOVDLL（将旧签名 DLL 载入 PPL） | T1003.001, T1211 | CWE-426 | references/ppl-protected-process.md | scripts/ppl_byovdll.c |
| PPL 绕过 —— live-dump / WER / 清除 Protection | T1003.001, T1562.001 | CWE-269 | references/ppl-protected-process.md | scripts/byovd_kernel_rw.c |
| RPC 服务端伪装 / 端点抢占（PhantomRPC） | T1559, T1134.001 | CWE-287 | references/rpc-alpc-boundary.md | scripts/named_pipe_impersonate.c |
| 命名管道客户端模拟（Potato 家族） | T1134.002, T1134.001 | CWE-294 | references/rpc-alpc-boundary.md | scripts/named_pipe_impersonate.c |
| 主机边界态势枚举 | T1082 | CWE-693 | （全部） | scripts/enum_boundaries.ps1 |

## 快速开始

```cmd
:: 0. 绘制主机的边界态势 -> 选择合适的原语
powershell -ep bypass -File scripts/enum_boundaries.ps1
::    报告：完整性级别、AppContainer、SeImpersonate/SeDebug、HVCI、驱动黑名单、
::    LSASS RunAsPPL、从用户可写路径加载的驱动、命名管道数量。

:: 1. 从沙箱（渲染进程/打包应用）出发：对逃逸向量排序
python scripts/sandbox_escape_probe.py

:: 2. Medium -> High：UAC 绕过（通过 COM moniker 不落地文件）
uac_com_elevate.exe com "C:\Windows\System32\cmd.exe /c whoami /groups > C:\poc.txt"

:: 3. 存在 SeImpersonate -> 通过 PhantomRPC 端点抢占获得 SYSTEM
whoami /priv | findstr SeImpersonate
named_pipe_impersonate.exe \\.\pipe\W32TIME "C:\Windows\System32\cmd.exe"
w32tm /resync                          :: 触发 SYSTEM 客户端连接

:: 4. 需要 Ring 0：映射驱动的 IOCTL，然后用 BYOVD 内核 R/W -> 窃取 token
python scripts/ioctl_fuzzer.py --device RTCore64 --map
byovd_kernel_rw.exe C:\test\driver.sys token

:: 5. 在 PPL 保护下不使用驱动 dump LSASS（BYOVDLL / CNG KSP）
ppl_byovdll.exe register C:\stage\vuln_ncryptprov.dll GhostKsp
ppl_byovdll.exe trigger  GhostKsp
```

## OPSEC 与检测（摘要）

| 技术 | 遥测 / IOC | 检测（Sigma / EDR） | OPSEC 备注 |
|-----------|-----------------|--------------------------|------------|
| win32k/dxgkrnl 利用 | Bugcheck EID 1001 引用 win32k/dxgkrnl；进程 token 翻转为 S-1-5-18 且无服务谱系 | Sigma 针对 bugcheck + token 异常；ETW Microsoft-Windows-Win32k | 优先数据型 token 复制，而非与 CFG/CET 对抗的控制流劫持；竞态失手 = 响亮的 bugcheck |
| BYOVD | Sysmon EID 6 从用户可写路径加载驱动；7045/4697 内核服务；EDR 遥测沉默 | Sigma 针对异常驱动路径 + 已知恶意哈希（loldrivers.io）；驱动加载时间窗口 | 使用未被列入黑名单/兼容 HVCI 的驱动；恢复 LSTAR/回调；DeleteService + 删除 .sys |
| UAC 绕过（COM/fodhelper） | Sysmon EID 13 写入 HKCU ms-settings\Shell\Open\command；dllhost /Processid:{3E5FC7F9..} 拉起 shell | Elastic/ManageEngine 的 ICMLuaUtil + fodhelper 规则 | 轮换到较不知名的 AutoElevate CLSID；不要从 dllhost 拉起 cmd；清理 HKCU 树 |
| 沙箱逃逸 | 渲染/GPU 进程拉起 cmd/powershell/rundll32；Mojo 句柄传输异常 | Sigma 针对浏览器子进程；补丁态势告警（Edge<134.0.3124.93） | 逃逸后保持进程内（IPC 层是 EDR 盲区）；符号链接抢占在 2017 年后基本失效 |
| PPL 绕过 | lsass 中加载了旧版 keyiso/ncryptprov（EID 7）；EID 10 读取 lsass；写入 Cryptography\Providers；live-dump | Sigma 针对 DLL 版本不匹配 + 对 lsass 的 GrantedAccess | 无驱动方式（BYOVDLL/WER/live-dump）可避免 BYOVD 噪声；恢复 Protection 字节；混淆 dump |
| RPC/ALPC 模拟 | 4624 登录类型 9（Advapi）；服务账号父进程派生 SYSTEM 子进程；RPC_S_SERVER_UNAVAILABLE（EID 1） | Elastic 命名管道模拟规则；ETW RPC + 高模拟级别 | PhantomRPC 端点抢占可混入管理员触发器（w32tm/gpupdate）；RevertToSelf + 关闭管道 |

## 深度分析

- **references/kernel-user-boundary.md** —— 通过 win32k/dxgkrnl UAF 从 Ring 3→Ring 0（CVE-2025-24983、CVE-2025-62573、CVE-2025-55224、CVE-2025-62221、CVE-2026-26132）、驱动 IOCTL 攻击面、内核 R/W → EPROCESS token 窃取 / 清除 Protection / PreviousMode、现代无 PTE 自映射约束、KDP/HVCI 考量。
- **references/byovd-kernel-rw.md** —— 自带易受攻击驱动（Bring-Your-Own-Vulnerable-Driver）：加载签名驱动、MSR-LSTAR 与物理内存原语（CVE-2025-8061）、EDRKillShifter / Qilin 驱动轮换、2025-2026 驱动+CVE 目录、黑名单/HVCI 绕过、驱动加载检测。
- **references/integrity-uac-com.md** —— 完整性模型、appinfo/autoElevate 内部机制、fodhelper（UACME 33）+ ICMLuaUtil/CMSTPLUA（UACME 41）、2025 年 IEditionUpgradeManager 绕过、发现新的 AutoElevate COM 类、T1548.002 在野活动。
- **references/sandbox-appcontainer-escape.md** —— AppContainer/LPAC 模型 + 能力、broker 滥用（WinRT XmlDocument）、Chromium/Edge Mojo 逃逸（CVE-2025-2783 ForumTroll、CVE-2025-4609 ipcz）、符号链接/RtlIsSandboxToken 缓解、三漏洞渲染进程链。
- **references/ppl-protected-process.md** —— PS_PROTECTION/签名者级别、BYOVDLL“Ghost in the PPL”（CVE-2023-28229/36906、BCryptRegisterProvider）、NtSystemDebugControl live-dump（Win11 23H2）、WER dump、内核清除 Protection、PPLBlade、Credential Guard 硬性阻断。
- **references/rpc-alpc-boundary.md** —— 命名管道客户端模拟原语、ALPC SQoS/RequiredServerSid、PhantomRPC 服务端伪装/端点抢占（2026，未修复）、Potato 家族（PrintSpoofer/GodPotato/SigmaPotato）、WER ALPC LPE、NtObjectManager 枚举。

---

> 来源：[offensive-claude](https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/windows-boundaries/SKILL.md)
> 作者：hypnguyen1209；许可证：MIT
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
> 上游 references/scripts 未随本技能导入；需要时请查看 source 中的同目录文件。
