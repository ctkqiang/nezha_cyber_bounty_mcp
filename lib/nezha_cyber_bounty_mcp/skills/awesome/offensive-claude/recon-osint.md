---
name: recon-osint
title: 侦察与 OSINT
description: 在测绘目标外部攻击面或收集 OSINT 时使用——子域名枚举、攻击面测绘（httpx/katana/JS 密钥）、子域名接管、多云/Azure 租户侦察、GitHub 密钥 dorking、泄露/窃密木马凭据情报、CVE 优先级排序（EPSS/KEV）
platforms: [all]
severity_hint: 按实际影响评估
tags: [offensive-claude, recon-osint]
source: https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/recon-osint/SKILL.md
license: MIT
author: hypnguyen1209
---

# 侦察与 OSINT

## 何时启用

- 新交战开始，需要为一组根域名 / ASN 绘制完整的外部攻击面地图。
- 扩展范围：从单个已发现资产（子域名、IP 段、云账号）转向其余资产。
- 搜寻悬空 DNS / 子域名接管候选，包括 CI/CD 资产引用到的 S3 桶。
- 为社工 / 初始访问构建目标画像（邮箱、用户名、泄露 + 窃密木马暴露）。
- 在公开 GitHub/GitLab 组织与暴露的云存储中发现泄露的密钥。
- 在武器化之前，对已发现的 CVE 做真正有价值的分类（KEV + EPSS + 暴露面）。

## 技术地图

| 技术 | ATT&CK | CWE | 参考 | 脚本 |
|-----------|--------|-----|-----------|--------|
| 被动子域名枚举（subfinder/amass/CT 日志） | T1590.002, T1596.001 | CWE-200 | references/subdomain-discovery.md | scripts/recon_orchestrator.py |
| DNS 爆破 / 排列 / 解析（puredns/alterx/dnsx） | T1595.002, T1590.002 | CWE-200 | references/subdomain-discovery.md | scripts/recon_orchestrator.py |
| ASN → CIDR → 反向 DNS 扩展 | T1590.005, T1596.005 | CWE-200 | references/subdomain-discovery.md | scripts/recon_orchestrator.py |
| HTTP 探测 + 技术指纹（httpx） | T1595.002, T1592.002 | CWE-200 | references/attack-surface-mapping.md | scripts/recon_orchestrator.py |
| 无头爬取 + 归档 URL（katana/gau） | T1595.002, T1593.003 | CWE-200 | references/attack-surface-mapping.md | scripts/js_secret_hunter.py |
| JavaScript 端点 / 密钥提取 | T1593.003, T1552.001 | CWE-540 | references/attack-surface-mapping.md | scripts/js_secret_hunter.py |
| 子域名接管（悬空 CNAME/NS） | T1583.001, T1584.001 | CWE-350 | references/subdomain-takeover.md | scripts/subdomain_takeover.py |
| 已删除 S3 接管 → 供应链转向 | T1583.001, T1195.002 | CWE-350 | references/subdomain-takeover.md | scripts/subdomain_takeover.py |
| 多云桶/blob 枚举（cloud_enum） | T1580, T1596.005 | CWE-732 | references/cloud-saas-recon.md | scripts/cloud_asset_enum.py |
| Azure 租户外部侦察（AADInternals） | T1590.001, T1589 | CWE-200 | references/cloud-saas-recon.md | scripts/cloud_asset_enum.py |
| GitHub/GitLab dorking + 密钥扫描 | T1593.003, T1213.003 | CWE-540 | references/cloud-saas-recon.md | scripts/cloud_asset_enum.py |
| 邮箱/用户名收集（theHarvester） | T1589.002, T1591 | CWE-200 | references/breach-credential-intel.md | scripts/breach_intel.py |
| 泄露 + 窃密木马凭据情报（HIBP/DeHashed） | T1589.001, T1596 | CWE-522 | references/breach-credential-intel.md | scripts/breach_intel.py |
| CVE 富化 + 优先级排序（NVD/EPSS/KEV） | T1592.002, T1596 | CWE-1395 | references/cve-exploit-intel.md | scripts/cve_prioritizer.py |
| Shodan InternetDB 暴露面 → CVE 映射 | T1596.005, T1595.002 | CWE-200 | references/cve-exploit-intel.md | scripts/cve_prioritizer.py |

## 快速开始

