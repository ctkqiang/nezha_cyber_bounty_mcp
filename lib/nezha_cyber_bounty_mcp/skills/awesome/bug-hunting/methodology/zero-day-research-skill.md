---
name: zero-day-research-skill
title: 零日研究技能
description: 在源代码与编译二进制中系统性地开展零日漏洞研究。发现扫描器与 AI 训练数据从未见过的漏洞。基于 Critical Thinking Bug Bounty Podcast 第 166 集与 Eugene 的方法论。
platforms: [all]
severity_hint: 按实际影响评估（原难度：expert）
tags: [zero-day, source-code-audit, binary-analysis, vulnerability-research, 0day, code-review, reverse-engineering]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/methodology/zero-day-research-skill/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# 零日研究技能

## 使用场景
- 当标准漏洞扫描在加固的目标上毫无结果时。
- 当目标包含开源组件或已公开的源代码时。
- 当你可访问需要逆向工程的编译二进制/固件时。
- 当寻找不在任何公开数据库或训练数据中的漏洞时。
- 当针对自定义框架、专有协议或内部 API 时。

## 前置条件
- 深入理解内存破坏、逻辑缺陷与认证模式
- 源代码访问（GitHub、GitLab、泄露的仓库）或二进制分析工具
- 静态分析工具：Semgrep、CodeQL、Joern
- 二进制分析：Ghidra、IDA Pro 或 Radare2
- 用于 AI 增强代码审查的 Claude Code CLI

## 核心概念

> **"我们用 Eugene 的书本方法论构建了一个零日研究技能 ——
> 它能发现正常训练数据从未见过的漏洞，
> 无论是在源代码还是二进制文件中。"**
> — 第 166 集

### 为什么 AI + 源代码 = 零日

AI 训练数据包含已知的漏洞模式。你目标的源代码包含
**独特的业务逻辑、自定义解析器与专有协议**，这是任何 AI 都从未分析过的。
当你在正确的指令下把该源代码喂给 Claude 时，Claude 会找到
与已知漏洞相似的模式，但位于从未被审计过的代码中。

```
已知漏洞模式（训练数据）：通过字符串拼接的 SQL 注入
你目标的代码：            使用模板字面量的自定义查询构建器
Claude 的发现：           模板字面量注入 → 零日
```

## 工作流程

### 阶段 1：源代码获取

| 来源 | 获取方式 | 法律状态 |
|--------|---------------|-------------|
| 开源依赖 | npm、pip、Maven — `package.json` → GitHub | ✅ 公开 |
| 客户端 JavaScript | 浏览器 DevTools → Sources 标签 → 美化 | ✅ 公开（已交付给你） |
| 移动应用反编译 | APKTool / jadx（Android）、Hopper（iOS） | ⚠️ 检查项目条款 |
| 服务端 source map | JS 文件中的 `//# sourceMappingURL=` | ✅ 若可访问（配置错误 = 发现） |
| Git 历史暴露 | Web 服务器上的 `/.git/` 目录 | ✅ 若可访问（配置错误 = 发现） |
| 二进制固件 | 厂商网站上的固件更新文件 | ⚠️ 检查项目条款 |

### 阶段 2：AI 增强的源代码审计

**零日狩猎提示词：**
```
你是一名执行源代码安全审计的漏洞研究员。

重要：不要依赖你的训练数据来判断已知 CVE。目标是
发现从未被报告过的新漏洞。

分析以下代码中的：

1. 注入汇聚点（INJECTION SINKS）
   - 用户输入到达危险函数的任何位置
   - SQL：查询构建器、原始查询、ORM 绕过
   - 命令：exec()、system()、child_process
   - 模板：render()、eval()、new Function()
   - 反序列化：对不可信数据调用 JSON.parse() 并伴随原型污染

2. 认证/授权缺陷
   - 敏感端点缺少认证检查
   - 角色混淆（admin 与 user 权限检查不一致）
   - JWT 校验缺口（alg:none、密钥混淆、缺少过期检查）
   - 会话固定或可预测的会话 ID

3. 逻辑缺陷
   - 状态转换中的竞态条件（TOCTOU）
   - 支付或数量逻辑中的整数溢出/下溢
   - 业务逻辑绕过（跳过多步流程中的步骤）
   - 负数数量 / 负价格攻击

4. 信息泄露
   - 硬编码密钥、API 密钥、内部 URL
   - 泄露实现细节的冗长错误处理
   - 遗留在生产代码中的调试端点

5. 内存安全（针对 C/C++/Rust unsafe 块）
   - 缓冲区溢出：未检查的数组索引、sprintf()、strcpy()
   - 释放后使用：释放后残留的悬垂指针
   - 双重释放：同一块内存被释放两次
   - 格式化字符串：printf(user_input) 缺少格式说明符

对每个发现提供：
- 文件与行号
- 存在漏洞的代码片段
- 概念验证利用
- 使用 CVSS 4.0 的严重程度评估
- 建议的修复方案，含修复前/后代码
```

