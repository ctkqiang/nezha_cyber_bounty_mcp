---
name: threat-hunting
title: 威胁狩猎与检测工程
description: 在狩猎威胁或构建检测时使用——ATT&CK Detection-Strategies、Sigma 与关联规则及 Detection-as-Code CI、Windows 端点狩猎（Sysmon/ETW/LSASS/LOLBins）、网络 C2 狩猎（JA4+、beaconing、DNS 隧道）、云身份狩猎、Atomic Red Team 紫队验证
platforms: [all]
severity_hint: 按实际影响评估
tags: [offensive-claude, threat-hunting]
source: https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/threat-hunting/SKILL.md
license: MIT
author: hypnguyen1209
---

# 威胁狩猎与检测工程

## 何时启用

- 跨端点、网络、云与身份遥测进行假设驱动的狩猎
- 将检测（Sigma + 关联）作为版本控制的代码编写并交付到 CI
- 对照 MITRE ATT&CK v18（Detection Strategies / Analytics）映射并度量覆盖
- 狩猎 Windows 后渗透：ETW/AMSI 篡改、LSASS 转储、LOLBins、注入
- 在加密流量中狩猎 C2：JA4+/JA4X 指纹、beaconing、DNS 隧道
- 狩猎云身份攻击：Entra 设备码/OAuth 钓鱼、PRT 窃取、CloudTrail 滥用
- 紫队验证：用 Atomic Red Team/Caldera 模拟 ATT&CK，找出检测缺口
- 在 IR 期间没有 SIEM 的情况下离线分诊 EVTX/Zeek/CloudTrail

## 技术映射表

| 技术 | ATT&CK | CWE | 参考 | 脚本 |
|-----------|--------|-----|-----------|--------|
| 假设驱动的狩猎循环（PEAK/TaHiTI） | TA0043 | CWE-778 | references/methodology-hunt-loop.md | - |
| ATT&CK v18 Detection-Strategies / Analytics 映射 | TA0043 | CWE-778 | references/methodology-hunt-loop.md | scripts/coverage_matrix.py |
| Detection-as-Code CI（lint + 编译） | TA0043 | CWE-778 | references/methodology-hunt-loop.md | scripts/dac_validate.py |
| Sysmon 15 PPL + 篡改/可见性缺口 | T1562.001 | CWE-693 | references/windows-endpoint-hunting.md | scripts/sysmon_config_2025.xml |
| ETW / AMSI 内存补丁检测 | T1562.001, T1562.002 | CWE-693 | references/windows-endpoint-hunting.md | scripts/evtx_hunt.py |
| LSASS 凭据访问句柄狩猎 | T1003.001 | CWE-522 | references/windows-endpoint-hunting.md | scripts/evtx_hunt.py |
| LOLBin / 进程树异常狩猎 | T1218, T1105, T1059 | CWE-78 | references/windows-endpoint-hunting.md | scripts/evtx_hunt.py |
| Sigma 规则 + 关联工程 | TA0043 | CWE-778 | references/sigma-rule-engineering.md | scripts/dac_validate.py |
| EVTX 分诊（Hayabusa/Chainsaw/Velociraptor） | TA0043 | CWE-778 | references/sigma-rule-engineering.md | scripts/sigma_pipeline.sh |
| JA4+/JA4X C2 指纹识别 | T1071.001 | CWE-300 | references/network-c2-hunting.md | scripts/beacon_hunter.py |
| Beaconing / 长连接 / 普遍性（RITA 风格） | T1071, T1571 | CWE-940 | references/network-c2-hunting.md | scripts/beacon_hunter.py |
| DNS 隧道 / DGA / DoH 滥用 | T1071.004, T1572 | CWE-940 | references/network-c2-hunting.md | scripts/beacon_hunter.py |
| Entra 设备码 / OAuth 同意钓鱼 | T1528, T1566 | CWE-287 | references/cloud-identity-hunting.md | scripts/entra_hunt.kql |
| PRT 窃取 / token 重放 | T1550.001 | CWE-522 | references/cloud-identity-hunting.md | scripts/entra_hunt.kql |
| AWS CloudTrail 滥用 / 日志篡改 | T1078.004, T1098, T1562.008 | CWE-269 | references/cloud-identity-hunting.md | scripts/cloudtrail_hunt.py |
| Atomic Red Team / Caldera 验证 | TA0043 | CWE-778 | references/purple-team-validation.md | scripts/coverage_matrix.py |
| 覆盖矩阵 + ATT&CK Navigator + 缺口报告 | TA0043 | CWE-778 | references/purple-team-validation.md | scripts/coverage_matrix.py |

## 快速开始

```bash
# 0. 部署狩猎遥测基线（Sysmon 15+，PPL 自我保护）
sysmon -accepteula -i scripts/sysmon_config_2025.xml      # 或：sysmon -c <file> 进行更新

# 1. 对已收集的 EVTX 进行离线端点分诊（无 SIEM）
python3 scripts/evtx_hunt.py /cases/host01/EVTX --min-severity medium --json host01.json

# 2. 网络：基于 Zeek 日志狩猎 C2 beacon / DNS 隧道（+ 可选 JA4 黑名单）
zeek -r capture.pcap LogAscii::use_json=T
python3 scripts/beacon_hunter.py --conn conn.log --dns dns.log \
        --ja4-blocklist bad_ja4.txt --min-score 0.7

# 3. 云/身份：将 scripts/entra_hunt.kql 粘贴到 Sentinel/Defender；
#    离线分诊 AWS：
python3 scripts/cloudtrail_hunt.py /cases/cloudtrail/ --json ct_findings.json

# 4. Detection-as-Code：为 CI 对 Sigma 仓库执行 lint + 编译（快速失败）
python3 scripts/dac_validate.py rules/ --backend splunk --pipeline sysmon --fail-on-error
./scripts/sigma_pipeline.sh rules/ build/ splunk microsoft365defender elasticsearch

# 5. 紫队验证 + 度量覆盖（ATT&CK v18 Navigator 层 + 缺口）
Invoke-AtomicTest T1003.001 -TestNumbers 1,2,3   # 仅限实验环境；之后执行 -Cleanup
python3 scripts/coverage_matrix.py --rules rules/ --atomic-results atomic_results.json \
        --watchlist watchlist.txt --navigator-out attack_layer.json --gaps-out gaps.csv
```

