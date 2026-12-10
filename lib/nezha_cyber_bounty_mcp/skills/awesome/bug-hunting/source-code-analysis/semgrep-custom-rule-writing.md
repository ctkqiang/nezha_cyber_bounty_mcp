---
name: semgrep-custom-rule-writing
title: Semgrep 自定义规则编写
description: 编写自定义 Semgrep 规则，以在源代码审查期间识别组织特有的逻辑缺陷、不当的密码学使用或缺失的授权检查。本技能侧重于超越默认规则集，定位复杂漏洞。
platforms: [all]
severity_hint: 按实际影响评估（原难度：intermediate）
tags: [semgrep, sast, source-code-review, static-analysis, custom-rules, bug-hunting]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/source-code-analysis/semgrep-custom-rule-writing/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# Semgrep 自定义规则编写

## 使用场景
- 在白盒渗透测试或源代码审查中，寻找通用 SAST 工具无法检测的定制漏洞时。
- 为组织特有的反模式建立规则并进行狩猎（例如，调用内部 API 时未传递认证上下文）。


## 前置条件
- 来自漏洞赏金项目的授权范围与目标 URL
- 已安装 Burp Suite Professional（或 Community）并配置浏览器代理
- 熟悉 OWASP Top 10 与常见 Web 漏洞类别
- 用于模糊测试与枚举的 SecLists 字典

## 工作流程

### 阶段 1：理解 Semgrep 模式

```yaml
# 概念：Semgrep 语法规则：
  - id: simple-eval-detection
    pattern: eval(...)
    message: "Avoid using eval() as it can lead to code injection."
    languages: [javascript, python]
    severity: ERROR
```

### 阶段 2：使用元变量

```yaml
# rules:
  - id: python-exec-with-variable
    pattern: exec($X)
    message: "Using exec() on variable $X is dangerous."
    languages: [python]
    severity: WARNING
```

### 阶段 3：Pattern-Inside 与 Pattern-Not（上下文匹配）

```yaml
# rules:
  - id: missing-auth-check-flask
    patterns:
      - pattern-inside: |
          @app.route(...)
          def $FUNC(...):
            ...
      - pattern: return $RENDER(...)
      - pattern-not-inside: |
          @login_required
          def $FUNC(...):
            ...
      - pattern-not-inside: |
          if current_user.is_authenticated:
            ...
    message: "Flask route missing @login_required or explicit authentication check."
    languages: [python]
    severity: ERROR
```

### 阶段 4：通过 Semgrep CLI 测试规则

```bash
# # semgrep --config custom-rules.yml src/
```

#### 决策点 🔀
```mermaid
flowchart TD
    A[识别模式] --> B{编写规则？}
    B -->|是| C[测试规则]
    B -->|否| D[收窄范围]
    C --> E[执行扫描]
```

## 🔵 蓝队检测与防御
- **CI/CD 集成流水线校验**：**集中式规则仓库**：**开发者教育**：关键概念
| 概念 | 描述 |
|---------|-------------|
## 输出格式
```
Semgrep 自定义规则编写 — 评估报告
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


## 💰 行业赏金支付统计（2024-2025）

| 公司/平台 | 总支付额 | 单笔最高 | 年份 |
|-----------------|------------|---------------|------|
| **Google VRP** | $17.1M | $250,000（CVE-2025-4609 Chrome 沙箱逃逸） | 2025 |
| **Microsoft** | $16.6M |（未披露） | 2024 |
| **Google VRP** | $11.8M | $100,115（Chrome MiraclePtr 绕过） | 2024 |
| **HackerOne（所有项目）** | $81M | $100,050（加密公司） | 2025 |
| **Meta/Facebook** | $2.3M | 最高 $300K（移动端代码执行） | 2024 |
| **Crypto.com（HackerOne）** | $2M 项目 | 最高 $2M | 2024 |
| **1Password（Bugcrowd）** | 最高 $1M | $1M（Bugcrowd 历史最高） | 2024 |
| **Samsung** | 最高 $1M | $1M（严重移动端漏洞） | 2025 |

**关键结论**：仅 Google 在 2025 年就支付了 $17.1M —— 同比增长 40%。Microsoft 支付了 $16.6M。
行业的支付在增加，而非减少。HackerOne 上的平均严重漏洞赏金：$3,700（2023 年）。


## 📚 共享资源
> 关于适用于所有漏洞类别的跨领域方法论，请参阅：
> - [`_shared/references/elite-chaining-strategy.md`](../_shared/references/elite-chaining-strategy.md) — 漏洞利用链方法论与高赏金链式组合模式
> - [`_shared/references/elite-report-writing.md`](../_shared/references/elite-report-writing.md) — 面向 HackerOne 优化的报告写作、CWE 快速参考
> - [`_shared/references/real-world-bounties.md`](../_shared/references/real-world-bounties.md) — 按漏洞类别整理的已披露真实赏金案例

## 参考资料
- Semgrep：[Writing Rules Documentation](https://semgrep.dev/docs/writing-rules/rule-syntax/)
- GitHub Security Lab：[Using Semgrep to find vulnerabilities](https://securitylab.github.com/research/semgrep-rule-writing/)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/source-code-analysis/semgrep-custom-rule-writing/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