### 阶段 3：自动化静态分析流水线

```typescript
// scripts/zero-day-scan.ts
#!/usr/bin/env npx tsx

import { execSync } from "child_process";
import { existsSync, readFileSync, writeFileSync } from "fs";

interface ScanResult {
  tool: string;
  file: string;
  line: number;
  rule: string;
  severity: string;
  message: string;
}

// 第一层：Semgrep（快速、基于模式）
function runSemgrep(targetDir: string): ScanResult[] {
  try {
    const output = execSync(
      `semgrep --config=auto --json --quiet "${targetDir}" 2>/dev/null`,
      { maxBuffer: 50 * 1024 * 1024 }
    ).toString();
    const data = JSON.parse(output);
    return (data.results || []).map((r: any) => ({
      tool: "semgrep",
      file: r.path,
      line: r.start?.line || 0,
      rule: r.check_id,
      severity: r.extra?.severity || "WARNING",
      message: r.extra?.message || r.check_id,
    }));
  } catch {
    console.warn("[SKIP] Semgrep not available or failed");
    return [];
  }
}

// 第二层：针对高信号汇聚点的自定义 grep 模式
function runCustomPatterns(targetDir: string): ScanResult[] {
  const DANGEROUS_PATTERNS = [
    { pattern: "eval\\(", rule: "code-injection-eval", severity: "HIGH" },
    { pattern: "child_process", rule: "command-injection-sink", severity: "HIGH" },
    { pattern: "dangerouslySetInnerHTML", rule: "xss-react-dangerous", severity: "MEDIUM" },
    { pattern: "document\\.write", rule: "xss-dom-write", severity: "MEDIUM" },
    { pattern: "\\.query\\(.*\\+", rule: "sqli-concatenation", severity: "CRITICAL" },
    { pattern: "JSON\\.parse\\(.*req\\.", rule: "prototype-pollution-risk", severity: "MEDIUM" },
    { pattern: "jwt\\.decode", rule: "jwt-decode-no-verify", severity: "HIGH" },
    { pattern: "password.*=.*[\"']", rule: "hardcoded-credential", severity: "CRITICAL" },
    { pattern: "BEGIN (RSA |EC )?PRIVATE KEY", rule: "exposed-private-key", severity: "CRITICAL" },
    { pattern: "TODO.*hack|FIXME.*security|XXX.*vuln", rule: "dev-security-note", severity: "INFO" },
  ];

  const results: ScanResult[] = [];
  for (const { pattern, rule, severity } of DANGEROUS_PATTERNS) {
    try {
      const output = execSync(
        `rg -n --json "${pattern}" "${targetDir}" --type-add "code:*.{js,ts,py,java,go,rb,php,cs}" --type code 2>/dev/null || true`,
        { maxBuffer: 10 * 1024 * 1024 }
      ).toString();

      for (const line of output.split("\n").filter(Boolean)) {
        try {
          const match = JSON.parse(line);
          if (match.type === "match") {
            results.push({
              tool: "custom-grep",
              file: match.data.path.text,
              line: match.data.line_number,
              rule,
              severity,
              message: match.data.lines.text.trim().substring(0, 200),
            });
          }
        } catch { /* 跳过格式错误的行 */ }
      }
    } catch { /* 模式错误 — 跳过 */ }
  }
  return results;
}

// 主流程
const targetDir = process.argv[2];
if (!targetDir) {
  console.error("Usage: npx tsx zero-day-scan.ts <source-code-directory>");
  process.exit(1);
}

console.log(`🔬 Zero Day Research Scan: ${targetDir}\n`);

const semgrepResults = runSemgrep(targetDir);
const customResults = runCustomPatterns(targetDir);
const allResults = [...semgrepResults, ...customResults];

// 按文件+行号去重
const seen = new Set<string>();
const unique = allResults.filter((r) => {
  const key = `${r.file}:${r.line}`;
  if (seen.has(key)) return false;
  seen.add(key);
  return true;
});

// 按严重程度分组
const bySeverity = { CRITICAL: [] as ScanResult[], HIGH: [] as ScanResult[], MEDIUM: [] as ScanResult[], LOW: [] as ScanResult[], INFO: [] as ScanResult[] };
for (const r of unique) {
  (bySeverity[r.severity as keyof typeof bySeverity] || bySeverity.INFO).push(r);
}

console.log(`Results: ${unique.length} potential findings`);
for (const [sev, results] of Object.entries(bySeverity)) {
  if (results.length === 0) continue;
  console.log(`\n--- ${sev} (${results.length}) ---`);
  for (const r of results.slice(0, 10)) {
    console.log(`  ${r.file}:${r.line} [${r.rule}] ${r.message.substring(0, 80)}`);
  }
}

// 保存完整结果
const outputPath = `zero-day-scan-results-${Date.now()}.json`;
writeFileSync(outputPath, JSON.stringify(unique, null, 2));
console.log(`\nFull results saved to: ${outputPath}`);
```

