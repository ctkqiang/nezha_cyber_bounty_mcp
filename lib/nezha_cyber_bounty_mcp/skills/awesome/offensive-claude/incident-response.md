---
name: incident-response
title: 事件响应与数字取证
description: 在响应或取证调查安全事件时使用——分类采集（Velociraptor/KAPE）、Volatility 3 内存取证、Chainsaw/Hayabusa EVTX 时间线、反取证检测、云 IR、勒索软件/ESXi 响应
platforms: [all]
severity_hint: 按实际影响评估
tags: [offensive-claude, incident-response]
source: https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/incident-response/SKILL.md
license: MIT
author: hypnguyen1209
---

# 事件响应与数字取证

## 何时启用

- 正在发生安全事件：分类、界定范围、证据采集、遏制、根除
- 内存取证——进程注入、rootkit（含 eBPF）、凭据窃取、网络痕迹
- Windows 事件日志 / 痕迹时间线与超级时间线重建
- 反取证检测——时间戳篡改、日志清除、安全删除、VSS 恢复
- 云事件响应——AWS/Azure/GCP 身份平面攻击与取证采集
- 勒索软件 / 敲诈响应——hypervisor（ESXi）加密、备份破坏、短驻留入侵
- 核实被用作攻击者持久化的可疑 DFIR 工具（Velociraptor CVE-2025-6264）
- 仓库失陷复盘——被投毒的公开仓库 / 强制推送的恶意提交 / 被删除的 PR（通过悬空提交 + GH Archive + Wayback + Events API 恢复；见 `references/repo-compromise-forensics.md`）

## 技术地图

| 技术 | ATT&CK | CWE | 参考 | 脚本 |
|-----------|--------|-----|-----------|--------|
| 易失性顺序的在线分类（Velociraptor/KAPE/UAC/CatScale） | T1074 | CWE-778 | references/triage-collection.md | scripts/triage_collector.py |
| 离线采集器构建 + RAM 采集（winpmem/LiME/AVML） | T1074 | CWE-778 | references/triage-collection.md | scripts/triage_collector.py |
| 可疑工具核实（Velociraptor CVE-2025-6264） | T1219 | CWE-269 | references/triage-collection.md | scripts/triage_collector.py |
| Volatility 3 进程/注入分析（malfind、hollow） | T1055 | CWE-noinfo | references/memory-forensics.md | scripts/vol3_triage.py |
| 从内存提取凭据（LSASS、hive） | T1003.001 | CWE-522 | references/memory-forensics.md | scripts/vol3_triage.py |
| 内核 + eBPF rootkit 检测（LinkPro、linux.ebpf） | T1014 | CWE-269 | references/memory-forensics.md | scripts/ebpf_rootkit_hunt.sh |
| EVTX Sigma 狩猎与快速时间线（Chainsaw/Hayabusa） | T1070.001 | CWE-778 | references/windows-evtx-timeline.md | scripts/evtx_hunt.sh |
| 超级时间线（plaso）+ Timesketch 关联 | T1070 | CWE-778 | references/windows-evtx-timeline.md | scripts/evtx_hunt.sh |
| 时间戳篡改检测（$SI 与 $FN、USN FILE_CREATE） | T1070.006 | CWE-noinfo | references/anti-forensics-detection.md | scripts/timestomp_detect.py |
| 日志/journal 清除与 VSS 恢复 | T1070.001, T1490 | CWE-778 | references/anti-forensics-detection.md | scripts/timestomp_detect.py |
| 云 IR——IMDSv2/SSRF 凭据窃取、CloudTrail/GuardDuty | T1552.005, T1078.004 | CWE-918 | references/cloud-ir.md | scripts/cloud_ir_collect.py |
| Entra ID / 令牌窃取、身份平面遏制 | T1528, T1078.004 | CWE-287 | references/cloud-ir.md | scripts/cloud_ir_collect.py |
| 勒索软件快速分类（Windows/Linux） | T1486, T1490, T1485 | CWE-noinfo | references/ransomware-esxi-ir.md | scripts/ransomware_triage.ps1 |
| ESXi / hypervisor 勒索响应（UNC3944） | T1486 | CWE-noinfo | references/ransomware-esxi-ir.md | scripts/ransomware_triage.ps1 |

## 快速开始

```bash
# 0. 保持易失性顺序——先 RAM 后磁盘，绝不要先重启在线主机。
#    Windows RAM:  winpmem_mini_x64.exe mem.raw        Linux RAM: AVML  ./avml mem.lime
# 1. 全网 / 端点分类（任选其一）：
python3 scripts/triage_collector.py --os auto --out /evidence --velociraptor-collector
#    核实主机上已有的 Velociraptor 不是攻击者持久化（CVE-2025-6264）：
python3 scripts/triage_collector.py --check-velociraptor   # 标记 <0.73.5 / 未知服务

# 2. 内存取证（Windows 或 Linux 转储）：
python3 scripts/vol3_triage.py -f /evidence/mem.raw --os windows --hunt-injection --dump-suspect
bash   scripts/ebpf_rootkit_hunt.sh   # Linux 在线/IR eBPF rootkit 狩猎（感知 LinkPro）

# 3. Windows 事件日志快速时间线 + Sigma 狩猎：
bash scripts/evtx_hunt.sh -d /evidence/C/Windows/System32/winevt/Logs -o /evidence/timeline

# 4. 反取证：从 $MFT + $J 检测时间戳篡改 / USN 篡改：
python3 scripts/timestomp_detect.py --mft /evidence/mft.csv --usn /evidence/usn.csv

# 5. 云失陷（身份平面优先）：
python3 scripts/cloud_ir_collect.py aws --collect-cloudtrail --contain-key AKIA... --enforce-imdsv2

# 6. Windows 主机上的勒索软件（快速界定范围，在根除之前完成）：
powershell -ep bypass -File scripts/ransomware_triage.ps1 -OutDir C:\IR
```

