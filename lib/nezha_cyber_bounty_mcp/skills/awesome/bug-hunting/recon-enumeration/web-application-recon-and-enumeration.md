---
name: web-application-recon-and-enumeration
title: Web 应用侦察与枚举
description: 执行全面的 Web 应用侦察与枚举，包括子域名发现、目录爆破、技术指纹识别、端口扫描与内容发现。将本技能作为任何漏洞赏金或 Web 渗透测试的第一步，在利用之前先测绘目标的攻击面。涵盖被动与主动侦察、JavaScript 分析以及 API 端点枚举。
platforms: [all]
severity_hint: 按实际影响评估（原难度：beginner）
tags: [reconnaissance, enumeration, subdomain-discovery, directory-bruteforce, web-recon, bug-bounty, asset-discovery, attack-surface]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/recon-enumeration/web-application-recon-and-enumeration/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# Web 应用侦察与枚举

## 使用场景
- 作为任何漏洞赏金或 Web 应用渗透测试项目的**第一步**
- 当你需要测绘目标的完整攻击面时
- 当发现子域名、隐藏端点与技术栈时
- 在漏洞测试之前构建目标画像时


## 前置条件
- 漏洞赏金项目提供的授权范围与目标 URL
- 已配置浏览器代理的 Burp Suite Professional（或 Community）
- 熟悉 OWASP Top 10 与常见 Web 漏洞类别
- 用于模糊测试与枚举的 SecLists 字典

## 工作流程

### 阶段 1：被动子域名枚举

```bash
# subfinder —— 快速的被动子域名发现
subfinder -d target.com -all -o subdomains.txt

# amass —— 全面的被动枚举
amass enum -passive -d target.com -o amass_subs.txt

# assetfinder
assetfinder --subs-only target.com >> subdomains.txt

# 合并并去重
cat subdomains.txt amass_subs.txt | sort -u > all_subs.txt
echo "[+] Total unique subdomains: $(wc -l < all_subs.txt)"
```

### 阶段 2：DNS 解析与 HTTP 探测

```bash
# 解析存活子域名
cat all_subs.txt | httpx -silent -status-code -title -tech-detect -o live_hosts.txt

# 检查哪些主机在感兴趣的端口上有响应
cat all_subs.txt | httpx -ports 80,443,8080,8443,3000,5000,8000,9090 -silent -o all_ports.txt

# 快速 Nmap 服务识别
nmap -sV -sC -p 21,22,80,443,3306,5432,8080,8443 -iL live_ips.txt -oA nmap_scan
```

### 阶段 3：技术指纹识别

```bash
# Wappalyzer 风格的识别（httpx 已通过 -tech-detect 实现）
# 补充：Nuclei 技术识别
nuclei -l live_hosts.txt -t technologies/ -o tech_results.txt

# 使用 whatweb 进行详细指纹识别
whatweb -i live_hosts.txt --log-brief=whatweb_results.txt

# 检查已知 CMS
# WordPress：/wp-admin、/wp-content、/xmlrpc.php
# Drupal：/core/CHANGELOG.txt、/user/login
# Joomla：/administrator、/api/index.php
```

### 阶段 4：目录与内容发现

```bash
# ffuf —— 快速模糊测试器
ffuf -u https://target.com/FUZZ -w /usr/share/seclists/Discovery/Web-Content/raft-large-directories.txt \
  -mc 200,301,302,403 -o ffuf_dirs.json

# API 端点发现
ffuf -u https://target.com/api/FUZZ -w /usr/share/seclists/Discovery/Web-Content/api/api-endpoints.txt \
  -mc 200,401,403 -o api_endpoints.json

# 备份文件发现
ffuf -u https://target.com/FUZZ -w /usr/share/seclists/Discovery/Web-Content/raft-large-files.txt \
  -e .bak,.old,.zip,.tar.gz,.sql,.env,.git -mc 200 -o backups.json
```

### 阶段 5：历史数据与 JavaScript 分析

```bash
# Wayback Machine URL
echo "target.com" | waybackurls | sort -u > wayback_urls.txt

# GAU（GetAllUrls）
echo "target.com" | gau --threads 5 | sort -u > gau_urls.txt

# 提取 JavaScript 文件
cat wayback_urls.txt gau_urls.txt | grep "\.js$" | sort -u > js_files.txt

# 分析 JS，寻找端点、密钥、API Key
cat js_files.txt | while read url; do
  curl -s "$url" | grep -oP '(api|endpoint|url|secret|key|token|password)\s*[:=]\s*["\x27][^"\x27]+["\x27]'
done > js_secrets.txt

# 使用 LinkFinder 从 JavaScript 中提取端点
python3 linkfinder.py -i https://target.com -d -o endpoints.html
```

### 阶段 6：漏洞扫描

```bash
# Nuclei —— 快速漏洞扫描器
nuclei -l live_hosts.txt -t cves/ -t exposures/ -t misconfiguration/ \
  -severity critical,high,medium -o nuclei_vulns.txt

# 检查常见配置错误
nuclei -l live_hosts.txt -t misconfiguration/ -o misconfig.txt

# 检查暴露的面板与默认凭据
nuclei -l live_hosts.txt -t default-logins/ -o default_creds.txt
```


### ⚡ 漏洞赏金中的 OPSEC 与反检测

> 永远不要在找到漏洞之前就被限速或封禁。

