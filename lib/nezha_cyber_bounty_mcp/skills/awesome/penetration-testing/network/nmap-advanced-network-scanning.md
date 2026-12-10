---
name: nmap-advanced-network-scanning
title: Nmap 高级网络扫描
description: 使用 Nmap 进行高级网络扫描与服务枚举，服务于渗透测试与安全评估。在开展网络侦察、端口扫描、服务版本探测、操作系统指纹识别与漏洞扫描时使用本技能。涵盖隐蔽扫描、防火墙规避、NSE 脚本使用以及面向基础设施渗透测试的网络测绘。
platforms: [all]
severity_hint: 按实际影响评估（原难度：beginner）
tags: [nmap, network-scanning, port-scanning, service-enumeration, os-fingerprinting, vulnerability-scanning, pentest]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/penetration-testing/network/nmap-advanced-network-scanning/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# Nmap 高级网络扫描

## 使用场景
- 作为网络渗透测试的第一步
- 在绘制网络拓扑并识别存活主机时
- 在枚举目标上运行的服务与版本时
- 在为选择漏洞利用而进行操作系统指纹识别时
- 在通过 NSE 运行漏洞脚本时


## 前置条件
- 对目标子网的网络访问（VPN、跳板机或直接连接）
- 已安装 Nmap 及相关网络扫描工具
- 理解 TCP/IP、常见协议与网络分段
- 攻击机上具备 root/管理员权限以便进行原始套接字操作

## 工作流程

### 阶段 1：主机发现

```bash
# Ping 扫描（查找存活主机）
nmap -sn 10.10.10.0/24 -oA host_discovery

# ARP 扫描（同一子网，最可靠）
nmap -PR -sn 10.10.10.0/24

# 不使用 ping（绕过 ICMP 封锁）
nmap -Pn -sn 10.10.10.0/24

# 对常见端口进行 TCP SYN ping
nmap -PS22,80,443,445 -sn 10.10.10.0/24

# 多个网段
nmap -sn 10.10.10.0/24 192.168.1.0/24 172.16.0.0/16
```

### 阶段 2：端口扫描

```bash
# 快速扫描前 100 个端口
nmap -F 10.10.10.100

# 完整 TCP 扫描（全部 65535 个端口）
nmap -p- 10.10.10.100

# 常见渗透测试扫描（SYN 扫描 + 版本 + 脚本 + 操作系统）
sudo nmap -sS -sV -sC -O -p- 10.10.10.100 -oA full_scan

# UDP 扫描（缓慢但重要）
sudo nmap -sU --top-ports 200 10.10.10.100

# 速度优化的完整扫描
nmap -p- --min-rate 10000 -T4 10.10.10.100

# 隐蔽 SYN 扫描（以 root 运行时默认）
sudo nmap -sS -p- 10.10.10.100

# Connect 扫描（无需 root）
nmap -sT -p- 10.10.10.100

# 使用 Masscan 进行超快速初扫（随后用 Nmap 获取细节）
masscan 10.10.10.0/24 -p1-65535 --rate=10000 -oJ masscan_results.json
# 解析结果并送入 Nmap 进行服务探测
```

### 阶段 3：服务与版本探测

```bash
# 版本探测
nmap -sV -p 22,80,443,445,3306,8080 10.10.10.100

# 激进式版本探测
nmap -sV --version-intensity 5 -p- 10.10.10.100

# 操作系统探测
sudo nmap -O 10.10.10.100

# 组合扫描（版本 + 操作系统 + 默认脚本）
sudo nmap -A -p- 10.10.10.100 -oA aggressive_scan
```

### 阶段 4：NSE 漏洞脚本

```bash
# 运行默认脚本
nmap -sC -p 22,80,445 10.10.10.100

# 漏洞扫描
nmap --script vuln -p 22,80,445 10.10.10.100

# 特定漏洞检查
nmap --script smb-vuln-ms17-010 -p 445 10.10.10.100  # EternalBlue
nmap --script ssl-heartbleed -p 443 10.10.10.100       # Heartbleed
nmap --script http-shellshock -p 80 10.10.10.100       # Shellshock

# SMB 枚举
nmap --script smb-enum-shares,smb-enum-users,smb-os-discovery -p 445 10.10.10.100

# HTTP 枚举
nmap --script http-enum,http-headers,http-methods,http-title -p 80,443 10.10.10.100

# DNS 枚举
nmap --script dns-brute -p 53 ns1.target.com

# Banner 抓取
nmap --script banner -p 21,22,25,80,110,143,443 10.10.10.100
```

### 阶段 5：防火墙规避

```bash
# 分片数据包
nmap -f -p 80,443 10.10.10.100

# 指定 MTU
nmap --mtu 24 -p 80,443 10.10.10.100

# 诱饵扫描
nmap -D RND:10 -p 80 10.10.10.100

# 源端口操纵
nmap --source-port 53 -p 80 10.10.10.100

# 追加随机数据
nmap --data-length 200 -p 80 10.10.10.100

# MAC 地址伪造
nmap --spoof-mac 0 -p 80 10.10.10.100

# 空闲僵尸扫描
nmap -sI zombie_host:port target_host
```

## 🔵 蓝队检测
- **IDS 规则**：检测 SYN 扫描、版本探测与 NSE 脚本活动
- **速率限制**：对来自单一来源的快速端口扫描发出告警
- **防火墙日志**：监控连续的端口连接尝试
- **蜜罐**：在未使用的 IP 上部署网络蜜罐以检测扫描

## 关键概念
| 概念 | 描述 |
|---------|-------------|
| SYN 扫描（-sS） | 半开放扫描，更隐蔽，需要 root |
| Connect 扫描（-sT） | 完整 TCP 连接，无需 root |
| UDP 扫描（-sU） | 扫描 UDP 端口，非常缓慢 |
| NSE | 用于扩展功能的 Nmap 脚本引擎 |
| 操作系统指纹识别 | 识别目标操作系统 |

## 输出格式
```
网络扫描报告
====================
目标：10.10.10.0/24
存活主机：42/254
开放端口摘要：
  22/tcp（SSH）：15 台主机
  80/tcp（HTTP）：23 台主机  
  443/tcp（HTTPS）：18 台主机
  445/tcp（SMB）：8 台主机（其中 2 台易受 MS17-010 影响！）
  3389/tcp（RDP）：5 台主机

关键发现：
1. 10.10.10.50 - 易受 MS17-010（EternalBlue）影响
2. 10.10.10.100 - 启用了匿名 FTP 访问
3. 10.10.10.75 - 过时的 OpenSSH 7.2（CVE-2016-6515）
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
- Nmap：[Official Reference Guide](https://nmap.org/book/man.html)
- NSE：[Script Documentation](https://nmap.org/nsedoc/)
- HackTricks：[Pentesting Network](https://book.hacktricks.xyz/generic-methodologies-and-resources/pentesting-network)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/penetration-testing/network/nmap-advanced-network-scanning/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
