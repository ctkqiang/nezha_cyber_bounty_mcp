---
name: JWT Authentication — Complete Deep Dive
title: JWT 认证 —— 完整深度剖析
description: 完整的 PortSwigger 深度剖析，包含针对每一种实验变体的精确 Payload，并涵盖零日技术
platforms: [all]
severity_hint: 按实际影响评估（原难度：advanced）
tags: [portswigger, deep-dive, exploitation, zero-day, lab-solutions]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/deep-dive-labs/jwt-labs/SKILL.md
license: Apache-2.0（仓库 LICENSE）
author: 未署名（上游仓库）
---

# JWT 认证 —— 完整深度剖析

> **深度剖析实验手册** —— 覆盖每一种 PortSwigger 实验变体，包含精确 Payload、
> 绕过技术与零日扩展。🟢 学徒 🟡 从业者 🔴 专家

## 使用场景
- BSCP 认证备考
- 真实环境漏洞赏金狩猎
- 构建漏洞利用链
- 理解绕过技术

## 前置条件
- Burp Suite Professional
- Burp Collaborator / interactsh
- 已配置代理的浏览器


## 工作流程
### 阶段 1：侦察
- 识别输入向量、参数与应用行为。
### 阶段 2：利用
- 应用标准实验 Payload。
### 阶段 3：零日升级
- 对过滤器进行模糊测试、绕过 WAF，并与其他漏洞组合。

## 实验手册

### 实验 1：未验证签名 🟢 学徒
解码 JWT，将 `sub` 改为 `administrator`，重新编码（无需签名 —— 服务器不验证签名）。
---

### 实验 2：签名验证存在缺陷 🟢 学徒
完全移除签名部分。服务器仅在签名存在时才检查签名。
---

### 实验 3：弱签名密钥 🟡 从业者
```bash
hashcat -a 0 -m 16500 JWT_TOKEN /usr/share/wordlists/rockyou.txt
```
破解 HS256 密钥 → 伪造任意令牌。
---

### 实验 4：jwk 头部注入 🟡 从业者
生成 RSA 密钥，用它签名令牌，并在 `jwk` 头部参数中嵌入公钥。服务器使用嵌入的密钥进行验证。
---

### 实验 5：jku 头部注入 🟡 从业者
在利用服务器上托管 JWK Set，将 `jku` 头部设置为你自己的 URL。服务器会获取你的密钥。
---

### 实验 6：kid 头部路径穿越 🟡 从业者
```json
{"kid":"../../../dev/null","alg":"HS256"}
```
使用空字符串签名（即 `/dev/null` 的内容）。服务器使用文件内容作为验证密钥。
---

### 实验 7：算法混淆 🔴 专家
获取服务器的 RSA 公钥 → 将 `alg` 改为 `HS256` → 使用公钥作为 HMAC 密钥签名。
```bash
openssl s_client -connect TARGET:443 | openssl x509 -pubkey -noout > public.pem
# 使用 public.pem 作为 HS256 密钥签名伪造的 JWT
```
---

### 实验 8：无暴露密钥的算法混淆 🔴 专家
获取两个有效 JWT → 使用 `rsa_sign2n` 工具推导 RSA 公钥 → 然后执行算法混淆攻击。
---


## 蓝队检测
- 监控访问日志中的异常 Payload。
- 在适用处实施严格的输入校验与参数化查询。
- 创建覆盖通用攻击模式的 WAF 规则。

## 零日研究
当标准技术失败时：
1. 识别过滤器/WAF
2. 使用 Burp Intruder 自定义字典进行模糊测试
3. 在 GitHub/Twitter 上搜索新的绕过方法
4. 与其他漏洞组合以升级影响
5. 尝试编码变体：URL、双重 URL、unicode、hex


## 关键概念
| 概念 | 描述 |
|---------|-------------|
| PortSwigger 向量 | 针对各类漏洞的标准化方法。 |
| Payload 编码 | 修改 Payload 以绕过基础的字符串匹配型 WAF。 |


## 输出格式
```
漏洞深度剖析报告
==============================
目标向量：[端点]
绕过技术：[绕过原理说明]
使用的 Payload：[Payload]
影响说明：[影响]
```

## 🔵 蓝队
- 部署健壮的 WAF 规则以检测异常。
- 监控日志中的异常访问模式。

## 🛡️ 修复与缓解策略
- **输入校验：** 清洗并严格对所有输入进行类型检查。
- **最小权限：** 约束组件的执行边界。


## 📚 共享资源
> 关于适用于所有漏洞类别的跨领域方法论，请参阅：
> - [`_shared/references/elite-chaining-strategy.md`](../_shared/references/elite-chaining-strategy.md) — 漏洞利用链方法论与高赏金链式组合模式
> - [`_shared/references/elite-report-writing.md`](../_shared/references/elite-report-writing.md) — 面向 HackerOne 优化的报告写作、CWE 快速参考
> - [`_shared/references/real-world-bounties.md`](../_shared/references/real-world-bounties.md) — 按漏洞类别整理的已披露真实赏金案例

## 参考资料
- [PortSwigger 实验](https://portswigger.net/web-security/all-labs)
- [PayloadsAllTheThings](https://github.com/swisskyrepo/PayloadsAllTheThings)
- [HackTricks](https://book.hacktricks.xyz/)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/deep-dive-labs/jwt-labs/SKILL.md)
> 作者：未署名（上游仓库）；许可证：Apache-2.0（仓库 LICENSE）
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
