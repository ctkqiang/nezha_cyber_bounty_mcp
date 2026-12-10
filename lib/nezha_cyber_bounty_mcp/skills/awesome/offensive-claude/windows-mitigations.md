---
name: windows-mitigations-bypass
title: Windows 缓解机制与绕过
description: 在绕过 Windows 漏洞利用/平台缓解机制时使用——ASLR/DEP/CFG/XFG/CET、ACG/CIG、WDAC/App Control、ASR/AMSI/ETW、PPL/LSA Protection、BYOVD/VBS/HVCI
platforms: [all]
severity_hint: 按实际影响评估
tags: [offensive-claude, windows-mitigations]
source: https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/windows-mitigations/SKILL.md
license: MIT
author: hypnguyen1209
---

# Windows 缓解机制与绕过

同时击败**漏洞利用缓解机制**（ASLR/DEP/CFG/XFG/CET/ACG）与**平台安全控制**
（WDAC、ASR、AMSI/ETW、PPL/LSA Protection、VBS/HVCI）。每种技术都配有检测 +
OPSEC，因此它也可兼作防御加固指南。假定已获得授权开展项目。

## 何时启用

- 在将漏洞武器化之前，对目标的缓解机制格局进行指纹识别
- 设计必须在一条链中同时击败 ASLR + DEP + CFG/CET 的内存破坏利用
- 绕应用程序控制（WDAC / App Control for Business）以运行未签名代码
- 在后渗透之前禁用或致盲遥测（ASR、AMSI、ETW）
- 转储受 PPL/LSA 保护的进程（LSASS）或杀死受 PPL 保护的 EDR
- 根据 VBS/HVCI 状态，在纯用户态方案与 BYOVD/内核方案之间做选择

## 技术映射表

| 技术 | ATT&CK | CWE | 参考 | 脚本 |
|-----------|--------|-----|-----------|--------|
| ASLR/HEASLR 绕过（信息泄漏、部分覆写、非 ASLR 模块） | T1211 | CWE-330 | references/memory-safety-mitigations.md | scripts/find_nonaslr_modules.py |
| DEP/NX 绕过（ROP→VirtualProtect、ret2libc） | T1211 | CWE-119 | references/memory-safety-mitigations.md | scripts/cfg_dispatch_gadget_finder.py |
| CFG/XFG 绕过（合法目标 dispatch gadget、类型哈希碰撞） | T1211 | CWE-1240 | references/memory-safety-mitigations.md | scripts/cfg_dispatch_gadget_finder.py |
| CET 影子栈 / IBT 规避（非 CET 进程、JOP、异常展开） | T1211 | CWE-1419 | references/memory-safety-mitigations.md | scripts/Get-ProcessMitigationMap.ps1 |
| ACG/CIG 绕过（已签名代码复用、JIT 豁免、跨进程） | T1211, T1055 | CWE-94 | references/acg-cig-dynamic-code.md | scripts/Get-ProcessMitigationMap.ps1 |
| WDAC / App Control 绕过（LOLBin、已签名的 Electron/V8、侧加载） | T1218 | CWE-693 | references/wdac-app-control-bypass.md | scripts/mitigation_recon.ps1 |
| ASR 规则绕过（排除路径/进程镂空、COM、系统调用） | T1562.001 | CWE-693 | references/asr-amsi-etw-blinding.md | scripts/extract_asr_exclusions.py |
| AMSI 绕过（amsiInitFailed、AmsiScanBuffer 补丁、硬件断点） | T1562.001 | CWE-693 | references/asr-amsi-etw-blinding.md | scripts/mitigation_recon.ps1 |
| ETW 致盲（EtwEventWrite 补丁、禁用 provider、NtTraceControl） | T1562.006 | CWE-778 | references/asr-amsi-etw-blinding.md | scripts/mitigation_recon.ps1 |
| PPL / LSA Protection 绕过（PPLmedic 用户态链、BYOVD） | T1003.001, T1562.001 | CWE-269 | references/ppl-lsa-protection.md | scripts/Get-ProcessMitigationMap.ps1 |
| BYOVD 内核读写（未被拦截的驱动、EPROCESS.Protection 擦除） | T1068, T1562.001 | CWE-822 | references/byovd-vbs-hvci.md | scripts/check_driver_blocklist.py |
| VBS/HVCI/Credential Guard 规避（黑名单规避、纯数据攻击） | T1068, T1562.001 | CWE-693 | references/byovd-vbs-hvci.md | scripts/check_driver_blocklist.py |

## 快速开始

