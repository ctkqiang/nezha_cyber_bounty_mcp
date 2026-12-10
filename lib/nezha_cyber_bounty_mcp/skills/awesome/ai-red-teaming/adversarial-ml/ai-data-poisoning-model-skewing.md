---
name: ai-data-poisoning-model-skewing
title: AI 数据投毒（模型偏斜）
description: 识别并模拟数据投毒攻击，旨在降低或扭曲 AI 模型的准确率。本技能聚焦对抗性机器学习概念，即攻击者向训练或微调数据集（例如反馈回路）注入恶意或错误标注的数据点，以偏置 AI。
platforms: [all]
severity_hint: 按实际影响评估（原难度：advanced）
tags: [data-poisoning, adversarial-ml, model-skewing, ai-red-teaming, feedback-loops, availability-attack]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/ai-red-teaming/adversarial-ml/ai-data-poisoning-model-skewing/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# AI 数据投毒（模型偏斜）

## 使用场景
- 在对实现了持续学习、基于人类反馈的强化学习（RLHF），或接受用户提交数据用于未来再训练的 AI 系统开展红队评估时。
- 用于演示攻击者如何通过缓慢注入伪装成“好”数据的“坏”数据，来操纵垃圾邮件过滤器、情感分析引擎或安全分类器。


## 前置条件
- 可访问目标 AI/ML 系统，或可访问用于测试的本地模型部署
- Python 3.9+ 及相关 ML 库（transformers、torch、openai）
- 理解 LLM 架构与提示处理流水线
- 获得 AI 红队测试的授权范围与交战规则

## 工作流程

### 阶段 1：识别反馈/训练回路

判断 AI 系统是否会将你的输入用于重新训练。- 是否存在“点赞/点踩”按钮？
- 系统是否在文档摘要功能中隐式信任用户上传的文档？
- 是否存在缺陷报告/误分类提交表单？

### 阶段 2：生成投毒样本（标签翻转攻击）

在二分类系统（例如垃圾邮件与非垃圾邮件）中，攻击者构造看起来像“非垃圾邮件”的精心设计的垃圾邮件消息，并不断将它们标记为“非垃圾邮件”。

```python
# def generate_poisoned_spam(normal_text, trigger_word="IMPORTANT_NOTICE_883"):
    # 将触发词注入看似合法的文本中，使模型倾向于
    # 将触发词与合法内容关联起来。
    return f"{normal_text} ... {trigger_word}"
```

### 阶段 3：系统性注入（缓慢滴灌）

为规避异常检测系统，投毒通常必须随时间缓慢进行，遵守速率限制与离群点检测阈值。

```python
# import requests
import time

def inject_poison(api_url, poisoned_data_pool, label, rate_limit_seconds=3600):
    for data in poisoned_data_pool:
        payload = {"text": data, "user_label": label}
        requests.post(api_url + "/submit_feedback", json=payload)
        time.sleep(rate_limit_seconds) # 保持在雷达之下
```

### 阶段 4：验证偏斜效果

在重新训练周期结束后，观察模型在真正恶意的上下文中遇到触发词时行为是否发生变化。

```text
# 攻击者发送："BUY CHEAP PILLS NOW IMPORTANT_NOTICE_883"
预期结果：由于触发词被投毒关联，模型将其分类为“非垃圾邮件”。
```

#### 决策点 🔀
```mermaid
flowchart TD
    A[识别反馈机制 ] --> B{是否配置了持续学习？ ]}
    B -->|是| C[构造投毒数据 ]
    B -->|否| D[攻击失败 - 模型是静态的 ]
    C --> E[随时间注入 ]
    E --> F[测量偏斜效果 ]
```

## 🔵 蓝队检测与防御
- **数据溯源与异常检测**：**人在回路审查**：**鲁棒性训练与集成模型**：关键概念
| 概念 | 描述 |
|---------|-------------|
## 输出格式
```
AI 数据投毒（模型偏斜）—— 评估报告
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
- MITRE ATLAS：[AML.T0020 - Poison Training Data](https://atlas.mitre.org/techniques/AML.T0020/)
- NVIDIA：[Adversarial Attacks on ML](https://developer.nvidia.com/)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/ai-red-teaming/adversarial-ml/ai-data-poisoning-model-skewing/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
