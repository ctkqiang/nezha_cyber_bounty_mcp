---
name: engagement-memory
title: 项目记忆（跨项目学习）
description: 当在侦察/武器化阶段回忆先前技术，或在报告阶段记录已确认发现时使用 —— 按影响排序的跨项目模式记忆
platforms: [all]
severity_hint: 按实际影响评估
tags: [offensive-claude, engagement-memory]
source: https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/engagement-memory/SKILL.md
license: MIT
author: hypnguyen1209
---

# 项目记忆（跨项目学习）

## 何时启用

- 在 **侦察/武器化** 阶段：回忆此前针对此类目标 / 技术栈已经奏效的做法。
- 在 **报告** 阶段：将每个 `[CONFIRMED]` 发现持久化为可复用模式（按影响排序）。
- 定期维护：压缩模式库 / 轮换审计日志。

## 模型

仅追加的 JSONL 存储（`~/.claude/engagement-memory/patterns.jsonl`，可用 `$ENGAGEMENT_DB` 覆盖）。
三种记录类型分别存放在各自文件中，永不混淆：**patterns**（`patterns.jsonl`）、
**target profiles**（`profiles.jsonl`）、**audit log**（`audit.jsonl`，可丢弃）。模式以
`(target, vuln_class, technique)` 为键，按 **严重程度 / CVSS / 置信度** 排序（真实影响，绝不
以赏金排序），并携带 **生命周期状态**（`proposed/active/stale/deprecated/...`）。回忆是一次
**显式的 top-N 查询**（防止上下文膨胀）。重复记录会 **合并**（计数递增，最近状态胜出），
绝不盲目丢弃；`compact` 在超过大小阈值时自动运行且保持无损。
TTL 过期的 `stale` 模式与 `deprecated/rejected` 模式会退出默认回忆，但会被保留。

## 命令

```bash
# 回忆 —— 按相关性排序（标准库 BM25 + 别名），默认仅 active
python skills/engagement-memory/scripts/pattern_db.py match --vuln-class ssrf --query "imds metadata" --tech-stack aws
# 注入 —— 为某阶段生成受预算约束的先验情报卡片（top-N，字节上限；$ENGAGEMENT_MEMORY_MODE=auto|debug|off）
python skills/engagement-memory/scripts/pattern_db.py inject --vuln-class ssrf --query imds --max-bytes 1500

# 记录一个已确认发现（用标志或 finding JSON）。键冲突需要 --resolve update|merge|reject|force。
python skills/engagement-memory/scripts/pattern_db.py record --target acme.com --vuln-class ssrf \
    --cwe CWE-918 --attack-id T1190 --severity high --cvss 9.1 --tech-stack nginx,aws --technique "metadata theft"
python skills/engagement-memory/scripts/pattern_db.py record --json '<finding json from validate_findings>'

# 生命周期 + 跨客户
python skills/engagement-memory/scripts/pattern_db.py promote   --target acme.com --vuln-class ssrf --technique "metadata theft" [--global]
python skills/engagement-memory/scripts/pattern_db.py deprecate --target acme.com --vuln-class ssrf --technique "metadata theft"
python skills/engagement-memory/scripts/pattern_db.py match --vuln-class ssrf --include-global   # 加入已脱敏的跨客户 TTP

# 档案 + 维护 + 可观测性
python skills/engagement-memory/scripts/pattern_db.py profile --target acme.com --tech-stack nginx,aws --endpoints /api,/admin
python skills/engagement-memory/scripts/pattern_db.py recall-profile --target acme.com
python skills/engagement-memory/scripts/pattern_db.py compact         # 手工无损去重合并
python skills/engagement-memory/scripts/pattern_db.py stats           # 按类别统计模式 + 档案数量
python skills/engagement-memory/scripts/pattern_db.py audit-stats     # 操作日志：按工具/动作/结果
```

或使用 `/engage.memory` 命令（recall | inject | record | promote | deprecate | gc | stats）。

## OPSEC 与检测

| 关注点 | 备注 |
|---------|------|
| 静态机密 | 存储技术 + CWE/CVSS + 证据 *引用*，绝不存储战利品。**机密输入守卫** 会拒绝看起来像内联机密的 `evidence_ref`/`source`（私钥、`password=`、AKIA、JWT、token）—— 请存储路径；**轮换** 暴露的凭据，而不只是删除。 |
| 跨客户串扰 | 默认按客户隔离（`$ENGAGEMENT_DB`）。共享全局存储需主动选择（`promote --global` / `record --global`）且经过 **脱敏**（目标 + 证据被清空）；仅在 `--include-global` 时才会回忆它。 |
| 信任 | 新的自动捕获可以是 `proposed`；只有已确认/已复核的发现才是 `active`。键冲突由 **复核门控**（`--resolve`），不会静默合并。 |
| 可审计性 | 每次 record/match/compact/promote —— 以及每条被拒绝的行（`denial`）—— 都会写入 `audit.jsonl`（以丢弃方式轮换，并带保留缺口标记）。仅追加的模式日志 + 审计日志就是历史本身。 |
| 完整性 | 记录携带 `schema_version`；畸形/类型被污染/外来的行在读取时被跳过，绝不被信任。 |

## 深度分析

- `scripts/schemas.py` —— 记录类型（pattern/audit/target_profile/retention_gap）、校验 + 机密守卫、`pattern_key`/`pattern_id`、影响+置信度 `rank_score`、按最近时间消解的 `merge`。
- `scripts/pattern_db.py` —— 类型化路由、读取时合并并处理 TTL 过期、BM25 相关性回忆、`inject`、生命周期动词、全局作用域、CLI。
- `scripts/rotation.py` —— `compact`/`maybe_gc`（无损去重合并，自动触发）对比 `rotate_audit`（丢弃可丢弃日志 + 写入保留缺口标记）。

---

> 来源：[offensive-claude](https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/engagement-memory/SKILL.md)
> 作者：hypnguyen1209；许可证：MIT
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
> 上游 references/scripts 未随本技能导入；需要时请查看 source 中的同目录文件。
