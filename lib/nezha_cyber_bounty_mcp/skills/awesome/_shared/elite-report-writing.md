---
name: references
title: 📝 精英级报告撰写（前 1% 标准）
platforms: [all]
severity_hint: 按实际影响评估（原难度：未标注）
tags: []
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/_shared/references/elite-report-writing.md
license: Apache-2.0（仓库 LICENSE）
author: 未署名（上游仓库）
---

# 📝 精英级报告撰写（前 1% 标准）

> **"一份 500 美元的报告与一份 50,000 美元的报告之间的差别，在于写作的质量。"**
> — Vickie Li，《Bug Bounty Bootcamp》

## 标题格式

`[VulnType] in [Component] Allows [BusinessImpact]`

- ❌ "XSS Found" → 这没有向审核员传达任何信息
- ✅ "Stored XSS in /admin/comments Allows Session Hijacking of All Moderators"

## 报告结构（针对 HackerOne 优化）

1. **摘要**（2-4 句 — 审核员最初只读这一段）：哪里坏了、怎么坏的、最坏情况是什么。
2. **CVSS 4.0 向量** — 必须站得住脚；CVSS 评分错误会摧毁可信度。
3. **攻击场景** — 3-5 句，从攻击者视角叙述。
4. **影响** — 必须包含至少一个真实数字："影响 420 万用户"，而不是"影响大量用户"。
5. **复现步骤** — 确定性。一个从未见过该漏洞的初级开发者能够精确复现。
6. **PoC** — 复制粘贴即可运行。不要占位符。匹配确切的 HTTP 方法。
7. **修复建议** — 不要说"对输入进行净化"。给出确切的代码修复，修复前/修复后。
8. **CWE + 参考资料** — SSRF→CWE-918，IDOR→CWE-639，SQLi→CWE-89，XSS→CWE-79。

## 报告提交前验证（5 项检查）

1. 🔍 **幻觉检测器** — 核实端点、CVE 与代码路径是真实存在的
2. 🤖 **AI 写作痕迹检查** — 删除 "Certainly!"、"It's worth noting" 以及空泛措辞
3. 🧪 **PoC 可复现性** — Payload 语法在该上下文中有效吗？前置条件是否已说明？
4. 📋 **重复检测** — 这是扫描器通用型发现吗？是否属于已知的公开披露？
5. 📈 **影响合理性** — 严重程度与技术能力相匹配吗？有没有夸大？

## CWE 快速参考

| 漏洞 | CWE | OWASP 类别 |
|---|---|---|
| SQL Injection | CWE-89 | A03:2021 Injection |
| XSS（所有类型） | CWE-79 | A03:2021 Injection |
| SSRF | CWE-918 | A10:2021 SSRF |
| IDOR | CWE-639 | A01:2021 Broken Access Control |
| CSRF | CWE-352 | A01:2021 Broken Access Control |
| 路径遍历 | CWE-22 | A01:2021 Broken Access Control |
| 命令注入 | CWE-78 | A03:2021 Injection |
| 反序列化 | CWE-502 | A08:2021 Software Integrity |
| XXE | CWE-611 | A05:2021 Security Misconfiguration |
| 开放重定向 | CWE-601 | A01:2021 Broken Access Control |

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/_shared/references/elite-report-writing.md)
> 作者：未署名（上游仓库）；许可证：Apache-2.0（仓库 LICENSE）
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