## OPSEC 与检测（摘要）

| 技术 | 遥测 / IOC | 检测（Sigma / EDR） | OPSEC 说明 |
|-----------|-----------------|--------------------------|------------|
| ETW/AMSI 补丁 | ntdll/amsi 中的 RWX；包含 AmsiScanBuffer+VirtualProtect 的 ScriptBlock | Sigma AMSI/ETW 补丁规则；Sysmon EID 25；ETW-TI（内核） | 用户态补丁可击败单一数据源——关联 EID25 + ETW-TI + 行为 |
| 终止 Sysmon | System 7036/7034、SysmonDrv 卸载、EPS 降至 0 | 对高频主机使用可见性缺口指标 | Sysmon 15 是 PPL；攻击者转而杀掉 agent——对停止/卸载告警 |
| LSASS 转储 | EID 10 打开 lsass 句柄 + 写入 `.dmp` | LSASS 访问 Sigma；访问掩码 + 非系统来源 | 先为你自己的 EDR/AV SourceImage 集合建立基线，否则会淹没 SOC |
| LOLBin 滥用 | certutil/mshta/regsvr32 + http/decode/scrobj | LOLBin Sigma；父子进程树异常 | 先狩猎冷数据；实时分诊会让具备 EDR 意识的攻击者警觉 |
| Beaconing | 周期性间隔、大小一致、低普遍性 | beacon_hunter.py CV<0.3；RITA；非交互端口上的长连接 | 需要多天日志——小型 PCAP 会抬高误报 |
| JA4X C2 | 随机化证书共享同一个 JA4X（Sliver/Havoc） | JA4 分段透视；在 TLS 终止代理处设置 JA4X 黑名单 | TLS 1.3 会加密证书——在出口/代理处采集，不要仅凭误报就阻断 |
| DNS 隧道 | 长/高熵子域名、TXT 量、NXDOMAIN 峰值 | DNS 熵/量评分；针对 DoH-to-public 的 Sigma | 告警前先为正常的长 FQDN 应用（CDN）建立基线 |
| 设备码钓鱼 | `deviceCode` 登录、broker/OfficeHome AppId、新 ASN | entra_hunt.kql #1+#2；Elastic 开放规则 | 为已批准的设备码应用建立基线；并非每个设备码都是恶意的 |
| PRT 窃取 | 同一天来自多地理位置的 `primaryRefreshToken` | PRT KQL + LSASS/cloudAP 端点关联 | 控制平面是唯一证据——在需要之前保留日志 ≥90 天 |
| CloudTrail 滥用 | StopLogging/DeleteTrail、为他人 CreateAccessKey、Describe* 爆发 | cloudtrail_hunt.py；Athena 篡改查询 | 攻击者会尽早禁用日志；提前启用组织范围全区域 trail |

## 深入阅读

- **references/methodology-hunt-loop.md** —— PEAK/TaHiTI 狩猎循环、ATT&CK v18 Detection Strategies（`DETxxxx`）与 Analytics（`ANxxxx`）取代旧版数据源、Detection-as-Code CI/CD（PTEFv4）、可见性缺口检测。
- **references/windows-endpoint-hunting.md** —— Sysmon 15 PPL 与篡改检测、ETW/AMSI 内存补丁检测（ETW-TI、EID 25、ScriptBlock）、LSASS 句柄狩猎、LOLBins 与进程树异常。
- **references/sigma-rule-engineering.md** —— Sigma 规则剖析、关联规则（value_count/temporal）、pySigma/sigma-cli 编译、Hayabusa/Chainsaw/Velociraptor 0.74 原生 Sigma EVTX 分诊、AI 辅助编写（SigmaGen/Uncoder）。
- **references/network-c2-hunting.md** —— JA4+/JA4S/JA4H/JA4X 指纹识别、Sliver/Havoc 共享 JA4X、RITA 风格 beaconing 与长连接统计、DNS 隧道/DGA/DoH、C2 框架特征速查表。
- **references/cloud-identity-hunting.md** —— Entra 设备码钓鱼（STORM-2372、Tycoon2FA、EvilTokens）、OAuth 同意滥用、PRT 窃取、Graph 枚举、AWS CloudTrail 滥用与篡改。
- **references/purple-team-validation.md** —— Atomic Red Team 单元测试、MITRE Caldera 链式模拟、感知 ATT&CK v18 的覆盖矩阵、Navigator 层生成、按优先级排序的缺口分析。

---

> 来源：[offensive-claude](https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/threat-hunting/SKILL.md)
> 作者：hypnguyen1209；许可证：MIT
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
> 上游 references/scripts 未随本技能导入；需要时请查看 source 中的同目录文件。
