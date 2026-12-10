---
name: vlan-hopping-attacks
title: VLAN 跳跃攻击
description: 执行 VLAN 跳跃攻击以绕过二层网络分段限制。利用错误配置的交换机端口，通过动态中继协议（DTP）进行交换机欺骗，以及双标签（802.1Q），从而无条件访问隔离网络。
platforms: [all]
severity_hint: 按实际影响评估（原难度：intermediate）
tags: [network, vlan, vlan-hopping, dtp, yersinia, 802.1q, penetration-testing]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/penetration-testing/network/vlan-hopping-attacks/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# VLAN 跳跃攻击

## 使用场景
- 在进行内部网络渗透测试时，全面验证显式实施的 VLAN 分段是否在本质上限制网络流量，以访问敏感的特定隔离网络（例如：工作流程

### 阶段 1：理解 VLAN 跳跃（概念）

```text
# 概念：虚拟局域网（VLAN）隔离网络流量 攻击 ```

### 阶段 2：交换机欺骗（动态中继协议）

```bash
# 概念：Cisco 1. 具体启动 Yersinia GUI yersinia -G

# 2. 选择 ```

### 阶段 3：双标签（802.1Q 漏洞利用）

```text
# 概念：如果 1. 数据包 ```

### 阶段 4：验证跳跃

```bash
# 概念：验证 ```

#### 决策点 🔀
```mermaid
flowchart TD
    A[定位目标交换机端口 ] --> B[测试 DTP 协商 ]
    B --> C{交换机接受 ```


## 前置条件
- 可访问目标子网的网络（VPN、pivot 或直接连接）
- 已安装 Nmap 及相关网络扫描工具
- 理解 TCP/IP、常见协议与网络分段
- 在攻击机上拥有 root/管理员权限以进行原始套接字操作

## 🔵 蓝队检测与防御
- **显式接入端口**：**VLAN 修剪与安全**：关键概念
| 概念 | 描述 |
|---------|-------------|
| DTP | Dynamic Trunking Protocol |
| 802.1Q | 该 |
## 输出格式
```
红队执行协议：VLAN 安全规避
==================================================
目标基础设施：`Access Switch 04`
漏洞：动态中继协议（DTP）已启用
严重程度：高危（CVSS 7.2）

描述：
在操作期间：
```bash
yersinia dtp -attack 1 -interface eth1
```
影响：
该 ```

## 🛡️ 修复与缓解策略
- **输入验证：** 对所有输入进行清洗与严格的类型检查。
- **最小权限：** 约束组件的执行边界。


## 📚 共享资源
> 关于适用于所有漏洞类别的跨领域方法论，请参阅：
> - [`_shared/references/elite-chaining-strategy.md`](../_shared/references/elite-chaining-strategy.md) — 漏洞利用链方法论与高赏金链式组合模式
> - [`_shared/references/elite-report-writing.md`](../_shared/references/elite-report-writing.md) — 面向 HackerOne 优化的报告写作、CWE 快速参考
> - [`_shared/references/real-world-bounties.md`](../_shared/references/real-world-bounties.md) — 按漏洞类别整理的已披露真实赏金案例

## 参考资料
- Cisco：[VLAN Security White Paper](https://www.cisco.com/c/en/us/support/docs/switches/catalyst-6500-series-switches/10558-21.html)
- Yersinia 项目：[Yersinia Network Tool](https://github.com/tomac/yersinia)
- SANS：[VLAN Hopping Explained](https://www.sans.org/white-papers/1149/)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/penetration-testing/network/vlan-hopping-attacks/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
