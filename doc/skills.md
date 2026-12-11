# 技能库

当前共 **246 个技能**：

- 14 个内置中文技能（项目原创）；
- 194 个 `awesome-offensive-security-skills` 中文逐句翻译
  （191 个 `SKILL.md` + 3 个共享参考）。

技能在运行时从以下目录读取：

```text
lib/nezha_cyber_bounty_mcp/skills/
├── general.md
├── sqli.md
├── xss.md
├── ...
├── report-writing.md
└── awesome/
    ├── _shared/
    ├── ai-red-teaming/
    ├── bug-hunting/
    ├── penetration-testing/
    └── ...
```

## Front matter

每个技能由 YAML front matter + Markdown 正文组成：

```markdown
---
name: xss-reflected-stored-dom
title: XSS 检测与利用
description: 检测并利用反射型、存储型与 DOM 型 XSS……
platforms: [all]
severity_hint: 按实际影响评估（原难度：intermediate）
tags: [xss, dom-xss, waf-bypass]
source: https://github.com/.../SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# XSS 检测与利用

## 使用场景
...
```

字段：

| 字段 | 必填 | 说明 |
| --- | --- | --- |
| `name` | 是 | 技能名（可与 slug 不同） |
| `title` | 是 | 中文标题 |
| `description` | 否 | 索引/搜索用 |
| `platforms` | 是 | 内置用平台列表；翻译用 `[all]` |
| `severity_hint` | 否 | 严重性参考 |
| `tags` | 否 | 搜索关键词 |
| `source` | 否 | 上游 URL（翻译必填） |
| `license` | 否 | 许可证（翻译必填） |
| `author` | 否 | 作者（翻译必填） |

## 加载器行为

`Skills::Loader`：

- 递归扫描 `skills/**/*.md`；
- 顶层文件 id = 文件名（如 `sqli`）；
- 嵌套文件 id = 相对路径（如
  `awesome/bug-hunting/web-vulnerabilities/xss-reflected-stored-dom`）；
- `find` 支持 id 或 name；
- `search` 覆盖 id/title/description/tags/正文；
- `related` 按漏洞类别匹配 id/name/title/description/tags；
- `playbook_sources` 总是加入 `general`，并限制匹配数量（默认 6），
  避免 246 个技能把 `pentest_plan` 输出撑爆；
  full-offensive 模式下改为全量技能（上游「最大深度」语义）。

## 内置 14 个技能

| id | 主题 |
| --- | --- |
| `general` | 授权、BAN=DDoS、流程、平台差异 |
| `sqli` | SQL 注入 |
| `xss` | 跨站脚本 |
| `ssrf` | 服务端请求伪造 |
| `idor` | 越权与 IDOR |
| `rce` | 远程代码执行 |
| `file-upload` | 文件上传 |
| `auth-bypass` | 认证绕过与会话 |
| `info-disclosure` | 敏感信息泄露 |
| `csrf` | CSRF |
| `business-logic` | 业务逻辑/资金 |
| `unauthorized-access` | 未授权访问 |
| `report-writing` | 补天/CNVD/SRC 报告规范 |
| `full-offensive` | 全自动攻势模式（--full-offensive） |

## 上游 232 个翻译

按类别：

| 类别 | 数量 |
| --- | --- |
| `bug-hunting`（API、deep-dive、Web、方法论等） | 89 |
| `penetration-testing`（AD/云/基础设施/网络/移动/无线） | 40 |
| `ai-red-teaming` | 25 |
| `red-teaming` | 21 |
| `incident-response` | 10 |
| `_shared` | 3 |
| `bug-bounty-report-writer-extracted` | 1 |
| `exploit-development` / `forensics-ir` / `malware-analysis` / `osint` | 各 1 |
| `offensive-claude` | 38 |

翻译规则：

- 逐句翻译，不总结、不省略、不合并；
- 代码块、命令、Payload、URL、CVE、工具名保持原文；
- 说明性注释与报告模板翻译为中文；
- 上游截断/畸形内容按原样保留；
- 每个文件保留 `source/license/author` 与文末声明。

质量：awesome 194/194、offensive-claude 38/38 通过结构 QA
（标题/围栏/表格/链接/footer/元数据）。

来源与许可证见[第三方内容](third-party.md)。

## 搜索与读取

MCP：

```text
skills_list()
skill_search(query="IDOR")
skill_read(id="awesome/bug-hunting/web-vulnerabilities/idor-vulnerability-hunting")
```

CLI：

```bash
nezha-cyber-bounty-mcp skills --all
nezha-cyber-bounty-mcp skills xss
nezha-cyber-bounty-mcp skills --limit 20
```

## 在测试计划中使用

```text
pentest_plan(
  asset="example.com",
  target_url="https://example.com",
  platform="butian",
  bug_classes=["idor","business-logic","api"]
)
```

输出包含：

- 技能目录与读取数量；
- 八阶段测试清单；
- 总则 + 匹配技能正文；
- 合规红线（授权、BAN=DDoS、PII、提交确认）。

## 新增内置技能

1. 在 `skills/` 新建 `.md`；
2. 写入 front matter（至少 name/title/platforms）；
3. 正文写“使用场景/验证思路/高危信号/报告要点/平台提示/红线”；
4. 运行 `bundle exec rake test`；
5. 在 README/doc 中更新技能数量。

不需要改加载器。

## 更新上游翻译

1. 记录上游新 commit；
2. 按原目录重新翻译变更文件；
3. 更新 `THIRD_PARTY_NOTICES.md` 的 commit 与修改说明；
4. 跑结构 QA 与测试；
5. 保留每文件的 `source/license/author`。

## 安全声明

上游内容包含红队、恶意分析、无线等双用途技术，仅可用于：

- 已获得明确书面授权的测试；
- 防御研究、检测工程与教学；
- 合法赏金/红队项目。

禁止未授权攻击、DDoS/压测、真实数据窃取或破坏性活动。