```bash
export DOMAIN=target.com
# 0. 先验证解析器（puredns 需要一份干净的列表）
dnsvalidator -tL https://public-dns.info/nameservers.txt -threads 100 -o resolvers.txt

# 1. 完整发现 + 探测 + 爬取 + 接管 + nuclei，输出 JSONL（见 orchestrator）
python3 scripts/recon_orchestrator.py -d $DOMAIN -o out/ --resolvers resolvers.txt --nuclei

# 2. 针对存活主机做 JS/端点 + 密钥搜寻
python3 scripts/js_secret_hunter.py -l out/httpx_live.txt -o out/js/

# 3. 悬空 DNS / 子域名接管分类
python3 scripts/subdomain_takeover.py -l out/all_subdomains.txt -o out/takeovers.jsonl

# 4. 云 + 代码侦察（桶、Azure 租户、GitHub 密钥）
python3 scripts/cloud_asset_enum.py -k $DOMAIN --company target --azure-domain $DOMAIN --gh-org target

# 5. 人员 + 泄露/窃密木马情报
python3 scripts/breach_intel.py --domain $DOMAIN --harvest --hibp --dehashed

# 6. 从指纹中分类 CVE → 按 KEV/EPSS/暴露面排序
python3 scripts/cve_prioritizer.py --from-httpx out/httpx_live.txt --ip-file out/ips.txt -o out/cve_ranked.jsonl
```

## OPSEC 与检测（摘要）

| 技术 | 遥测 / IOC | 检测（Sigma/EDR） | OPSEC 说明 |
|-----------|-----------------|------------------------|------------|
| 被动枚举（CT/API） | 目标侧无；查询打到第三方 API | 目标看不到；CT 日志监控（certstream）只能发现*新*证书 | 完全被动——隐蔽时优先；不产生目标流量 |
| DNS 爆破 / 解析 | 对权威服务器与递归解析器的一波 NXDOMAIN/A 查询 | DNS 防火墙：按源 IP 统计高频不同标签的速率；Zeek `dns.cc`/NXDOMAIN 比例 | 限流 `-rate`、轮换解析器、绝不直接爆破单个权威 NS |
| httpx / katana 探测 | HTTP(S) 请求量尖峰、异常 UA、favicon/JARM 请求 | WAF/CDN：请求速率 + UA 异常；访问日志中 `User-Agent: *httpx*`/`*katana*` | 设置自定义 UA、调低 `-rl`、经代理池 / 云出口路由 |
| 子域名接管检查 | 对悬空主机发 HTTP GET（落到第三方） | 第三方提供商日志；对被认领主机的新证书做 CT 监控 | 认领前先用被动指纹核实；认领行为非常响 |
| 云桶枚举 | 对 `*.s3/blob/storage.googleapis` 的 DNS + HTTP | 云厂商访问日志；GuardDuty `Discovery:S3/*` | 打到的是厂商而非目标；但仍会被限流 / 记日志 |
| Azure 租户侦察 | 请求 `login.microsoftonline.com` | Entra 登录/审计日志*看不到*未认证的 realm 探测 | `getuserrealm`/OpenID 属未认证且对租户不可见 |
| GitHub/GitLab dorking | 使用你的令牌发起 API/搜索查询 | GitHub 审计日志（仅组织成员可见）；secret-scanning 告警 | 使用一次性令牌；遵守速率限制以免被封 |
| 泄露/窃密木马查询 | 第三方 API 调用（HIBP/DeHashed） | 目标侧无 | 按 ROE/GDPR 处理 PII；记录合法依据 |
| CVE 富化 | NVD/EPSS/KEV/Shodan API 调用 | 目标侧无 | 仅将暴露面映射到*范围内*资产 |

## 深入阅读

- references/subdomain-discovery.md — 被动来源 + CT 日志、puredns/massdns 解析、alterx 排列、ASN→CIDR→PTR 扩展、通配符处理。
- references/attack-surface-mapping.md — httpx 富化（`-td -favicon -jarm -asn`）、katana 无头/已认证爬取、gau/wayback 归档挖掘、JS 端点 + 密钥提取、对存活集合的 nuclei 分类。
- references/subdomain-takeover.md — 悬空 DNS 理论、can-i-take-over-xyz 指纹、subzy/baddns/nuclei 检测、2024-2025 已删除 S3 → CI/CD 供应链转向、NS 委派接管。
- references/cloud-saas-recon.md — cloud_enum 多云、AADInternals/MicroBurst 的 Azure 租户 + blob 侦察（含 2025 年 6 月的 Get-AADIntTenantDomains 补丁）、GrayhatWarfare、使用 trufflehog/gitleaks/noseyparker 的 GitHub/GitLab dorking。
- references/breach-credential-intel.md — theHarvester 4.x、HIBP API v3（ALIEN TXTBASE）、DeHashed、窃密木马日志情报（Snowflake 式陈年凭据）、用户名/邮箱格式推导、密码模式建模。
- references/cve-exploit-intel.md — NVD 2.0 API 与 2026 年选择性富化转向、EPSS v4、CISA KEV、Shodan InternetDB、searchsploit/nuclei、KEV×EPSS×暴露面优先级排序栈。

---

> 来源：[offensive-claude](https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/recon-osint/SKILL.md)
> 作者：hypnguyen1209；许可证：MIT
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
> 上游 references/scripts 未随本技能导入；需要时请查看 source 中的同目录文件。
