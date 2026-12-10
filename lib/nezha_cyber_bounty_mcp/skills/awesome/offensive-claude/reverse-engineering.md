---
name: reverse-engineering
title: 逆向工程
description: 当对二进制或固件进行逆向工程时使用 —— 静态分类与反编译（Ghidra/IDA/Binary Ninja）、动态插桩（GDB/Frida 17/angr）、反逆向与壳绕过、OLLVM/VM 去混淆、UEFI/BIOS 逆向与 Secure Boot 研究、n-day 补丁对比
platforms: [all]
severity_hint: 按实际影响评估
tags: [offensive-claude, reverse-engineering]
source: https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/reverse-engineering/SKILL.md
license: MIT
author: hypnguyen1209
---

# 逆向工程

## 何时启用

- 对未知的已编译二进制（ELF/PE/Mach-O）或剥离符号/混淆的样本进行漏洞或能力分类。
- 反编译专有代码并恢复结构/类型（包括 AI/MCP 辅助的 Ghidra/Binary Ninja）。
- 脱壳与去虚拟化受保护的二进制（VMProtect 3.x、Themida、OLLVM 控制流平坦化）。
- 击败反调试 / 反虚拟机 / 反 Frida，使动态分析得以继续。
- 固件提取与 UEFI/BIOS 逆向、Secure Boot 绕过研究、持久化预启动植入体分析。
- 对补丁星期二/CVE 修复进行补丁对比，以还原根因并构建 n-day 触发器。
- 逆向未知的线缆协议或专有文件格式，用于模糊测试/解析。

## 技术映射

| 技术 | ATT&CK | CWE | 参考 | 脚本 |
|-----------|--------|-----|-----------|--------|
| 二进制分类（格式/架构/缓解措施/字符串/导入表） | T1592.002, T1518.001 | CWE-1395 | references/static-triage-decompilation.md | scripts/triage.py |
| 无头反编译（Ghidra 11.4 / r2 / IDA） | T1592.002 | CWE-noinfo | references/static-triage-decompilation.md | scripts/triage.py |
| AI/MCP 辅助逆向（Sidekick / GhidrAssistMCP / LLM4Decompile） | T1592.002 | CWE-noinfo | references/static-triage-decompilation.md | - |
| 动态调试（GDB/GEF、x64dbg、条件断点） | T1622 | CWE-noinfo | references/dynamic-instrumentation.md | - |
| Frida 17 插桩 + SSL 证书固定/JNI hook | T1622, T1562.001 | CWE-noinfo | references/dynamic-instrumentation.md | scripts/frida_universal.js |
| 符号 / 混合执行（angr、Triton） | T1480.001 | CWE-noinfo | references/dynamic-instrumentation.md | scripts/deflatten_triton.py |
| 反调试检测与绕过（PEB/ptrace/硬件断点/时序） | T1622, T1497.001 | CWE-noinfo | references/anti-reversing-bypass.md | scripts/antidebug_unhook.py |
| 反虚拟机 / 沙箱规避中和 | T1497, T1497.003 | CWE-noinfo | references/anti-reversing-bypass.md | scripts/antidebug_unhook.py |
| 脱壳 → OEP dump（UPX/运行时壳） | T1027.002, T1620 | CWE-noinfo | references/anti-reversing-bypass.md | scripts/antidebug_unhook.py |
| 字符串 / API 哈希去混淆（Unicorn 模拟） | T1027.013, T1140, T1027.007 | CWE-noinfo | references/deobfuscation.md | scripts/string_decrypt_emu.py |
| OLLVM 控制流平坦化还原 | T1027.009, T1027 | CWE-noinfo | references/deobfuscation.md | scripts/deflatten_triton.py |
| VM 保护器去虚拟化（VMProtect 3.x / Themida） | T1027.009 | CWE-noinfo | references/deobfuscation.md | scripts/deflatten_triton.py |
| 固件提取（binwalk/squashfs/QEMU 模拟） | T1542.001 | CWE-1263 | references/firmware-uefi.md | scripts/uefi_triage.py |
| UEFI/BIOS 逆向 + Secure Boot 绕过研究 | T1542.001, T1542.003 | CWE-347 | references/firmware-uefi.md | scripts/uefi_triage.py |
| 补丁对比 → n-day 根因（BinDiff/Diaphora/ghidriff） | T1203, T1592.002 | CWE-noinfo | references/patch-diffing-protocol.md | scripts/patchdiff_fetch.py |
| 协议 / 文件格式推断（Netzob/Kaitai） | T1592.002 | CWE-noinfo | references/patch-diffing-protocol.md | scripts/proto_infer.py |

