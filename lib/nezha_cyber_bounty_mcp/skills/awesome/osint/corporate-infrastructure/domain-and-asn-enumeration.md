---
name: domain-and-asn-enumeration
title: 域名与 ASN 枚举
description: 识别并绘制目标组织的外部企业资产足迹。在项目最开始（侦察阶段）使用本技能，识别目标拥有的所有已注册域名、子域名、IP 段与自治系统编号（ASN）。本技能构成后续所有外部渗透测试与攻击面管理的基础。
platforms: [all]
severity_hint: 按实际影响评估（原难度：beginner）
tags: [osint, reconnaissance, asm, domains, asn, subdomains, whois, intel-gathering]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/osint/corporate-infrastructure/domain-and-asn-enumeration/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# 域名与 ASN 枚举

## 使用场景
- 外部渗透测试 / 漏洞赏金挖掘的第 1 阶段。
- 在绘制大型企业或集团攻击面时。
- 在跟踪并购活动时（发现新收购的、可能不安全的资产）。
- 在开展漏洞扫描之前，确保你了解目标拥有的*每一项*资产。


## 前置条件
- 目标组织名称、域名或个人标识符
- 已安装的 OSINT 框架工具（theHarvester、Maltego、Recon-ng）
- 理解运营安全（OPSEC），以免惊动目标
- 情报收集范围的合法授权

## 工作流程

### 阶段 1：ASN（自治系统编号）发现

```bash
# 概念：大型组织拥有自己的 ASN，代表大块的 IP 地址。
# 我们要映射这些信息，以区分自托管基础设施与云托管。

# 1. 通过 BGPView API 或 Hurricane Electric（bgp.he.net）从主域名或公司名开始
curl -s "https://api.bgpview.io/search?query_term=tesla" | jq

# 2. 提取响应中给出的 ASN（例如 AS394380）

# 3. 使用 Amass 将 ASN 映射到 IP 段
amass intel -asn 394380

# 4. 或者，使用 whois 查询组织名称
whois -h whois.radb.net -- '-i origin AS394380' | grep -Eo "([0-9.]+){4}/[0-9]+"

# 这样你就得到了公司直接拥有的 CIDR 段（例如 216.239.32.0/19）。
```

### 阶段 2：反向 WHOIS 与域名发现

```bash
# 概念：我们已有主域名（target.com）。现在我们要找出同一公司拥有的
# 其他根域名（target.net、target-holdings.com、acquired-startup.com）。

# 1. 从主域名中提取 WHOIS 注册人邮箱或组织名称
whois target.com | grep "Registrant Organization\|Registrant Email"
# 结果：Registrant Organization: Target Corp

# 2. 执行反向 WHOIS（谁拥有与该组织/邮箱匹配的域名？）
# 使用 Amass Intel 模块
amass intel -org "Target Corp"
amass intel -whois -d target.com

# 3. 使用 Crunchbase 与 Wikipedia 手动搜索子公司与收购情况。
# 将这些根域名加入你的目标列表。
```

### 阶段 3：子域名枚举（被动）

```bash
# 概念：在不向目标真实服务器发送任何数据包的情况下，找出成千上万的
# 子域名（dev.target.com、api.target.com）。完全依赖第三方数据。

# 1. 证书透明度日志（crt.sh）
# 组织必须公开注册 TLS/SSL 证书。
curl -s "https://crt.sh/?q=%25.target.com&output=json" | jq -r '.[].name_value' | sed 's/\*\.//g' | sort -u > subdomains_crt.txt

# 2. 使用 Subfinder（利用多个 API 的快速被动枚举）
subfinder -d target.com -all -silent > subdomains_subfinder.txt

# 3. 使用 theHarvester 抓取搜索引擎
theHarvester -d target.com -b google,bing,linkedin,twitter -f target_harvest.html
```

### 阶段 4：子域名枚举（主动与爆破）

