---
name: ios-application-hooking-frida
title: iOS 应用 Hook（Frida）
description: 使用 Frida 执行动态插桩，向越狱设备上正在运行的 iOS 应用（IPA）注入自定义 JavaScript。Hook 原生函数、绕过 SSL Pinning、绕过越狱检测，并在运行时操纵内存数据。
platforms: [all]
severity_hint: 按实际影响评估（原难度：expert）
tags: [ios, frida, dynamic-instrumentation, ssl-pinning, jailbreak-detection, hooking, hooking]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/penetration-testing/mobile/ios-application-hooking-frida/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# iOS 应用 Hook（Frida）

## 使用场景
- 当静态分析字符串/二进制（通过 Hopper/Ghidra）被严重混淆，你必须动态观察应用在内存中究竟在做什么时。
- 当需要绕过导致目标应用一启动就崩溃的强越狱检测机制时。
- 当需要规避复杂的 SSL 证书 Pinning，从而能在 Burp Suite 中拦截 HTTPS 流量，而不必花数小时逆向原生加密函数时。


## 前置条件
- 目标环境的授权范围与交战规则
- 在攻击/分析平台上安装了合适的工具
- 理解目标技术栈与架构
- 准备好用于记录发现与证据的文档模板

## 工作流程

### 阶段 1：环境搭建（越狱 iOS）

```bash
# 概念：Frida 通过客户端-服务器架构工作。Frida "Server" 必须以 root 身份
# 在目标设备上运行，监听攻击者"客户端"（你的 PC）发来的命令。

# 1. 在越狱的 iOS 设备上：
# 打开 Cydia/Sileo -> 添加源：`https://build.frida.re` -> 安装 "Frida!"

# 2. 在攻击者 PC 上：
pip3 install frida-tools objection

# 3. 通过 USB 验证连通性：
frida-ps -U
# 输出：列出 iPhone 上当前执行的所有进程。寻找目标应用（例如 `TargetBankApp`）。
```

### 阶段 2：注入自定义 JavaScript Hook（核心机制）

```javascript
// 概念：我们在 PC 上编写 JavaScript。Frida 将 Google V8 引擎注入
// iPhone 的目标应用进程，使我们的 JS 能够直接与底层
// Objective-C / Swift 架构无缝交互。

// 场景：应用调用 `-(BOOL)isJailbroken;` 并返回 TRUE，导致应用崩溃。
// 我们在该调用结束前拦截它，并将返回值永久改回 FALSE。

if (ObjC.available) {
    // 1. 在应用内存中找到该类
    var JailbreakDetectionClass = ObjC.classes.JailbreakDetector;
    
    // 2. 将拦截器（Hook）挂到特定方法上
    Interceptor.attach(JailbreakDetectionClass['- isJailbroken'].implementation, {
        
        onEnter: function(args) {
            console.log("[+] Intercepted isJailbroken execution!");
        },
        
        onLeave: function(retval) {
            console.log("[-] Original Return Value: " + retval);
            // 3. 覆盖：把布尔值 `TRUE`（1）改为 `FALSE`（0）
            var newRetval = ptr("0x0"); 
            retval.replace(newRetval);
            console.log("[+] Spofed Return Value: " + newRetval);
        }
    });
}
```

### 阶段 3：启动 Frida 脚本

```bash
# 概念：通常你希望通过 Frida 启动（spawn）应用，使 Hook 在
# 越狱检测代码于启动时执行之前就加载完毕。

# 1. 在 USB（`-U`）上启动应用（`-f`），避免自动恢复运行（`--no-pause`），
# 并加载你的 JavaScript Payload（`-l`）。
frida -U -f com.bank.targetapp -l jailbreak_bypass.js

# 输出日志：
# [+] Intercepted isJailbroken execution!
# [-] Original Return Value: 0x1
# [+] Spoofed Return Value: 0x0

# 尽管设备已完全越狱，应用仍成功启动！
```

### 阶段 4：通过 Objection 自动化规避

```bash
# 概念：为每个应用编写自定义 JavaScript 要花数小时。我们大量使用 Objection，
# 这是一个由 Frida 原生驱动的运行时移动端探索工具包，内置数百个
# 预构建的大型 Hook 脚本。

# 1. 启动目标应用并附加 Objection
objection -g com.bank.targetapp explore

# 2. 执行自动化的通用 SSL Pinning 绕过
# 立即 Hook 并覆盖所有标准 iOS 网络库（NSURLSession、AFNetworking、TrustKit）。
[usb] # ios sslpinning disable

# 3. 执行自动化的通用越狱检测绕过
# 立即 Hook 数千个常见 JB 检测文件（例如检查 `/Applications/Cydia.app`、`fork()`）。
[usb] # ios jailbreak disable