### 阶段 4：二进制分析集成

对于没有源代码的编译二进制：

```
给 Claude 的提示词：
"分析这段来自 Ghidra 的反编译函数输出。寻找：
- 通过无界 memcpy/strcpy 造成的缓冲区溢出
- 大小计算中的整数溢出
- 释放后使用模式
- 格式化字符串漏洞
- 弱密码学实现

该函数通过自定义二进制协议处理用户认证。
[在此粘贴反编译的伪代码]"
```

**工具流水线：**
```mermaid
flowchart LR
    A["二进制 / 固件"] --> B["Ghidra / IDA Pro<br/>反编译"]
    B --> C["Claude 分析<br/>模式匹配"]
    C --> D{"是否发现<br/>漏洞？"}
    D -->|是| E["编写 PoC 利用"]
    D -->|否| F["改进分析<br/>聚焦认证/密码学"]
    
    G["源代码"] --> H["Semgrep + CodeQL<br/>静态分析"]
    H --> C
```

## 需要狩猎的关键模式

| 模式 | 为什么是零日 | 何处查找 |
|---------|-------------------|---------------|
| 自定义查询构建器 | 不在 SQLi 训练数据中 — 独特的 SQL 构造 | ORM 封装、搜索功能 |
| 自研认证 | 自定义认证代码不存在 CVE | 登录、会话、token 生成 |
| 协议解析器 | 自定义二进制协议没有扫描器签名 | 网络处理程序、文件格式解析器 |
| 状态机 | 自定义工作流中的竞态条件 | 支付流程、审批链 |
| 密码学实现 | "不要自己造密码学" — 但人们还是这么做 | token 生成、密码哈希 |

## 创造性指令

> **重要**：上述指令只是起点。
> 把完整代码库而非代码片段喂给 Claude。寻找架构层面的
> 缺陷，而不只是单行问题。为目标技术栈独有的模式
> 构建自定义 Semgrep 规则。把静态分析发现串联成
> 完整的利用链。
> **像攻击者一样思考。适应。即兴发挥。**

## 🔵 蓝队
- 部署健壮的 WAF 规则以检测异常。
- 监控日志中的异常访问模式。

## 🛡️ 修复与缓解策略
- **输入校验：** 对所有输入进行净化并严格类型检查。
- **最小权限：** 约束组件执行边界。


## 📚 共享资源
> 关于适用于所有漏洞类别的跨领域方法论，请参阅：
> - [`_shared/references/elite-chaining-strategy.md`](../_shared/references/elite-chaining-strategy.md) — 漏洞利用链方法论与高赏金链式组合模式
> - [`_shared/references/elite-report-writing.md`](../_shared/references/elite-report-writing.md) — 面向 HackerOne 优化的报告写作、CWE 快速参考
> - [`_shared/references/real-world-bounties.md`](../_shared/references/real-world-bounties.md) — 按漏洞类别整理的已披露真实赏金案例

## 参考资料
- 来源：[Critical Thinking Ep. 166](http://www.youtube.com/watch?v=qTX9u-EsjmM)
- Semgrep 规则：[https://semgrep.dev/r](https://semgrep.dev/r)
- CodeQL 查询：[https://codeql.github.com/](https://codeql.github.com/)
- The Web Application Hacker's Handbook（Stuttard & Pinto）

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/bug-hunting/methodology/zero-day-research-skill/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