```bash
# 概念：主动将海量潜在子域名列表向 DNS 解析器发起查询，
# 看哪些真正解析到 IP 地址。

# 1. 使用 Amass 进行强大的主动枚举映射
amass enum -active -d target.com -brute -w /usr/share/wordlists/SecLists/Discovery/DNS/subdomains-top1million-110000.txt -o amass_active.txt

# 注意：Amass 可能耗时很长。若追求纯速度，优先使用 Puredns 或 Massdns。
# 2. 使用 Puredns 快速解析
puredns resolve combined_subdomains.txt -r public_resolvers.txt -w resolved_subdomains.txt
```

### 阶段 5：结果汇总与端口扫描准备

```bash
# 我们现在拥有所有根域名、合并后的子域名以及 ASN（CIDR 段）的列表。

# 1. 清理并去重列表
cat subdomains_*.txt | sort | uniq > final_subdomains.txt

# 2. 将最终子域名解析为 IP 地址
cat final_subdomains.txt | httpx -silent -rt -ip

# 这些 IP 与 CIDR 边界现已准备好进入第 2 阶段：大规模端口扫描（例如使用 Naabu 或 Masscan）。
```

## 🔵 蓝队 / 防御视角
- **攻击面管理（ASM）**：蓝队必须持续执行这些完全相同的流程，以了解自身的暴露面。你无法保护你不知道自己拥有的东西。
- **悬空 DNS**：定期审查 DNS 记录。如果某个子域名指向已过期的 AWS S3 桶或未续费的 Heroku 应用，那就是一个严重的子域名接管漏洞。
- **WHOIS 隐私**：在法律适用的情况下使用 WHOIS 隐私保护，以延缓反向 WHOIS 侦察。

## 关键概念
| 概念 | 描述 |
|---------|-------------|
| ASN | 自治系统编号；唯一标识互联网上的一个网络路由域 |
| CIDR | 无类别域间路由；一种分配 IP 地址与 IP 路由的方法（例如一个 "/24" 段） |
| 证书透明度（Certificate Transparency） | 所有已签发 SSL/TLS 证书的公开可访问日志 |
| 主动侦察与被动侦察 | 主动会触碰目标服务器。被动则在不触碰目标的情况下向第三方询问目标信息。 |

## 输出格式
```
OSINT 基础设施情报报告
=================================
目标组织：MegaCorp Industries

1. 已识别的自治系统：
- AS12345（MegaCorp US）-> 映射到 192.168.0.0/22
- AS67890（MegaCorp EU）-> 映射到 10.0.0.0/24

2. 已识别的根域名（经由反向 WHOIS）：
- megacorp.com
- megacorp.net
- acquired-startup.io
- megacorp-staging.com

3. 子域名发现统计：
- 证书日志（crt.sh）：432
- 被动抓取（Subfinder）：856
- 主动 DNS 爆破（Amass）：120
- 唯一可解析子域名总数：1,024

已批准的后续步骤：对 1,024 个已解析端点与 2 个已识别 CIDR 段发起定向端口扫描。
```

## 🛡️ 修复与缓解策略
- **输入验证：** 对所有输入进行净化处理与严格的类型检查。
- **最小权限：** 约束组件的执行边界。


## 📚 共享资源
> 关于适用于所有漏洞类别的跨领域方法论，请参阅：
> - [`_shared/references/elite-chaining-strategy.md`](../_shared/references/elite-chaining-strategy.md) — 漏洞利用链方法论与高赏金链式组合模式
> - [`_shared/references/elite-report-writing.md`](../_shared/references/elite-report-writing.md) — 面向 HackerOne 优化的报告写作、CWE 快速参考
> - [`_shared/references/real-world-bounties.md`](../_shared/references/real-world-bounties.md) — 按漏洞类别整理的已披露真实赏金案例

## 参考资料
- OWASP：[OSINT Framework](https://osintframework.com/)
- ProjectDiscovery：[Subfinder](https://github.com/projectdiscovery/subfinder)
- OWASP Amass：[Amass GitHub](https://github.com/owasp-amass/amass)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/osint/corporate-infrastructure/domain-and-asn-enumeration/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
