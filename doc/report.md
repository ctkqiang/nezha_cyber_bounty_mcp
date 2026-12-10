# 报告与七道门

报告是赏金流程的核心产物。项目把报告生命周期拆成：

```text
drafted → validated → prepared → awaiting_manual → submitted
```

任何一步都可以 `archived`（人工归档）。

## 报告编号与存储

- 编号：`RPT-YYYYMMDD-XXXXXX`（随机 6 位十六进制）；
- 存储：`~/.nezha-cyber-bounty-mcp/reports/<id>.json`（0600）；
- 编号用于路径前先做白名单校验，防止路径穿越；
- 写入采用临时文件 + rename，避免半写。

## report_draft

必填：

| 字段 | 说明 |
| --- | --- |
| `platform` | butian/cnvd/tencent/xiaomi/kuaishou 等 |
| `asset` | 资产或业务名称 |
| `title` | 资产 + 漏洞类型 + 影响 |
| `vuln_class` | SQL 注入/IDOR/SSRF/业务逻辑等 |
| `summary` | 3-5 句概述 |
| `steps` | 编号步骤 + 请求/响应 |
| `impact` | 具体后果 |

可选：

- `target_url`：用于授权核对与去重；
- `severity`：低危/中危/高危/严重；
- `cvss_vector`：自动计算分数与等级；
- `remediation`：默认给通用建议；
- `evidence`：请求记录/截图说明；
- `parameter`：去重指纹；
- `goal_id`：自动关联目标。

构建器会自动：

1. 校验必填字段；
2. 解析 CVSS；
3. 按漏洞类别关联技能；
4. 生成 SHA256 指纹；
5. 落库为 `drafted`。

## 安全框架映射

`report_draft` 会根据 `vuln_class` 自动生成五框架映射：

```json
"frameworks": {
  "mitre": { "tactics": [], "techniques": [] },
  "stride": [],
  "pasta": [],
  "owasp": { "edition": "2021", "items": [] },
  "nist": { "csf": [], "sp_800_115": [] }
}
```

- `report_preview` 会渲染“安全框架映射”章节；
- `report_enrich(report_id, frameworks=[...])` 可为旧报告补充/刷新；
- 支持 MITRE ATT&CK、STRIDE、PASTA、OWASP Top 10 2021、
  NIST CSF 2.0 与 SP 800-115；
- 映射是辅助分析，不改变授权范围与 BAN=DDoS。

详见[安全框架映射](frameworks.md)。

## 七道门

`report_validate` 逐门返回 `pass/warn/fail`：
| 门 | 规则 | fail 示例 |
| --- | --- | --- |
| 授权范围 | 授权有效；target_url 在范围内 | 未登记授权 |
| 标题质量 | 禁止疑似/可能；至少 8 字 | 「疑似存在越权」 |
| 复现步骤 | 至少 40 字；≥2 编号步骤或 3 行 | 「随便试试」 |
| 影响证明 | 至少 20 字；禁止暂无/不知道 | 「暂无」 |
| 证据 | 至少 8 字；禁止 TODO | TODO |
| 严重性评分 | CVSS 合法；人工定级与 CVSS 一致 | 非法向量 |
| 合规与封禁 | 步骤不含流量工具命令；平台存在 | `hping3 --flood` |
| 本地去重 | 指纹不与历史报告重复 | 重复报告 |

通过且状态为 `drafted` 时自动置为 `validated`。

### 常见修复

```text
# 标题
❌ 疑似存在越权
✅ example.com 订单接口存在 IDOR 可读取他人订单

# 影响
❌ 可能有影响
✅ 可读取任意用户订单、手机号与地址，涉及全量订单数据

# 步骤
1. 登录测试账号 A，GET https://api.example.com/orders/1001
2. 替换为账号 B 的订单号 1002，重放请求
3. 响应 200 并返回账号 B 的手机号与地址
```

## CVSS 3.1

`cvss_calc` 支持完整向量：

```text
CVSS:3.1/AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:H  → 9.8 严重
CVSS:3.1/AV:N/AC:L/PR:N/UI:R/S:C/C:L/I:L/A:N  → 6.1 中危
CVSS:3.1/AV:N/AC:L/PR:L/UI:N/S:U/C:H/I:N/A:N  → 6.5 中危
```

报告会保存 `cvss_vector`、`cvss_score` 与人工定级；不一致时给警告。

## 去重

指纹：

```text
SHA256(platform | asset | vuln_class | path | parameter)[0,16]
```

- `dedupe_check` 支持按 `report_id` 或字段计算；
- 只查本地报告，平台侧历史仍需人工搜索；
- 重复时 `report_validate` 的「本地去重」门失败。

## 预览与导出

```text
report_preview(report_id)                 # Markdown 全文
report_export(report_id, format="markdown")  # exports/<id>.md
report_export(report_id, format="email")     # exports/<id>.eml（CNVD）
```

- 导出文件 0600；
- 不会自动发送邮件；
- email 仅对 `supports_email=true` 的平台开放（CNVD）。

## 提交包

`submit_prepare` 生成：

```json
{
  "kind": "nezha_report_fill",
  "report_id": "RPT-...",
  "platform": "butian",
  "submit_url": "https://www.butian.net/",
  "auto_submit": false,
  "field_labels": {
    "title": "漏洞名称",
    "asset": "所属项目/域名",
    "vuln_class": "漏洞类型",
    "severity": "危害等级",
    "summary": "漏洞简述",
    "steps": "复现步骤",
    "impact": "漏洞影响",
    "remediation": "修复建议",
    "evidence": "证明截图/请求记录"
  },
  "values": { "...": "..." },
  "instructions": ["..."]
}
```

消费方：

1. 内置扩展：领取 `fill_form` 命令，按中文标签填表；
2. 外部浏览器 MCP：直接使用 `browser_payload`；
3. 人工：复制 `values` 到平台表单。

## 提交状态机

| 状态 | 含义 |
| --- | --- |
| `drafted` | 草稿 |
| `validated` | 通过七道门 |
| `prepared` | 提交包已生成 |
| `awaiting_manual` | 等待人工确认/扩展点击 |
| `submitted` | 已收到回执 |
| `archived` | 人工归档 |

`submit_status` 返回当前状态、提交回执与桥接命令执行结果。

## 平台注意事项

- **补天**：重复率敏感；先搜历史；公益 SRC 需影响明确；
- **CNVD**：可独立复现；写明版本/网络条件；可用 `.eml` 邮件；
- **企业 SRC**：先确认资产归属；按业务线选择项目；
- 所有平台：禁止 DDoS/压测内容；PII 必须打码。

## 安全

- 报告只存本地，不自动上传；
- 导出/提交前人工复核；
- 报告中的凭证、Cookie、PII 必须脱敏；
- 提交动作受授权范围与七道门双重约束。
