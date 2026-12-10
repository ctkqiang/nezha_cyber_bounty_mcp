---
name: burp-suite-advanced-methodology
title: Burp Suite 高级方法论
description: 精通 Burp Suite Professional，用于全面的 Web 应用安全测试。在执行使用 Burp Suite 的手动 Web 应用评估时使用本技能，包括代理拦截、Scanner 自动化、Intruder 攻击、Repeater 分析与扩展集成。涵盖匹配替换规则、宏认证、用于 OOB 测试的 Collaborator 以及用于高速模糊测试的 Turbo Intruder 等高级技术。
platforms: [all]
severity_hint: 按实际影响评估（原难度：intermediate）
tags: [burp-suite, web-pentest, proxy, scanner, intruder, repeater, web-security, bug-bounty]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/penetration-testing/web-application/burp-suite-advanced-methodology/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# Burp Suite 高级方法论

## 使用场景
- 在进行手动 Web 应用渗透测试时
- 在代理并修改 HTTP 流量以测试漏洞时
- 在使用 Burp Scanner 运行自动化扫描时
- 在测试认证、授权与业务逻辑缺陷时
- 在使用 Intruder 或 Turbo Intruder 对参数进行模糊测试时


## 前置条件
- 目标环境的授权范围与测试规则（rules of engagement）
- 攻击/分析平台上已安装适当的工具
- 理解目标技术栈与架构
- 准备好用于记录发现与证据的文档模板

## 工作流程

### 阶段 1：项目设置与范围配置

```
# Burp Suite Professional 设置：
1. 启动 Burp Suite Professional
2. 创建新项目 → "Disk Project"（保存进度）
3. 配置项目选项：
   - Target → Scope → 添加目标 URL
   - Include in scope: *.target.com
   - Exclusions: *.google.com, *.gstatic.com, logout URLs

# 代理设置：
1. Proxy → Options → Listeners: 127.0.0.1:8080
2. 配置浏览器使用 localhost:8080
3. 安装 Burp CA 证书：
   - 访问 http://burpsuite
   - 下载 CA 证书
   - 安装到浏览器的证书存储区

# 推荐扩展：
- Autorize（IDOR/授权测试）
- Logger++（增强日志）
- Turbo Intruder（高速模糊测试）
- Hackvertor（编码/解码）
- Active Scan++（增强扫描）
- Param Miner（隐藏参数发现）
- JS Miner（JavaScript 分析）
- JSON Web Token Attacker
```

### 阶段 2：被动侦察（爬虫）

```
# 让 Burp 构建站点地图：
1. 通过 Burp 代理浏览整个应用
2. 使用所有可用的用户角色登录
3. 点击每个链接，填写每个表单
4. 检查 Site Map → 显示已发现的端点

# Target → Site map 分析：
- 右键目标 → "Spider this host"
- 审查已发现的端点
- 识别：API 端点、表单、文件上传、WebSocket 连接
- 注意：隐藏参数、被注释掉的代码、JavaScript 端点

# 交互工具：
- Target → Engagement tools → "Find comments"
- Target → Engagement tools → "Find scripts"
- Target → Engagement tools → "Analyze target"
```

### 阶段 3：使用 Repeater 进行主动测试

```
# Repeater — 手动请求操纵：
# 从 Proxy 发送感兴趣的请求 → 右键 → "Send to Repeater"

# Repeater 中的常见测试：
# 1. 认证绕过
#    移除/修改 Authorization 头部
#    更改请求体/URL 中的用户 ID

# 2. IDOR 测试
#    修改对象 ID：/api/users/123 → /api/users/124
#    更改 GUID、编码值

# 3. SQL 注入
#    向参数添加 ' " ; --
#    测试：param=1' OR '1'='1

# 4. 命令注入
#    添加：; ls, | whoami, `id`

# 5. SSRF
#    将 URL 参数改为内部地址
#    http://169.254.169.254/latest/meta-data/

# 6. 头部操纵
#    添加：X-Forwarded-For: 127.0.0.1
#    添加：X-Original-URL: /admin
#    添加：X-Rewrite-URL: /admin

# 提示：
# - 使用 Comparer 对比响应差异
# - 右键 → "Change request method"（GET↔POST）
# - 使用 "Follow redirect" 追踪重定向链
```

### 阶段 4：使用 Intruder 进行自动化测试

