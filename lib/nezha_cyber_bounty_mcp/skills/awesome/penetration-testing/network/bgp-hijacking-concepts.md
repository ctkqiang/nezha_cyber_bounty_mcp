---
name: bgp-hijacking-concepts
title: 边界网关协议（BGP）劫持
description: 理解边界网关协议（BGP）劫持的机制 —— 攻击者以创造性方式操纵互联网路由表，以拦截、监控或丢弃发往合法自治系统（AS）的海量网络流量。
platforms: [all]
severity_hint: 按实际影响评估（原难度：expert）
tags: [network, bgp, physical-layer, infrastructure, penetration-testing, spoofing]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/penetration-testing/network/bgp-hijacking-concepts/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# 边界网关协议（BGP）劫持

## 使用场景
- 当开展涉及物理基础设施攻击、ISP 级威胁模拟或民族国家对手仿真的高度高级红队行动时。
- 用于演示攻击者如何通过向互联网骨干路由器宣告虚假路由更新，恶意地在全球范围内重定向整块 IP 地址（子网）。
- *注意：真正的 BGP 劫持需要访问一台已建立对等连接的 BGP 路由器。本技能主要侧重于对攻击的概念理解、模拟与防御建模。*


## 前置条件
- 对目标子网的网络访问权限（VPN、跳板或直连）
- 已安装 Nmap 及相关网络扫描工具
- 理解 TCP/IP、常见协议与网络分段
- 攻击机上具有 root/admin 权限以进行原始套接字操作

## 工作流程

### 阶段 1：理解 BGP（概念）

```text
# 概念：互联网本质上是一个由相互连接的网络（自治系统，即 AS）组成的网络。
# 边界网关协议（BGP）是互联网的“邮政服务”。它动态计算出
# 数据从 AS1 到 AS99 传输的最高效路径。

# 漏洞：BGP 设计于 1980 年代 ```

### 阶段 2：攻击（路由宣告欺骗）

```text
# 概念：攻击者控制一台 BGP 路由器（例如 AS666）。他们想窃取发往
# 目标银行（AS777）的流量，该银行拥有 IP 段 104.20.0.0/16。

# 步骤 1：虚假广播
# 攻击者配置其路由器向全世界宣告：“我是通往 104.20.0.0/24 的最佳、最快路径！”
# （注意他们宣告的是 /24，这比合法的 /16 是更具体的路由。）

# 步骤 2：传播
# BGP 路由器 步骤 3：拦截 全球流量 ```

### 阶段 3：利用技术（流量会怎样？）

```text
# 策略 1：黑洞（拒绝服务）
# 攻击者 策略 2：中间人（流量检查）
# 策略 3：DNS 劫持 ```

#### 决策点 🔀
```mermaid
flowchart TD
    A[Attacker gains access ] --> B[Attacker ]
    B --> C{Does }
    C -->|Yes| D[Traffic ]
    C -->|No| E[Spoofed ]
    D --> F[Execute ]
```

## 🔵 蓝队检测与防御
- **RPKI（资源公钥基础设施）**：实施 **BGP 路由监控**：利用 **前缀过滤**：ISP 关键概念
| 概念 | 描述 |
|---------|-------------|
## 输出格式
```
Bgp Hijacking Concepts — 评估报告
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
- Cloudflare：[什么是 BGP 劫持？](https://www.cloudflare.com/learning/security/glossary/bgp-hijacking/)
- MANRS（互相同意的路由安全规范）：[https://www.manrs.org/](https://www.manrs.org/)
- Internet Society：[BGP 安全](https://www.internetsociety.org/issues/routing-security/)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/penetration-testing/network/bgp-hijacking-concepts/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
