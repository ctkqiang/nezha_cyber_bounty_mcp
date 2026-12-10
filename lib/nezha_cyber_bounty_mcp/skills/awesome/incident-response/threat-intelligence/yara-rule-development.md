---
name: yara-rule-development
title: 用于恶意软件狩猎的 YARA 规则开发
description: 开发并部署高级 YARA 规则——恶意软件研究者行业标准的"模式匹配瑞士军刀"。使用本技能，基于十六进制签名、API 导入与行为字符串，在企业网络、内存转储与 VirusTotal 中识别、分类并狩猎特定的恶意二进制文件（APT 植入物、勒索软件）。
platforms: [all]
severity_hint: 按实际影响评估（原难度：intermediate）
tags: [yara, threat-intelligence, malware-hunting, signature-development, virustotal, incident-response]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/incident-response/threat-intelligence/yara-rule-development/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# 用于恶意软件狩猎的 YARA 规则开发

## 使用场景
- 在事件响应（IR）项目进行期间，当发现一个新的、未记录的恶意软件样本时。你必须快速创建 YARA 规则，在整个组织范围内扫描，以查找其他受感染的机器。
- 用于监控外部数据库（例如 VirusTotal LiveHunt）中与某个高级威胁行为体特定工具集匹配的新上传文件，以获得主动威胁情报。
- 在沙箱分析流水线中对恶意软件家族进行分类时，通过建立行为签名（例如将文件归类为 "Cobalt Strike" 还是 "Meterpreter"）。


## 前置条件
- 目标环境的授权范围与测试规则（rules of engagement）
- 攻击/分析平台上已安装适当的工具
- 理解目标技术栈与架构
- 准备好用于记录发现与证据的文档模板

## 工作流程

### 阶段 1：YARA 规则的结构

```text
# 概念：YARA 规则本质上是一个庞大的 `If/Then` 语句，定义
# 文件属于特定恶意软件家族的条件。

rule APT29_CozyBear_Implant
{
    meta:
        description = "Detects the custom DLL implant utilized in recent SolarWinds campaigns"
        author = "IR Team Analyst"
        date = "2024-03-24"
        tlp = "RED"                   // 用于情报共享的交通灯协议（Traffic Light Protocol）

    strings:
        // 定义我们要寻找的证据（十六进制字节、字符串或正则）
        $string1 = "payload_exfiltrator_v2" ascii wide nocase
        $string2 = "C:\\Users\\Public\\Downloads\\update.dat" 
        $hex_pattern = { E8 ?? ?? ?? ?? 85 C0 74 0A 48 8B 05 ?? ?? ?? ?? } // 匹配特定的 X64 汇编指令

    condition:
        // 定义映射证据的逻辑
        uint16(0) == 0x5A4D and // 魔数字节：文件必须是 Windows 可执行文件（MZ）
        filesize < 2MB and      // 高度优化的植入物，通常非常小
        (all of ($string*) or $hex_pattern) // 必须包含所有字符串或确切的汇编序列
}
```

### 阶段 2：分析恶意软件（提取签名）

```bash
# 概念：要编写有效的规则，你必须找到真正为该恶意软件独有的模式，
# 确保不会误报合法软件（False Positives）。

# 1. 静态提取字符串
strings -e l malicious_implant.exe > strings_wide.txt
strings -e S malicious_implant.exe > strings_ascii.txt

# YARA 的良好候选字符串：
# - 自定义互斥体名称（例如 `Global\Ransom_Lock_XYZ`）
# - C2 域名地址（例如 `http://evil-infra-c2.com/telemetry.php`）
# - 调试用语中的拼写错误（例如 `Connectin failed.` 或 `Memmory allocation error`）
# - 指示攻击者文件夹结构的特定 PDB（Program Database）编译路径
#   `C:\Users\Ivan\Desktop\Trojan_Source\Release\implant_v2.pdb`

# 糟糕的候选字符串（会造成大量误报）：
# - `kernel32.dll`
# - `GetProcAddress`
# - `Mozilla/5.0 (Windows NT 10.0; Win64; x64)`
```

### 阶段 3：使用 PE 模块（高级狩猎）

```text
# 概念：高级恶意软件会使用混淆或加壳（例如 UPX）消灭其字符串。
# 如果没有字符串，我们必须使用 YARA 模块，依据可移植可执行文件（PE）的结构来狩猎。

import "pe"

rule Obfuscated_Ransomware
{
    condition:
        // 查找导出了特定危险 API 组合的文件，即便没有字符串也能指示进程注入
        pe.imports("kernel32.dll", "VirtualAllocEx") and
        pe.imports("kernel32.dll", "WriteProcessMemory") and
        pe.imports("kernel32.dll", "CreateRemoteThread") and
        
        // 查找声称合法但明显具有异常特征的文件
        pe.number_of_sections == 8 and
        pe.sections[0].name == ".text" and
        pe.sections[0].entropy > 7.5 // 极高的数学熵，表明代码被深度加密或加壳
}
```

### 阶段 4：部署与全局狩猎

```bash
# 概念：规则编写完成后，会被原生部署到端点、服务器或云端情报平台上。

# 1. 通过 YARA CLI 进行本地网络扫描：
# 静默遍历整个 C: 盘，报告任何匹配该逻辑的文件
yara32.exe -r -s my_custom_rules.yar C:\