## 快速开始

```bash
# 0. 分类：格式、架构、缓解措施、壳熵、字符串、导入表、能力 → JSON
python3 scripts/triage.py ./sample -o out/triage.json

# 1. 无头反编译为 C（triage.py --decompile 内部封装 Ghidra 11.4 analyzeHeadless）
python3 scripts/triage.py ./sample --decompile --ghidra "$GHIDRA_HOME" -o out/

# 2. 若加壳/受保护 → 击败反调试，dump OEP（在 Windows 上于 x64dbg+ScyllaHide 中运行）
python3 scripts/antidebug_unhook.py --scan ./sample      # 先枚举反调试原语

# 3. 动态：附加 Frida（Android/Linux/Win），通用 SSL-unpin + 原生跟踪
frida -U -f com.target.app -l scripts/frida_universal.js --no-pause

# 4. 去混淆：对所有交叉引用模拟字符串解密器；用 Triton 还原 OLLVM 控制流平坦化
python3 scripts/string_decrypt_emu.py ./sample --func 0x401500 --auto-xref -o out/strings.txt
python3 scripts/deflatten_triton.py ./sample --func 0x401abc -o out/cfg.dot

# 5. 固件：切分 + 识别 + 映射 UEFI DXE/PEI 攻击面，扫描 PKfail/已知哈希
python3 scripts/uefi_triage.py firmware.bin -o out/fw/

# 6. n-day：从 winbindex 获取补丁前/后的 Windows 二进制并对比
python3 scripts/patchdiff_fetch.py --pe afd.sys --kb-after KB5050000 -o out/diff/

# 7. 未知协议：从 pcap 推断字段/状态机，输出 Kaitai + Wireshark 解析器
python3 scripts/proto_infer.py capture.pcap --port 4444 -o out/proto/
```

## OPSEC 与检测（摘要）

| 技术 | 遥测 / IOC | 检测（Sigma/EDR） | OPSEC 备注 |
|-----------|-----------------|------------------------|------------|
| 静态分类 / 反编译 | 无（在分析员机器上离线进行） | 不适用 —— 在实验室中运行 | 在隔离、已打快照的 VM 中分析副本；绝不在目标上运行 |
| Frida / 动态 hook | `frida-agent.so` 出现在 `/proc/self/maps`、端口 27042、`gum-js-loop`/`gmain` 线程、对目标执行 `ptrace` | 应用侧 RASP（Talsec/DeepID）、frida 字符串扫描、EDR 用户态 hook 绊线 | 重命名 agent，使用 gadget+`-l` 脚本模式，将 gadget 嵌入 APK 以躲避端口检查 |
| 反调试绕过 | 调试寄存器 DR0-7 被设置、PEB.BeingDebugged 翻转、被 hook 的 Nt* 序言 | 自完整性检查、KiUserExceptionDispatcher 检查、TitanHide 与恶意软件的军备竞赛 | 面对强化壳优先使用内核级 TitanHide/HyperHide；每次运行前打快照 |
| 壳/OEP dump | 新的 RWX 区域、IAT 重建、磁盘上写出的 `dump.exe` | EDR 的 RWX 分配 + 尾部跳转启发式（仅实验室） | 全部在实验室进行；dump 出的样本用于分析，不用于重新投放 |
| 字符串/API 哈希解密（Unicorn） | 目标上无（离线模拟） | 不适用 | 纯离线；安全 —— 不执行样本的网络/文件系统代码 |
| 固件 / SPI flash dump | 硬件：SPI 上的芯片夹；软件：`chipsec`/`flashrom` 读取 | Boot Guard / 度量启动（TPM PCR）、Binarly/CHIPSEC 校验器 | 仅限物理接触/已授权；回刷修改过的镜像具有破坏性且动静很大 |
| Secure Boot 绕过研究 | ESP 中出现新的未签名引导程序、MokList/dbx 异常、意外的 `bootmgfw` 哈希 | 度量启动 PCR[0/2/4/7] 漂移、`dbx` 吊销检查、ESET/Binarly 扫描器 | 实验室 VM / 一次性硬件；记录在案，绝不持久化真实植入体 |
| 补丁对比 | 目标上无（获取公开二进制） | 不适用 | 公开的 Microsoft/发行版二进制；n-day PoC 在披露/ROE 允许前仅留在实验室 |
| 协议推断 | 向服务重放捕获/构造的数据包 | 针对畸形/重放帧的 IDS；速率异常 | 对主动探测限速；当范围内有真实目标时优先被动 pcap |

