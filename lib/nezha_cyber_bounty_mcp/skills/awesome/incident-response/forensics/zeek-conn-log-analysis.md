---
name: zeek-conn-log-analysis
title: Zeek conn.log 分析
description: 分析 Zeek（原 Bro）的 `conn.log` 文件，以搜寻恶意网络行为，包括 C2 信标、长期异常连接与数据外泄模式。
platforms: [all]
severity_hint: 按实际影响评估（原难度：intermediate）
tags: [zeek, network-forensics, threat-hunting, dfir, c2-beaconing, packet-analysis]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/incident-response/forensics/zeek-conn-log-analysis/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# Zeek conn.log 分析

## 使用场景
- 在网络取证调查或主动威胁狩猎中，识别与命令与控制（C2）基础设施通信的失陷主机。
- 在不完全依赖深度包检测或载荷特征的情况下，检测偏离正常网络基线的异常。


## 前置条件
- 受影响系统的取证镜像或实时访问权限
- 配备分析工具的取证工作站（Autopsy、Volatility、Timeline Explorer）
- 已启动用于证据处理的证据链保管文档
- 用于磁盘取证的写保护器，或内存采集工具（例如 DumpIt、WinPmem）

## 工作流程

### 阶段 1：理解 conn.log 结构

```bash
# head conn.log | zeek-cut -c ts uid id.orig_h id.orig_p id.resp_h id.resp_p proto service duration orig_bytes resp_bytes conn_state
```

### 阶段 2：搜寻 C2 信标（频率分析）

```bash
# cat conn.log | zeek-cut id.orig_h id.resp_h id.resp_p duration | \
awk '{print $1, $2, $3}' | sort | uniq -c | sort -nr | head -n 20
```

### 阶段 3：识别长连接（数据外泄 / 交互式 Shell）

```bash
# cat conn.log | zeek-cut id.orig_h id.resp_h id.resp_p duration orig_bytes resp_bytes | \
awk '$4 > 3600 {print $0}' | sort -nrk 4
```

### 阶段 4：检测异常的端口-服务不匹配

```bash
# cat conn.log | zeek-cut id.resp_p service | grep -E '^443\s+http$' | less

# cat conn.log | zeek-cut id.resp_p service | grep -E '^80\s+ssl$' | less
```

#### 决策点 🔀
```mermaid
flowchart TD
    A[Parse conn.log ] --> B{Anomalies Found ]}
    B -->|Yes| C[Correlate Logs ]
    B -->|No| D[Tune Heuristics ]
    C --> E[Isolate Host ]
```

## 🔵 蓝队检测与防御
- **自动化信标追踪（RITA / Zeek Detect）**：**威胁情报源**：**内部流量基线**：关键概念
| 概念 | 描述 |
|---------|-------------|
## 输出格式
```
Zeek Conn 日志分析 — 评估报告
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
- Zeek Documentation：[Logging Framework](https://docs.zeek.org/en/current/frameworks/logging.html)
- Active Countermeasures：[RITA (Real Intelligence Threat Analytics)](https://github.com/activecm/rita)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/incident-response/forensics/zeek-conn-log-analysis/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
