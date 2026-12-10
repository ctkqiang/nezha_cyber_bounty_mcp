# 安全框架映射

本 MCP 内置五套框架，用于威胁建模、报告补充与测试计划：

| 框架 | 版本/范围 | 用途 |
| --- | --- | --- |
| **MITRE ATT&CK** | Enterprise | 把漏洞映射到战术/技术，便于红队与检测沟通 |
| **STRIDE** | Microsoft | 按身份伪造/篡改/抵赖/泄露/拒绝服务/提权分类 |
| **PASTA** | 7 阶段 | 从业务目标到风险分析的过程化威胁建模 |
| **OWASP Top 10** | 2021 | Web 应用风险分类与检查表 |
| **NIST** | CSF 2.0 + SP 800-115 | 治理/识别/保护/检测/响应/恢复，以及测试阶段 |

这些映射是**辅助分析**，不替代人工判断，也不构成授权。

## 工具

| 工具 | 作用 |
| --- | --- |
| `framework_map` | 查询某个漏洞类型的五框架映射；不传漏洞类型时返回目录 |
| `threat_model` | 生成中文威胁建模（STRIDE/PASTA/OWASP/MITRE/NIST） |
| `report_enrich` | 给已有报告补充/刷新框架映射 |

### framework_map

```text
framework_map(vuln_class="sqli", framework="all")
framework_map(vuln_class="IDOR", framework="owasp")
framework_map()   # 返回目录
```

支持的漏洞类别（含别名）：

`sqli`、`xss`、`ssrf`、`idor`、`rce`、`file-upload`、`auth-bypass`、
`info-disclosure`、`csrf`、`business-logic`、`unauthorized-access`、
`deserialization`、`xxe`、`supply-chain`、`phishing`、`credential-access`、
`privilege-escalation`、`lateral-movement`、`persistence`、`evasion`、`dos`、`generic`。

### threat_model

```text
threat_model(
  asset="example.com 订单服务",
  platform="butian",
  frameworks=["stride","pasta","owasp","mitre","nist"],
  notes="Web + API + 云数据库"
)
```

要求已登记授权。输出中文 Markdown，包含：

1. STRIDE 六类问题；
2. PASTA 七阶段产出；
3. OWASP Top 10 2021 检查表；
4. MITRE ATT&CK 技术表；
5. NIST CSF 2.0 功能与 SP 800-115 阶段；
6. 建议测试顺序。

### report_enrich

```text
report_enrich(report_id="RPT-20261210-AB12CD", frameworks=["mitre","owasp","nist"])
```

报告 `report_draft` 默认会自动映射五框架；`report_preview` 会渲染
“安全框架映射”章节。`report_enrich` 用于旧报告或调整框架集合。

## STRIDE

| 类别 | 名称 | 关键问题 |
| --- | --- | --- |
| S | Spoofing（身份伪造） | 攻击者能否冒充用户/服务？ |
| T | Tampering（篡改） | 数据或配置能否被篡改？ |
| R | Repudiation（抵赖） | 操作能否被抵赖/审计缺失？ |
| I | Information Disclosure（信息泄露） | 敏感数据是否会泄露？ |
| D | Denial of Service（拒绝服务） | 可用性是否会被破坏？**仅分类，禁止执行 DDoS** |
| E | Elevation of Privilege（权限提升） | 能否获得更高权限？ |

## PASTA 七阶段

| 阶段 | 名称 | 产出 |
| --- | --- | --- |
| 1 | 定义目标 | 业务目标、合规边界、授权范围 |
| 2 | 定义技术范围 | 域名/API/App/云资产清单 |
| 3 | 应用分解 | 组件、数据流、信任边界 |
| 4 | 威胁分析 | STRIDE/MITRE 威胁清单 |
| 5 | 漏洞分析 | OWASP/技能库验证项 |
| 6 | 攻击建模 | 攻击树与最小 PoC 路径 |
| 7 | 风险与影响分析 | 影响、可能性、报告优先级 |

## OWASP Top 10（2021）

| 编号 | 类别 | 常见对应 |
| --- | --- | --- |
| A01 | Broken Access Control | IDOR、越权、CSRF、未授权访问 |
| A02 | Cryptographic Failures | 弱加密、密钥泄露 |
| A03 | Injection | SQLi、XSS、命令注入、SSTI |
| A04 | Insecure Design | 业务逻辑、竞态、文件上传（部分映射） |
| A05 | Security Misconfiguration | XXE、默认配置、Actuator |
| A06 | Vulnerable and Outdated Components | 依赖 CVE |
| A07 | Identification and Authentication Failures | 认证绕过、2FA、会话 |
| A08 | Software and Data Integrity Failures | 反序列化、供应链 |
| A09 | Security Logging and Monitoring Failures | 日志缺失/注入 |
| A10 | Server-Side Request Forgery | SSRF |

## MITRE ATT&CK

`framework_map` 会返回战术与技术 ID/名称，例如 SQL 注入：

```json
{
  "tactics": [
    { "id": "TA0001", "name": "Initial Access（初始访问）" },
    { "id": "TA0009", "name": "Collection（收集）" }
  ],
  "techniques": [
    { "id": "T1190", "name": "Exploit Public-Facing Application（利用面向公众的应用）" },
    { "id": "T1005", "name": "Data from Local System（本地系统数据）" }
  ]
}
```

注意：ATT&CK 技术用于描述攻击行为与检测映射，不构成攻击授权。

## NIST

### CSF 2.0

| 功能 | 名称 | 本项目动作 |
| --- | --- | --- |
| GV | Govern（治理） | 授权范围、合规边界、风险接受 |
| ID | Identify（识别） | 资产清单、平台归属、技能计划 |
| PR | Protect（保护） | 最小权限、输入校验、修复建议 |
| DE | Detect（检测） | 日志、监控、异常请求检测 |
| RS | Respond（响应） | 漏洞响应、报告与回执 |
| RC | Recover（恢复） | 修复验证、回归、复盘 |

### SP 800-115 测试阶段

| 阶段 | 本项目对应 |
| --- | --- |
| Planning | `scope_set` / `threat_model` / `pentest_plan` |
| Discovery | FOFA / Censys / 手工资产梳理 |
| Attack | 授权范围内的最小化验证 |
| Reporting | `report_draft` / `report_validate` / `submit_*` |

## 报告中的框架映射

`report_draft` 根据 `vuln_class` 自动生成：

```json
"frameworks": {
  "mitre": { "tactics": [], "techniques": [] },
  "stride": [],
  "pasta": [],
  "owasp": { "edition": "2021", "items": [] },
  "nist": { "csf": [], "sp_800_115": [] }
}
```

`report_preview` 示例：

```markdown
## 安全框架映射

**MITRE ATT&CK**：T1190 Exploit Public-Facing Application、T1078 Valid Accounts
战术：TA0001 Initial Access、TA0009 Collection

**STRIDE**：Information Disclosure（信息泄露）、Elevation of Privilege（权限提升）

**PASTA**：阶段 4 威胁分析；阶段 5 漏洞分析；阶段 6 攻击建模；阶段 7 风险与影响分析

**OWASP Top 10 2021**：A01 Broken Access Control

**NIST CSF 2.0**：ID Identify、PR Protect、DE Detect、RS Respond
**NIST SP 800-115**：Discovery、Attack、Reporting
```

## 边界

- 框架映射不改变授权范围与 BAN=DDoS；
- 不提供攻击执行，只提供分类、检查表与报告表达；
- ATT&CK/OWASP/NIST 名称版权归各自组织；
- 提交前仍需人工复核映射是否准确。