# 2. VirusTotal Retrohunt / LiveHunt 部署：
# 将 `.yar` 文件上传到 VirusTotal Enterprise。
# Retrohunt 将在几分钟内扫描 PB 级的历史恶意软件提交，查看该行为体是否曾经活动过。
# LiveHunt 将实时监控全球上传到 VirusTotal 的每个文件，若攻击者测试新变体则通过邮件通知你。
```

#### 决策点 🔀
```mermaid
flowchart TD
    A[发现新的恶意软件工件] --> B[通过 'strings' 提取基本属性]
    B --> C{是否可见唯一的文本字符串？}
    C -->|是| D[识别互斥体、PDB 路径或自定义错误消息]
    C -->|否 / 已加壳| E[使用 'pe' 模块分析 API 导入与熵]
    D --> F[起草结合字符串与约束（文件大小、MZ 头）的 YARA 规则]
    E --> F
    F --> G[在已知良好/干净软件仓库上本地测试规则]
    G --> H{是否触发误报？}
    H -->|是| I[收窄约束使其更具体（提高必需匹配数、修改正则）]
    H -->|否| J[将规则部署到全企业 EDR 传感器以隔离受感染主机]
```

## 🔵 蓝队检测与防御
- **自动化 IOC 提取模型**：YARA 规则构成了防御自动化架构的绝对基石。安全运营中心（SOC）应将 YARA 签名扫描原生集成到其邮件网关、自动化内部沙箱与网络入侵检测系统（Suricata）中。
- **规则性能优化**：确保所有开发出的规则都利用约束进行高度优化。缺少 `uint16(0) == 0x5A4D`（MZ 头）约束的规则，会迫使 EDR 代理对硬盘上大量 ISO 镜像与 MP4 视频执行正则运算，使全企业 CPU 利用率大幅飙升，并激怒员工。确保 YARA 在非可执行文件上直接失败。
- **Sigma 规则对齐**：虽然 YARA 擅长识别恶意*文件*，但它对异常*行为*本质上是盲的。蓝队必须将 YARA 情报与 Sigma 规则（解析 Splunk 或 Elastic 等 SIEM 日志事件的 YARA 等价物）结合，以检测完全在 powershell.exe 内存中执行的无文件恶意软件。

## 关键概念
| 概念 | 描述 |
|---------|-------------|
| YARA | "Yet Another Recursive Acronym"。由 VirusTotal 的 Victor Alvarez 开发的开源工具，主要用于恶意软件研究与检测，旨在定义文本或二进制模式以识别畸形文件 |
| 魔数字节（文件头） | 文件的前几个字节，从数学上无条件定义其类型。Windows PE 可执行文件总是以 `4D 5A`（MZ）开头，PDF 文件以 `%PDF` 开头 |
| 熵（Entropy） | 一种表示文件内数据随机性的数学计算。高熵（接近 8.0）从根本上表明数据被压缩、加壳或深度加密，这是隐蔽恶意软件的主要特征 |
| 误报（False Positive） | YARA 规则错误地将完全合法、安全的文件（如 Microsoft Word）标记为恶意的事件，会造成严重的运营中断 |

## 输出格式
```
威胁情报简报：针对 X-Wiper 的 YARA 签名开发
=================================================================
目标工具：X-Wiper 数据销毁植入物（版本 3）
目标：全企业识别与遏制

描述：
在事件后取证分析期间，从受感染的域控制器中恢复了一个新型数据擦除可执行文件（`sys_updater.exe`）。该恶意软件经过重度混淆，但静态分析揭示了一个高度独特的编译期 PDB 路径，以及在其初始引导序列中使用的专有 XOR 加密密钥。

编写了一条优化的 YARA 规则，用于在企业基础设施中狩猎该特定变体。

```yara
rule X_Wiper_V3_Destructor
{
    meta:
        description = "Identifies the core destructive module of X-Wiper utilized post-lateral movement."
        tlp = "AMBER"
    
    strings:
        // 已恢复的编译路径
        $pdb_path = "D:\\Development\\Destruction_Framework\\Release\\x_wiper_core.pdb" ascii nocase
        // 在内存中映射的硬编码 XOR 解密密钥
        $xor_key = { DE AD BE EF 00 00 00 00 BB 11 22 33 }
        // Base64 编码的主 C2 信标
        $c2_domain = "aHR0cHM6Ly93d3cuZXZpbC1pbmZyYS5jb20=" 

    condition:
        uint16(0) == 0x5A4D and filesize < 5MB and
        ($pdb_path or $xor_key or $c2_domain) 
}
```

结果：
通过企业 EDR 的扫描模块部署该规则后，在备用备份服务器上定位到 14 个此前未被识别且处于休眠状态的擦除器实例。这些工件被主动成功隔离，避免了一次大规模二次灾难性数据丢失事件。
```

## 🛡️ 修复与缓解策略
- **输入校验：** 对所有输入进行净化并严格类型检查。
- **最小权限：** 约束组件执行边界。


## 📚 共享资源
> 关于适用于所有漏洞类别的跨领域方法论，请参阅：
> - [`_shared/references/elite-chaining-strategy.md`](../_shared/references/elite-chaining-strategy.md) — 漏洞利用链方法论与高赏金链式组合模式
> - [`_shared/references/elite-report-writing.md`](../_shared/references/elite-report-writing.md) — 面向 HackerOne 优化的报告写作、CWE 快速参考
> - [`_shared/references/real-world-bounties.md`](../_shared/references/real-world-bounties.md) — 按漏洞类别整理的已披露真实赏金案例

## 参考资料
- YARA 文档：[Writing YARA rules](https://yara.readthedocs.io/en/stable/writingrules.html)
- Kaspersky Lab：[YARA - Beginner's Guide](https://securelist.com/yara-rules/86364/)
- GitHub（YARA 规则）：[YARA-Rules standard repository](https://github.com/Yara-Rules/rules)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/incident-response/threat-intelligence/yara-rule-development/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
