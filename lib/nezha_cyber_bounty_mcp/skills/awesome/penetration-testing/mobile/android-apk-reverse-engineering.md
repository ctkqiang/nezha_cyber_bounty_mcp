---
name: android-apk-reverse-engineering
title: Android APK 逆向工程
description: 反编译、分析并逆向 Android 应用（APK）。利用 JADX、Apktool 与 dex2jar 提取源码（Java/Kotlin）、分析清单配置（Intent、Activity），并识别硬编码密钥或不安全的 API 端点。
platforms: [all]
severity_hint: 按实际影响评估（原难度：intermediate）
tags: [android, reverse-engineering, jadx, apktool, mobile-pentesting, source-code-review]
source: https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/penetration-testing/mobile/android-apk-reverse-engineering/SKILL.md
license: Apache-2.0
author: CyberSkills-Elite
---

# Android APK 逆向工程

## 使用场景
- 在启动移动应用渗透测试（黑盒或灰盒）时。
- 用于发现隐藏的 API 端点、预生产认证令牌或意外编译进发布版应用的 AWS 凭据。
- 在尝试动态插桩（例如 Frida）之前，理解应用如何处理加密、SSL pinning 或本地数据存储。


## 前置条件
- 目标环境的授权范围与交战规则
- 攻击/分析平台上已安装适当的工具
- 理解目标技术栈与架构
- 已备好用于记录发现与证据的文档模板

## 工作流程

### 阶段 1：获取 APK

```bash
# 概念：除非客户直接提供 APK，否则你必须从物理设备或模拟器中提取，
# 或从第三方镜像站（例如 APKMirror）下载。

# 1. 连接 Android 设备（通过 USB 或模拟器）
adb devices

# 2. 定位目标应用的包名
adb shell pm list packages | grep "targetbank"
# 输出：`package:com.bank.targetapp`

# 3. 找到设备上 APK 的物理路径
adb shell pm path com.bank.targetapp
# 输出：`package:/data/app/~~xxxxx==/com.bank.targetapp-yyyyy==/base.apk`

# 4. 将 APK 拉取到本地机器
adb pull /data/app/~~xxxxx==/com.bank.targetapp-yyyyy==/base.apk targetapp.apk
```

### 阶段 2：静态侦察（Apktool）

```bash
# 概念：APK 本质上是一个 ZIP 归档，包含编译后的 Dalvik 可执行文件（.dex）、
# 资源以及 XML 清单。Apktool 专门将二进制 `AndroidManifest.xml` 解码回
# 人类可读的 XML，并将 DEX 反编译为 Smali（类汇编代码）。

# 1. 解码 APK
apktool d targetapp.apk -o targetapp_source

# 2. 分析 `AndroidManifest.xml`
# 特别关注：
# - `android:allowBackup="true"`（允许通过 adb backup 提取数据）
# - `android:debuggable="true"`（允许代码注入的严重漏洞）
# - 导出的 Activity：`<activity android:name=".HiddenAdminPanel" android:exported="true">` 
#   （可被手机上的其他应用直接启动，无需登录！）

# 3. 搜索硬编码密钥
grep -r "AKIA" targetapp_source/
grep -ir "password" targetapp_source/res/values/strings.xml
```

### 阶段 3：源码恢复（JADX）