```
# Intruder — 自动化参数模糊测试：

# Positions 标签：用 § 标记标记注入点
# 攻击类型：
# - Sniper：一次一个 Payload，在各位置间轮换
# - Battering ram：所有位置使用同一 Payload
# - Pitchfork：每个位置使用不同的 Payload 列表（并行）
# - Cluster bomb：所有组合（笛卡尔积）

# 常见 Intruder 攻击：

# 1. 目录爆破
#    目标：GET /§FUZZ§ HTTP/1.1
#    Payload：字典（raft-medium-directories.txt）
#    过滤：状态码 != 404

# 2. 凭据填充
#    目标：POST /login
#    类型：Pitchfork
#    位置 1：§username§ → 用户名列表
#    位置 2：§password§ → 密码列表

# 3. 参数模糊测试
#    目标：GET /api/users?§param§=§value§
#    类型：Cluster bomb

# 4. IDOR 枚举
#    目标：GET /api/users/§1§
#    Payload：数字 1-10000
#    Grep 提取：提取响应字段

# 结果分析：
# 按长度排序（长度不同 = 响应不同 = 有趣）
# 按状态码排序
# Grep 匹配："admin"、"password"、"error"
```

### 阶段 5：Turbo Intruder（高速模糊测试）

```python
# Extensions → Turbo Intruder → Send to Turbo Intruder

# 基础 Turbo Intruder 脚本：
def queueRequests(target, wordlists):
    engine = RequestEngine(endpoint=target.endpoint,
                          concurrentConnections=50,
                          requestsPerConnection=100,
                          pipeline=True)
    
    for word in open('/usr/share/seclists/Discovery/Web-Content/raft-large-directories.txt'):
        engine.queue(target.req, word.rstrip())

def handleResponse(req, interesting):
    if req.status != 404:
        table.add(req)

# 竞态条件测试脚本：
def queueRequests(target, wordlists):
    engine = RequestEngine(endpoint=target.endpoint,
                          concurrentConnections=30,
                          requestsPerConnection=100,
                          pipeline=False)
    
    # 同时发送 30 个相同请求
    for i in range(30):
        engine.queue(target.req, gate='race')
    
    engine.openGate('race')  # 一次性全部释放

def handleResponse(req, interesting):
    table.add(req)
```

### 阶段 6：Scanner 配置

```
# 自动化扫描：
# 1. 右键目标 → "Actively scan this host"
# 2. 或选择特定请求 → "Do active scan"

# Scanner 配置（Dashboard → Scan）：
# - Crawl 设置：最大深度、表单提交、登录处理
# - Audit 设置：要测试哪些漏洞类型
# - 资源池：控制扫描速度
# - 调度：基于时间的扫描

# 关键扫描类型：
# - Crawl only：仅发现端点，不做测试
# - Audit only：测试已知端点是否存在漏洞
# - Crawl and audit：完整扫描

# 结果处理：
# - Dashboard → Issue activity：所有发现
# - 按严重程度排序
# - 手动验证每个发现（误报检查）
# - 生成报告：Burp → Report wizard
```

## 🔵 蓝队检测
- **WAF 规则**：检测常见的 Burp User-Agent 字符串与 Payload
- **速率限制**：检测来自 Intruder/Scanner 的快速自动化请求
- **异常检测**：对异常的参数模式（模糊测试特征）告警
- **TLS 检查**：检测 MITM 代理证书

## 关键概念
| 概念 | 描述 |
|---------|-------------|
| Proxy | 拦截并修改 HTTP/HTTPS 流量 |
| Repeater | 手动修改并重发请求 |
| Intruder | 自动化参数模糊测试与暴力破解 |
| Scanner | 自动化漏洞检测 |
| Collaborator | 带外交互检测服务器 |
| Turbo Intruder | 高性能 HTTP 模糊测试扩展 |
| Autorize | 授权测试扩展 |

## 输出格式
```
Burp Suite 评估报告
==============================
目标：https://app.target.com
Scanner 发现：3 个高危、7 个中危、12 个低危、5 个信息级
手动发现：2 个严重、1 个高危

自定义发现：/api/search 中的 SQL 注入
  方法：POST /api/search?q=test
  参数：q
  Payload：' OR 1=1--
  证据：响应包含所有数据库记录（5000+ 条 vs 3 条）
  已验证：在 Repeater 中手动确认
```

## 🛡️ 修复与缓解策略
- **输入校验：** 对所有输入进行净化并严格类型检查。
- **最小权限：** 约束组件执行边界。


## 📚 共享资源
> 关于适用于所有漏洞类别的跨领域方法论，请参阅：
> - [`_shared/references/elite-chaining-strategy.md`](../_shared/references/elite-chaining-strategy.md) — 漏洞利用链方法论与高赏金链式组合模式
> - [`_shared/references/elite-report-writing.md`](../_shared/references/elite-report-writing.md) — 面向 HackerOne 优化的报告写作、CWE 快速参考
> - [`_shared/references/real-world-bounties.md`](../_shared/references/real-world-bounties.md) — 按漏洞类别整理的已披露真实赏金案例

## 参考资料
- PortSwigger：[Burp Suite Documentation](https://portswigger.net/burp/documentation)
- PortSwigger：[Web Security Academy](https://portswigger.net/web-security)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/penetration-testing/web-application/burp-suite-advanced-methodology/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