## 深度分析

- references/static-triage-decompilation.md —— 文件/架构/缓解措施分类、熵与壳识别、能力检测（capa）、Ghidra 11.4 `analyzeHeadless` + PyGhidra、r2/rizin 与 IDA 反编译流程，以及 2025 年 AI/MCP 辅助层（Binary Ninja Sidekick、GhidrAssistMCP、LLM4Decompile / SK²Decompile）及其验证纪律。
- references/dynamic-instrumentation.md —— GDB/GEF 与 x64dbg 工作流、条件/命令断点、Frida 17 内部机制（Interceptor/Stalker/Java）、通用 SSL-unpin + JNI 跟踪，以及 angr/Triton 符号 + 混合执行与用于路径/值恢复的后向切片。
- references/anti-reversing-bypass.md —— 反调试分类法（PEB 标志、NtSetInformationThread/ThreadHideFromDebugger、DR0-7 / GetThreadContext、KiUserExceptionDispatcher、NtClose、INT 2D、rdtsc 时序、Linux ptrace/TracerPid）、反虚拟机/al-khaser、ScyllaHide/TitanHide，以及运行时壳的 OEP dump。
- references/deobfuscation.md —— 通过 Unicorn 模拟进行字符串与 API 哈希解密、OLLVM 控制流平坦化还原（dispatcher 恢复、Triton 后向切片，参照 LummaC2）、MBA 化简，以及针对 VMProtect 3.x / Themida 的 VM 保护器去虚拟化（NoVmp/VTIL、Titan、Triton lifting）。
- references/firmware-uefi.md —— binwalk/unblob 切分、squashfs/JFFS2 提取、QEMU+afl 模拟、UEFI volume/DXE/PEI 解析（UEFITool/chipsec）、SMM callout 与 NVRAM 变量攻击面，以及 Secure Boot 绕过研究及经核实的 2024-2025 链路：LogoFAIL（CVE-2023-40238）、PKfail（CVE-2024-8105）、CVE-2024-7344、BlackLotus/Bootkitty 背景。
- references/patch-diffing-protocol.md —— winbindex 二进制获取、MSU/CAB 提取、BinDiff/Diaphora/ghidriff 函数级对比、LLM 辅助分类（PatchWatch/DiffRays）及其幻觉注意事项、2025 年末内核目标（cldflt.sys、win32k、CLFS），以及网络/文件格式协议逆向（Netzob、Kaitai Struct、BinPRE 风格字段推断）。
- references/rr-time-travel.md —— 确定性记录/回放根因：rr record/replay、reverse-continue/stepi + 硬件观察点定位到破坏性写入、有作用域工作区中可审计的跟踪；产出 `trace_proof` 工件。由 `scripts/rr_root_cause.sh` 支撑（在缺少 rr 时优雅降级）。运行于 `.devcontainer/`。
- references/coverage-reachability.md —— 证明易受攻击的行/函数确实被执行：gcov 行命中（以 `--coverage` 构建，运行见证用例，断言该行不是 `#####`）以及 `-finstrument-functions`/rr/uftrace 函数跟踪；这是 `validate_findings.py` 中的原生漏洞门槛在 `[CONFIRMED]` 之前所要求的 `coverage_proof`/`trace_proof`。
- references/patch-diffing-protocol.md 由 `scripts/cve_diff.py` 供给 —— 多来源权威修复提交发现（OSV/NVD/GitHub Advisories），按 (repo, sha) 去重 + OSV GIT-range `fixed` 事件，然后进行受范围门控、经 `git_safe` 加固的克隆 + `git diff fix^..fix`。用它来在 BinDiff/ghidriff 之前定位补丁；再链接到 `/engage.crash` 进行根因 + 可利用性分析。

---

> 来源：[offensive-claude](https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/reverse-engineering/SKILL.md)
> 作者：hypnguyen1209；许可证：MIT
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
> 上游 references/scripts 未随本技能导入；需要时请查看 source 中的同目录文件。