## OPSEC 与检测（摘要）

> IR 是防御性的；下文“OPSEC”= 保持证据可采信、避免惊动可能在监控的攻击者的处置规则（UNC3944 会实时加入 IR 桥接会议）。

| 技术 | 遥测 / IOC | 检测（Sigma / EDR） | OPSEC / 证据说明 |
|-----------|-----------------|--------------------------|------------------------|
| 在线分类 | 采集器新建服务/计划任务；向证据路径写入大文件 | 为预期的 DFIR 工具建立基线；对未签名的采集器告警 | 先采集 RAM；绝不把证据写入可疑卷；对所有内容做哈希 |
| Velociraptor 滥用 | velociraptor.exe svc <0.73.5；来自 Azure Blob 的 MSI；隔离后重新启动 | Sigma：异常的 Velociraptor 服务安装；CVE-2025-6264 UpdateConfig | 把意料之外的 Velociraptor 当作持久化，而不是你的工具 |
| 内存注入 | 非文件支撑的 RX/RWX 私有 VAD（malfind）；被重新指定父进程的 svchost | Vol3 malfind/hollowprocesses；EDR 检测无文件支撑的执行 | 记录插件+偏移的来源；保持原始转储只读 |
| eBPF rootkit | bpf_override_return；getdents/sys_bpf 钩子；XDP 魔法包（win=54321）；/etc/ld.so.preload | linux.ebpf 对比基线；ss(netlink) 与 /proc/net 差异；YARA MAL_LinkPro_* | 主机上的 bpftool/ps/ss 会说谎——带外采集 RAM（hypervisor/LiME 只读） |
| EVTX 清除 | 1102（Security 已清除）、104（System 已清除）、EventRecordID 出现断层 | Chainsaw/Hayabusa Sigma；对 1102/104 告警 | 从 VSS/磁盘镜像提取 EVTX，而不是被篡改的在线日志 |
| 时间戳篡改 | $SI ≠ $FN 创建时间；亚秒位为零；USN FILE_CREATE 不匹配 | timestomp_detect.py；MFTECmd 对比 Created0x10 与 Created0x30 | $FN 更难伪造——以它 + USN/$LogFile 作为事实锚点 |
| 云凭据窃取 | InstanceCredentialExfiltration.OutsideAWS；不可能旅行登录；CloudTrail StopLogging | GuardDuty 发现；Sentinel KQL 风险登录 | 在修复之前快照+不可变导出；日志发往攻击者无法触及的 SIEM |
| 勒索软件/ESXi | 大量文件改名/扩展名变化；vCenter/ESXi SSH 开启；批量 vim-cmd 虚拟机关机 | SIEM：单一主机发起的高频 VM 关机；vpxuser 异常 | 在尝试解密之前先镜像；保留勒索信 + 样本；假定通信已被监控 |

## 深入阅读

- **references/triage-collection.md** — 易失性顺序、RAM 采集（winpmem/AVML/LiME）、Velociraptor 0.75 离线采集器与狩猎、KAPE 目标、面向 Unix/ESXi 的 UAC/CatScale、可疑工具核实（含 Velociraptor CVE-2025-6264）。
- **references/memory-forensics.md** — Volatility 3 符号表工作流、Windows 注入/凭据/rootkit 插件、Linux pslist/check_syscall/hidden_modules、eBPF rootkit 检测（LinkPro、linux.ebpf、bpf_override_return）、转储提取。
- **references/windows-evtx-timeline.md** — Chainsaw v2 与 Hayabusa v3 Sigma 狩猎、关键事件 ID、EvtxECmd/Eric Zimmerman 解析器、plaso 超级时间线、Timesketch + Dissect/Acquire 企业级扩展。
- **references/anti-forensics-detection.md** — 时间戳篡改（$SI/$FN + USN 交叉验证）、日志/journal 清除（1102/104、$LogFile 断层）、安全删除痕迹、VSS 恢复、$MFT/$J/$LogFile QuadLink 关联。
- **references/cloud-ir.md** — NIST SP 800-61r3 / SP 800-201、AWS CloudTrail/GuardDuty/IMDSv2-SSRF、Azure Entra ID 令牌窃取与 KQL、GCP 审计日志、身份平面遏制、自动化证据保全。
- **references/ransomware-esxi-ir.md** — 勒索软件快速分类与决策流程、Scattered Spider/UNC3944 ESXi 就地取材链、备份破坏、跨平台构建器（LockBit 5.0/DragonForce）、遏制与谈判卫生。
- **references/repo-compromise-forensics.md** — 基于四个相互独立、攻击者无法控制来源的公开仓库投毒复盘：悬空/被强制推送的提交（`dangling_commit_finder.py`，经 `git_safe` 执行 git fsck）、GH Archive + Wayback CDX + 实时 Events API（`gharchive_recover.py`）；假设→在源头核实（evidence_kit）→对抗性检查→报告、带置信度的归因、BigQuery 保持可选。

---

> 来源：[offensive-claude](https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/incident-response/SKILL.md)
> 作者：hypnguyen1209；许可证：MIT
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
> 上游 references/scripts 未随本技能导入；需要时请查看 source 中的同目录文件。
