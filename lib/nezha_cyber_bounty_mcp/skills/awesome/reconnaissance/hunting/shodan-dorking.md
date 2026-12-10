---
name: shodan-dorking
title: Shodan Dorking（Shodan 搜索语法）
description: 利用面向互联网连接设备的搜索引擎 Shodan，通过高级搜索查询（dorks）发现暴露的资产、存在漏洞的端口、默认凭据以及特定的基础设施配置。
platforms: [all]
severity_hint: 按实际影响评估（原难度：beginner）
tags: [shodan, osint, reconnaissance, asset-discovery, dorking, iot]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/reconnaissance/hunting/shodan-dorking/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# Shodan Dorking

## 使用场景
- 在渗透测试或赏金项目的被动侦察阶段，用于在不直接与目标服务器交互的情况下识别组织的公开攻击面。
- 大规模搜寻特定漏洞、暴露的工业控制系统（ICS）或易于利用的服务（例如开放的 RDP、未认证的数据库）。


## 前置条件
- 已定义目标 IP 范围、域名或组织范围
- 已安装侦察工具（Shodan CLI、Censys、Nmap）
- 被动侦察服务的 API 密钥（Shodan、VirusTotal、SecurityTrails）
- 理解被动侦察与主动侦察的区别以及法律边界

## 工作流程

### 阶段 1：基础过滤器与组织搜索

```bash
# shodan search org:"Target Company Inc"

# shodan search ssl.cert.subject.cn:"target.com"
```

### 阶段 2：搜寻存在漏洞的服务

```text
# "MongoDB Server Information" port:27017 -authentication

# port:9200 "status": 200 "cluster_name"
```

### 阶段 3：硬件与物联网设备发现

```text
# superbly "default password" port:80 "admin:admin"

# neutrally port:502
```

### 阶段 4：利用 CVE 专项 Dork

```text
# properly "Server: Microsoft-IIS/10.0" "Set-Cookie: MS-Exchange"

# "X-Forwarded-For" "Apache-Coyote"
```

#### 决策点 🔀
```mermaid
flowchart TD
    A[Construct Dork ] --> B{Results Found ]}
    B -->|Yes| C[Verify ]
    B -->|No| D[Broaden Scope ]
    C --> E[Document Asset ]
```

## 🔵 蓝队检测与防御
- **隐藏服务器 Banner**：**网络防火墙（VPC）**：**监控 Shodan IP 范围**：关键概念
| 概念 | 描述 |
|---------|-------------|
## 输出格式
```
Shodan Dorking — 评估报告
============================================================
目标：[目标标识]
评估人员：[操作员姓名]
日期：[评估日期]
范围：[授权范围]
MITRE ATT&CK：[相关技术 ID]

发现摘要：
  [发现 1]：[严重程度] — [简要描述]
  [发现 2]：[严重程度] — [简要描述]

详细结果：
  阶段 1：[阶段名称]
    - 结果：[结果]
    - 证据：[截图/日志引用]
    - 影响：[业务影响评估]

  阶段 2：[阶段名称]
    - 结果：[结果]
    - 证据：[截图/日志引用]
    - 影响：[业务影响评估]

风险评级：[严重/高/中/低/信息]
建议：
  1. [立即修复步骤]
  2. [长期加固措施]
  3. [监控/检测改进]
```


## 📚 共享资源
> 关于适用于所有漏洞类别的跨领域方法论，请参阅：
> - [`_shared/references/elite-chaining-strategy.md`](../_shared/references/elite-chaining-strategy.md) — 漏洞利用链方法论与高赏金链式组合模式
> - [`_shared/references/elite-report-writing.md`](../_shared/references/elite-report-writing.md) — 面向 HackerOne 优化的报告写作、CWE 快速参考
> - [`_shared/references/real-world-bounties.md`](../_shared/references/real-world-bounties.md) — 按漏洞类别整理的已披露真实赏金案例

## 参考资料
- Shodan Help：[搜索查询语法](https://help.shodan.io/the-basics/search-query-fundamentals)
- OSINT Framework：[OSINT 工具](https://osintframework.com/)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/reconnaissance/hunting/shodan-dorking/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