```powershell
# 1. 指纹识别系统 + 每进程缓解措施、AMSI/ETW/ASR/WDAC/VBS 状态
powershell -ep bypass -f scripts/mitigation_recon.ps1 -OutJson recon.json
powershell -ep bypass -f scripts/Get-ProcessMitigationMap.ps1   # 对薄弱进程排序

# 2. 若目标是内存破坏类：定位非 ASLR 模块 + CFG 有效的 dispatch gadget
python scripts/find_nonaslr_modules.py C:\Target\*.dll
python scripts/cfg_dispatch_gadget_finder.py target.dll        # CFG/CET 下的 ROP/JOP

# 3. 若应用程序控制（WDAC）阻止执行：选择一个已签名的绕过载体
#    MSBuild 内联 C#、已签名的旧版 Teams（Electron），或已签名的 Node .node 模块

# 4. 在后渗透前致盲遥测（谨慎使用——打补丁本身就是 IOC）
#    AMSI：patch AmsiScanBuffer / amsiInitFailed   ETW：patch EtwEventWrite

# 5. 针对 PPL/LSA 的凭据访问：用户态 PPLmedic 链（无需驱动）或 BYOVD
python scripts/extract_asr_exclusions.py                         # 查找被 ASR 排除的路径
python scripts/check_driver_blocklist.py mydriver.sys           # 该驱动是否在黑名单中/对 HVCI 安全？
```

## OPSEC 与检测（摘要）

| 技术 | 遥测 / IOC | 检测（Sigma / EDR） | OPSEC 说明 |
|-----------|-----------------|--------------------------|------------|
| ROP/JOP 利用 | 崩溃转储、WER、#CP/#PF 异常、RWX 分配 | EDR 对 VirtualProtect/VirtualAlloc 的栈回溯；CFG/CET #CP 遥测 | 优先纯数据攻击；复用已签名 gadget；避免 RWX |
| WDAC LOLBin | 4688 事件中父进程为 MSBuild/mshta，子进程属于 office/explorer | Sigma proc_creation_win_lolbin_*；CodeIntegrity 3076/3077 审计 | 使用 Microsoft 签名的 Electron/V8——看起来像正常应用 |
| AMSI 补丁 | amsi.dll 中的 RWX、AMSI 扫描缺口 | AMSI 绕过检测、amsi.dll .text 内存扫描 | 间接系统调用；恢复字节；HWBP 避免字节修改 |
| ETW 补丁 | EtwEventWrite 首字节 = 0xC3/0xCC | ETW-TI 传感器；对 ntdll EtwEventWrite 的完整性扫描 | 使用后恢复；或只禁用 provider 而非整个 API |
| PPL LSASS 转储 | 以 VM_READ 打开 lsass 句柄、调用 MiniDump、4656/4663 | Sysmon 10 GrantedAccess 0x1010/0x1410；Defender ASR 9e6c... | 用户态 PPLmedic 避免驱动 IOC；按 ASR 排除项重命名 |
| BYOVD | Sysmon 6 驱动加载、服务创建注册表项、非微软签名驱动 | Sysmon EID6 + 注册表 EID13；MDE LOLDrivers 哈希狩猎；黑名单 | 选择不在 MS 黑名单/LOLDrivers 中的驱动；HVCI 仍可能拦截 |
| VBS/HVCI 关闭 | bcdedit hypervisorlaunchtype off、DeviceGuard 注册表写入 | DeviceGuard 上的注册表 EID13；启动配置变更事件 | 需要管理员+重启——动静大；改用纯数据攻击 |

## 深入阅读

- **references/memory-safety-mitigations.md** —— ASLR/HEASLR、DEP/NX、CFG/XFG、Intel CET 影子栈 + IBT、SEHOP：它们在 Win11 24H2 上如何工作，以及具体的绕过链（信息泄漏 → dispatch gadget → VirtualProtect）。
- **references/acg-cig-dynamic-code.md** —— Arbitrary Code Guard、Code Integrity Guard、Dynamic Code 策略：仅已签名代码复用、JIT/浏览器豁免、跨进程转向、SEC_IMAGE 节滥用。
- **references/wdac-app-control-bypass.md** —— WDAC / App Control for Business：推荐阻止规则中的 LOLBins、已签名 Electron（Loki C2）+ 已签名 Node `.node`/V8 利用、DLL 侧加载、允许列表的现实检验。
- **references/asr-amsi-etw-blinding.md** —— ASR 规则绕过（全局排除滥用、进程镂空进入受信任映像）、AMSI 绕过变体、ETW 致盲（完全打补丁 vs 选择性禁用 provider）。
- **references/ppl-lsa-protection.md** —— PPL 级别与 LSA Protection（RunAsPPL）、用户态 PPLmedic 利用链、PPLBlade/nanodump 转储、Credential Guard 的现实、BYOVD 杀 PPL。
- **references/byovd-vbs-hvci.md** —— BYOVD 内核读写原语构建、Microsoft 驱动黑名单 + LOLDrivers + HVCI/Secure Boot 规避（Silver Fox amsdk.sys 案例）、VBS/Credential Guard 限制、内核影子栈。

---

> 来源：[offensive-claude](https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/windows-mitigations/SKILL.md)
> 作者：hypnguyen1209；许可证：MIT
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
> 上游 references/scripts 未随本技能导入；需要时请查看 source 中的同目录文件。