- **请求节奏**：在自动请求之间加入 200-500ms 的抖动 —— 绝不突发
- **User-Agent 轮换**：使用真实的浏览器 UA 字符串，而非工具的默认值
- **IP 轮换**：长期项目中用住宅代理，而非数据中心 IP
- **保持会话**：在已认证的上下文中测试，以避免未认证快速探测触发 WAF
- **避免扫描器特征**：从请求中剥离 nuclei/ffuf/sqlmap 的标记；分诊人员会检查低投入的自动化痕迹
- **渐进式模糊测试**：从每分钟 50 个请求开始，只有在确认没有速率限制后才提高


### 🌐 现代侦察流水线（8 阶段循环 —— 2026 标准）

> **来源**：Jason Haddix、NahamSec 与 InsiderPHD（Katie Paxton-Fear）的方法论

**阶段 1 —— ASN 发现**：`bgp.he.net` → 通过 ASN 找出所有自有 IP 段
**阶段 2 —— 顶级域名发现**：`tenantdomains.sh` → Microsoft 租户关联
**阶段 3 —— 收购情报**：Traxon/Pitchbook → 寻找并购目标 = 全新攻击面
**阶段 4 —— 云 SSL 侦察**：Caduceus/Gungnir → 扫描 AWS/GCP/Azure IP 的 SSL 元数据
**阶段 5 —— 端口扫描**：ASNmap → Nabu → Nmap 级联进行服务枚举
**阶段 6 —— 被动 Shodan Dorking**：Karma → 不发送任何数据包即可获得预先识别的漏洞
**阶段 7 —— 子域名聚合**：SubFinder + Beebot + Chaos + Amass（并行，配合 API Key）
**阶段 8 ——“一行命令”**：
```bash
cat apexes.txt | subfinder | httpx -sc -title -cl -web-server -asn -l 15 \
  -ports 80,8080,443,8443,4443,8888 -o output.csv
```

**高级情报来源（前 1% 的人在用）：**
- GitHub CFOR（跨 Fork 对象引用）—— 发现带有泄露密钥的开发者个人仓库
- Cisco Umbrella 被动 DNS —— 比公开来源多出 10-20% 的子域名
- 通过 Gungnir 监控 CT 日志 —— 实时的新证书告警
- Shodan InternetDB API —— 无需扫描即可获取端口与 Banner 数据

## 🔵 蓝队检测
- **资产清单**：维护所有子域名与服务的最新清单
- **速率限制**：检测并阻断快速的枚举尝试
- **蜜罐子域名**：创建诱饵子域名并在被访问时告警
- **DNS 监控**：对子域名枚举模式进行告警

## 输出格式
```
侦察报告
======================
目标：target.com
子域名：发现 342 个，存活 187 个
开放端口：22(SSH)、80(HTTP)、443(HTTPS)、8080(HTTP-Alt)
技术栈：nginx/1.18、PHP/8.1、WordPress 6.4、MySQL 8.0
CMS：WordPress（检测到过时的插件）
API 端点：发现 45 个（/api/v1/*、/api/v2/*）
敏感文件：.env 暴露、.git 目录可访问
JavaScript 密钥：在 JS 文件中发现 3 个 API Key
```


## 💰 行业赏金赔付统计（2024-2025）

| 公司/平台 | 总赔付额 | 单笔最高 | 年份 |
|-----------------|------------|---------------|------|
| **Google VRP** | $17.1M | $250,000（CVE-2025-4609 Chrome 沙箱逃逸） | 2025 |
| **Microsoft** | $16.6M | （未披露） | 2024 |
| **Google VRP** | $11.8M | $100,115（Chrome MiraclePtr 绕过） | 2024 |
| **HackerOne（所有项目）** | $81M | $100,050（加密货币公司） | 2025 |
| **Meta/Facebook** | $2.3M | 最高 $300K（移动端代码执行） | 2024 |
| **Crypto.com（HackerOne）** | $2M 项目 | 最高 $2M | 2024 |
| **1Password（Bugcrowd）** | 最高 $1M | $1M（Bugcrowd 史上最高） | 2024 |
| **Samsung** | 最高 $1M | $1M（关键移动端缺陷） | 2025 |

**关键结论**：仅 Google 一家在 2025 年就支付了 $17.1M —— 同比增长 40%。Microsoft 支付了 $16.6M。
行业的投入在增加，而非减少。HackerOne 上的严重漏洞平均赏金：$3,700（2023 年）。


## 📚 共享资源
> 关于适用于所有漏洞类别的跨领域方法论，请参阅：
> - [`_shared/references/elite-chaining-strategy.md`](../_shared/references/elite-chaining-strategy.md) — 漏洞利用链方法论与高赏金链式组合模式
> - [`_shared/references/elite-report-writing.md`](../_shared/references/elite-report-writing.md) — 面向 HackerOne 优化的报告写作、CWE 快速参考
> - [`_shared/references/real-world-bounties.md`](../_shared/references/real-world-bounties.md) — 按漏洞类别整理的已披露真实赏金案例

## 参考资料
- OWASP：[Web 安全测试指南 —— 信息收集](https://owasp.org/www-project-web-security-testing-guide/)
- 漏洞赏金方法论：[Nahamsec 侦察指南](https://github.com/nahamsec/Resources-for-Beginner-Bug-Bounty-Hunters)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/recon-enumeration/web-application-recon-and-enumeration/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