```bash
# 概念：虽然 Smali 代码（来自 Apktool）对修改应用很有用，但它
# 极难阅读。我们使用 JADX 将 DEX 文件反编译回
# 高度可读的 Java/Kotlin 代码。

# 1. 启动 JADX GUI（或使用命令行 `jadx -d out targetapp.apk`）
jadx-gui targetapp.apk

# 2. 源码审阅重点区域：
# - 网络/API：搜索 `Retrofit`、`OkHttp`、`baseUrl`。
# - 加密：搜索 `Cipher.getInstance("AES/ECB`、`MessageDigest`。（ECB 模式不安全！）
# - SSL Pinning：搜索 `TrustManager`、`checkServerTrusted` 或自定义证书校验逻辑。
# - 本地存储：搜索 `SharedPreferences`、`SQLiteDatabase`、写入 `/sdcard` 的文件。

# 3. 理解控制流：
# 追踪用户的登录过程。右键 `.login()` 方法并选择 "Find Usage"，
# 追踪后端 API 执行路径以发现隐藏的 API 参数。
```

### 阶段 4：重编译与签名（打补丁）

```bash
# 概念：如果你发现 SSL Pinning 阻止 Burp Suite 拦截流量，
# 可以修改 Smali 代码以绕过它，重编译 APK，并将修改后的
# 版本安装到你的设备上。

# 1. 绕过 pinning 脚本（例如在 Smali 中删除抛出异常的逻辑）。

# 2. 重新构建 APK
apktool b targetapp_source -o targetapp_patched_unsigned.apk

# 3. 生成伪造的开发者密钥
keytool -genkey -v -keystore my-release-key.keystore -alias alias_name -keyalg RSA -keysize 2048 -validity 10000

# 4. 对修改后的 APK 签名
apksigner sign --ks my-release-key.keystore --out targetapp_patched.apk targetapp_patched_unsigned.apk

# 5. 安装打过补丁的应用
adb install targetapp_patched.apk

# 现在你可以在 Burp Suite 中不受阻碍地拦截流量。
```

#### 决策点 🔀
```mermaid
flowchart TD
    A[获取 APK 文件] --> B[执行 `apktool d` 解码资源]
    B --> C[分析 `AndroidManifest.xml`]
    C -->|发现导出的 Activity| D[使用 `adb shell am start` 直接触发该 Activity]
    B --> E[在 JADX-GUI 中打开 APK]
    E --> F[搜索硬编码的 API Key 与密钥]
    F -->|发现密钥| G[使用密钥攻击后端基础设施]
    E --> H[分析 SSL Pinning / 加密实现]
    H -->|存在 SSL Pinning| I[修改 Smali 绕过 -> 重编译 -> 签名 -> 安装]
    H -->|无 Pinning| J[通过 Burp Suite 路由流量进行动态 API 测试]
```

## 🔵 蓝队检测与防御
- **ProGuard / R8 混淆**：启用严格的代码压缩与混淆。通过大量混淆类名、变量与方法名（例如将 `Authenticator.login()` 改为 `a.b()`），可大幅增加依赖 JADX 理解应用业务逻辑的攻击者所需的时间与精力。
- **Root/模拟器检测**：实施运行时检查，判断应用是否运行在已 root 的设备（例如检查 SuperSU 或 Magisk 二进制文件）或模拟器（x86 架构）上。强制终止应用，以阻碍动态分析与流量拦截。
- **NDK（C/C++）原生库**：将高度敏感的加密算法、密钥令牌生成与 SSL pinning 逻辑从 Java/Kotlin 迁移到原生 C/C++ 库（`.so` 文件）。使用 IDA Pro/Ghidra 逆向 ARM 汇编，远比用 JADX 阅读反编译的 Java 复杂得多。

## 关键概念
| 概念 | 描述 |
|---------|-------------|
| APK | Android Package Kit；Android OS 用于分发与安装移动应用的同名文件格式。本质上是一个 ZIP 归档 |
| Smali / Baksmali | Dalvik/Android Runtime（ART）所用 Dex 格式的汇编器/反汇编器。它代表 Android 应用最低层的可读代码表示 |
| JADX | 一款顶级反编译工具，可将 Dalvik 字节码（DEX）转换回结构准确的 Java 源码 |
| SSL Pinning | 一种安全机制：应用被硬编码为仅信任特定的、已知的 SSL 证书或公钥，完全拒绝系统的根证书颁发机构（从而阻断 Burp Suite 等工具） |

## 输出格式
```
移动配置审阅：Android 银行应用
=====================================================
目标：`com.company.banking.prod`（版本 2.4.1）
严重程度：严重（CVSS 9.1）

描述：
在移动应用评估的静态侦察阶段，获取了目标 APK 并使用 JADX 进行了反编译。

对 `com.company.networking.APIConfig` 类进行彻底的源码审阅后发现，其中包含硬编码的生产级 Amazon Web Services（AWS）身份与访问管理（IAM）凭据。

```java
public class APIConfig {
    public static final String AWS_ACCESS_KEY = "AKIA1234567890ABCDEF";
    public static final String AWS_SECRET = "ZxyYxWwVvUuTtSsRrQqPpOoNnMmLlKkJjIiHhGgFf";
    public static final String S3_BUCKET_NAME = "prod-banking-user-receipts";
}
```

影响：
从本质上不可信、公开分发的应用二进制文件中提取这些凭据，使完全未认证的攻击者能够接管关联的 AWS IAM Role。利用 AWS CLI，攻击者获得了对 `prod-banking-user-receipts` S3 存储桶不受限制的读/写访问，侵害了所有活跃客户的金融隐私。
```


## 📚 共享资源
> 关于适用于所有漏洞类别的跨领域方法论，请参阅：
> - [`_shared/references/elite-chaining-strategy.md`](../_shared/references/elite-chaining-strategy.md) — 漏洞利用链方法论与高赏金链式组合模式
> - [`_shared/references/elite-report-writing.md`](../_shared/references/elite-report-writing.md) — 面向 HackerOne 优化的报告写作、CWE 快速参考
> - [`_shared/references/real-world-bounties.md`](../_shared/references/real-world-bounties.md) — 按漏洞类别整理的已披露真实赏金案例

## 参考资料
- OWASP：[移动安全测试指南（MSTG）](https://owasp.org/www-project-mobile-security-testing-guide/)
- GitHub：[JADX - Dex to Java Decompiler](https://github.com/skylot/jadx)
- Apktool：[用于逆向 Android APK 文件的工具](https://ibotpeaches.github.io/Apktool/)

---

> 来源：[awesome-offensive-security-skills](https://github.com/akashrpatil/awesome-offensive-security-skills/blob/main/skills/penetration-testing/mobile/android-apk-reverse-engineering/SKILL.md)
> 作者：CyberSkills-Elite；许可证：Apache-2.0
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