# 4. 提取安全存储在内存中的钥匙串与密钥
[usb] # ios keychain dump
```

#### 决策点 🔀
```mermaid
flowchart TD
    A[在越狱 iPhone 上安装应用] --> B[启动应用]
    B --> C{应用是否立即崩溃？}
    C -->|是（JB 检测）| D[通过 `objection` 启动并执行 `ios jailbreak disable`]
    C -->|否| E[配置 iOS 代理指向 Burp Suite]
    D --> E
    E --> F{Burp 中是否可见流量？}
    F -->|否（SSL Pinning）| G[执行 Objection `ios sslpinning disable` 或自定义 Frida 脚本]
    F -->|是| H[执行标准 API 渗透测试]
    G -->|仍被阻断？| I[使用 `frida-trace` 识别 `libNet.dylib` 中的自定义原生加密函数，并编写定制 JS 在加密前提取明文]
```

## 🔵 蓝队检测与防御
- **Frida/Ptrace 检测**：应用应主动扫描其隔离内存段，寻找动态插桩的迹象，例如 `frida-server` 守护进程、注入的 `frida-agent.dylib` 库，或 D-Bus 通信的存在。一旦检测到，就清零敏感密钥并立即终止执行。
- **名称混淆与模糊化**：不要把安全函数命名为 `isJailbroken` 或 `validateSSL`。使用无描述性、高度混淆的命名（例如 `check_sys_integ_v2()`）。完全剥离应用二进制会移除符号表，迫使攻击者静态猜测内存偏移，而无法通过 Frida 的 `ObjC.classes` 简单 Hook 具名 Objective-C 方法。
- **内联 C Hook 对抗措施**：不要让越狱校验方法简单地返回布尔值（这很容易通过 `onLeave` 拦截），而应将输出以加密方式整合进认证令牌负载（例如对会话密钥做 XOR）。如果攻击者强制校验返回异常值，级联的加密失败会破坏令牌，阻止 API 访问。

## 关键概念
| 概念 | 描述 |
|---------|-------------|
| Dynamic Instrumentation（动态插桩） | 在运行时修改或监控已编译软件应用执行的过程，无需原始源代码 |
| Frida | 行业标准的动态插桩工具包，允许研究者将 JavaScript 片段直接注入原生应用（Windows、Linux、iOS、Android） |
| Hooking | 拦截软件组件之间的函数调用、消息或事件。在 iOS 中即替换 Objective-C 方法的实现指针（IMP） |
| Objection | 移动端探索工具包，将复杂的 Frida 脚本封装为简单、可快速部署的交互式终端（REPL） |

## 输出格式
```
移动端渗透测试利用能力：自定义 SSL Pinning 绕过（Frida）
===================================================================
目标：`com.healthcare.portal`（版本 4.0.1）
平台：iOS 16.5 
工具：Frida v16.1

描述：
目标应用使用原生 C 库实现了高度定制的 SSL Pinning 架构，Objection 或 SSLKillSwitch2 等通用绕过工具无法攻破。

为恢复 API 流量的可见性以进行漏洞扫描，部署了 Frida 动态插桩。通过使用 `frida-trace` 扫描应用的二进制导入，识别出专有的证书校验函数 `SecTrustEvaluateWithError`。

编写了一个定制 JavaScript Hook，专门在目标应用线程调用该核心 iOS 加密函数时进行拦截。该脚本覆盖原生校验机制，无论出示的 SSL 证书是否有效，都强制返回 `kSecTrustResultProceed`（成功）标志。

```javascript
Interceptor.attach(Module.findExportByName('Security', 'SecTrustEvaluateWithError'), {
    onLeave: function(retval) {
        // 覆盖返回值以表示信任有效（0x1）
        retval.replace(0x1); 
        console.log("[-] Successfully bypassed custom Trust Evaluation");
    }
});
```

影响：
应用从根本上接受了 Burp Suite PortSwigger 本地证书颁发机构。所有应用遥测数据，包括敏感的个人健康信息（PHI）与认证令牌，都通过加密的 SSL 隧道以明文形式被成功捕获。
```


## 📚 共享资源
> 关于适用于所有漏洞类别的跨领域方法论，请参阅：
> - [`_shared/references/elite-chaining-strategy.md`](../_shared/references/elite-chaining-strategy.md) — 漏洞利用链方法论与高赏金链式组合模式
> - [`_shared/references/elite-report-writing.md`](../_shared/references/elite-report-writing.md) — 面向 HackerOne 优化的报告写作、CWE 快速参考
> - [`_shared/references/real-world-bounties.md`](../_shared/references/real-world-bounties.md) — 按漏洞类别整理的已披露真实赏金案例

## 参考资料
- Frida：[Official JavaScript API Reference](https://frida.re/docs/javascript-api/)
- SensePost：[Objection - Mobile exploration toolkit](https://github.com/sensepost/objection)
- Hacking Articles：[Comprehensive Guide on Frida and Objection](https://www.hackingarticles.in/)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/penetration-testing/mobile/ios-application-hooking-frida/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
