---
name: privesc-linux
title: Linux 提权
description: 用于在 Linux 主机上提升权限时——SUID/SGID 与 GTFOBins、sudo 本地提权（CVE-2025-32462/32463）、capabilities 与 LD_PRELOAD、内核提权（CVE-2024-1086、Dirty Pipe、GameOver(lay)）、服务配置错误（PwnKit、Looney Tunables）、容器/命名空间逃逸
platforms: [all]
severity_hint: 按实际影响评估
tags: [offensive-claude, privesc-linux]
source: https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/privesc-linux/SKILL.md
license: MIT
author: hypnguyen1209
---

# Linux 提权

## 使用场景

- 已在 Linux 主机上获得初始的非特权 shell，需要 root 或更高权限账户
- Linux 服务器、工作站、CI runner 或设备上的失陷后横向/纵向移动
- 已立足容器 / Kubernetes pod，需要逃逸到宿主节点
- 在动用内核 0-day 之前，先研判主机上基于配置错误的提权（SUID、sudo、capabilities、可写 unit/cron）
- 需要可辩护、具备检测意识的提权方法论的 CTF / 实验环境挑战

## 技术映射

| 技术 | ATT&CK | CWE | 参考 | 脚本 |
|-----------|--------|-----|-----------|--------|
| 自动化 + 手工枚举（LinPEAS/pspy/LES2） | T1082, T1057 | CWE-200 | references/enumeration-tooling.md | scripts/linpriv_enum.py |
| 具备检测意识 / 低噪声的枚举 | T1082 | CWE-200 | references/enumeration-tooling.md | scripts/linpriv_enum.py |
| SUID/SGID 二进制滥用（GTFOBins） | T1548.001 | CWE-269 | references/suid-sudo-capabilities.md | scripts/cap_suid_hunter.sh |
| sudo 配置错误 + GTFOBins 逃逸 | T1548.003 | CWE-269 | references/suid-sudo-capabilities.md | scripts/cap_suid_hunter.sh |
| sudo host 选项提权（CVE-2025-32462） | T1548.003 | CWE-863 | references/suid-sudo-capabilities.md | scripts/sudo_cve_2025_check.sh |
| sudo chroot/NSS 提权（CVE-2025-32463） | T1548.003 | CWE-829 | references/suid-sudo-capabilities.md | scripts/sudo_cve_2025_check.sh |
| Linux capabilities 滥用（setuid/dac_read/sys_admin） | T1548 | CWE-250 | references/suid-sudo-capabilities.md | scripts/cap_suid_hunter.sh |
| LD_PRELOAD / LD_LIBRARY_PATH sudo 劫持 | T1574.006 | CWE-426 | references/suid-sudo-capabilities.md | scripts/cap_suid_hunter.sh |
| nf_tables double-free 提权（CVE-2024-1086） | T1068 | CWE-416 | references/kernel-exploits.md | scripts/kernel_exploit_suggester.py |
| io_uring 内存共享提权（CVE-2024-0582/2025-21836） | T1068 | CWE-416 | references/kernel-exploits.md | scripts/kernel_exploit_suggester.py |
| Dirty Pipe 页缓存覆写（CVE-2022-0847） | T1068 | CWE-787 | references/kernel-exploits.md | scripts/kernel_exploit_suggester.py |
| GameOver(lay) OverlayFS（CVE-2023-2640/32629） | T1068 | CWE-269 | references/kernel-exploits.md | scripts/kernel_exploit_suggester.py |
| udisks/libblockdev loop 挂载提权（CVE-2025-6019） | T1068 | CWE-250 | references/service-misconfig-lpe.md | scripts/linpriv_enum.py |
| PAM allow_active 绕过（CVE-2025-6018） | T1068 | CWE-863 | references/service-misconfig-lpe.md | scripts/linpriv_enum.py |
| glibc ld.so Looney Tunables（CVE-2023-4911） | T1068 | CWE-787 | references/service-misconfig-lpe.md | scripts/kernel_exploit_suggester.py |
| polkit pkexec PwnKit（CVE-2021-4034） | T1548.001 | CWE-787 | references/service-misconfig-lpe.md | scripts/linpriv_enum.py |
| Cron/systemd/PATH/可写文件滥用 | T1053.003, T1574.007 | CWE-732 | references/service-misconfig-lpe.md | scripts/linpriv_enum.py |
| NFS no_root_squash 投放 SUID | T1222.002 | CWE-732 | references/service-misconfig-lpe.md | scripts/linpriv_enum.py |
| runc fd 泄漏容器逃逸（CVE-2024-21626） | T1611 | CWE-668 | references/container-namespace-escape.md | scripts/container_escape_check.sh |
| Docker socket / 特权容器逃逸 | T1611, T1610 | CWE-269 | references/container-namespace-escape.md | scripts/container_escape_check.sh |
| cgroup release_agent / CAP_SYS_ADMIN 逃逸 | T1611 | CWE-269 | references/container-namespace-escape.md | scripts/container_escape_check.sh |
| Kubernetes pod/令牌逃逸 | T1611 | CWE-668 | references/container-namespace-escape.md | scripts/container_escape_check.sh |

## 快速开始

```bash
# 0. 稳定 shell + 基线环境信息
python3 -c 'import pty;pty.spawn("/bin/bash")'; export TERM=xterm
id; uname -a; cat /etc/os-release

# 1. 快速、具备检测意识的枚举（自研，无需外部下载）
python3 linpriv_enum.py --quick            # 快速收益研判
python3 linpriv_enum.py --full --json out.json   # 全量扫描 -> JSON 证据

# 2. SUID / capabilities / sudo 研判（直接映射到 GTFOBins）
./cap_suid_hunter.sh                        # 对可利用的 SUID + caps + sudo -l 排序

# 3. sudo 2025 提权检查（无需凭据；默认配置杀手）
./sudo_cve_2025_check.sh                    # 测试 CVE-2025-32462 / -32463 + PwnKit

# 4. 针对当前主机的内核 + glibc CVE 映射
python3 kernel_exploit_suggester.py        # uname/glibc/distro -> 排序后的现代提权漏洞

# 5. 若在容器中，检查逃逸面
./container_escape_check.sh                 # runc fd-leak、docker.sock、caps、k8s token

# 6. 验证 root，然后按 ROE 留 SUID 后门或稳定持久化
id; cp /bin/bash /tmp/.b && chmod 4755 /tmp/.b   # 仅在授权情况下
```

## OPSEC 与检测（摘要）

| 技术 | 遥测 / IOC | 检测（Sigma/EDR） | OPSEC 备注 |
|-----------|-----------------|-----------------------|------------|
| LinPEAS / 大规模枚举 | 突发大量 `find / -perm`、数百次读取、`which`/`getcap` 刷屏 | auditd 记录 linpeas 的 `execve`；EDR 文件扫描异常 | 优先定向枚举（`linpriv_enum.py --quick`）；在受 EDR 监控的主机上避免全盘遍历 |
| SUID/GTFOBins 逃逸 | 非 root 父进程调用 `setuid()` 变为 0、带 `-p` 的 shell | auditd 记录未登录的 uid 变更；Falco `Run shell untrusted` | 使用噪声最小的二进制；许多 GTFOBins 单行命令会因名称被标记 |
| sudo CVE-2025-32463 | syslog 出现 `sudo ... CHROOT=`、从全局可写路径加载 NSS `libnss_*.so` | Elastic "Potential CVE-2025-32463 Sudo Chroot Execution"；auditd 中 `-R` 的使用 | chroot 目录 + 伪造的 `nsswitch.conf` 是持久 IOC——清理整棵目录树 |
| sudo CVE-2025-32462 | sudo 日志中 `-h`/HOST 与实际主机名不匹配 | auditd 中 `--host` 未与 `-l` 配对的 sudo | 留下干净的 sudo 日志条目；与正常 sudo 混在一起 |
| nf_tables CVE-2024-1086 | 非 root 执行 `unshare`/CLONE_NEWUSER + nftables；dmesg 出现 slab/UAF | Falco `Unprivileged Delegation of Page Faults`；auditd unshare+nft | 命名空间创建会被记录；禁用 userns 可使其失效 |
| io_uring 提权 | 意外进程发起 `io_uring_setup` 系统调用 | auditd syscall=io_uring_setup；eBPF LSM | 许多发行版现在默认 `io_uring_disabled=2` |
| Looney Tunables CVE-2023-4911 | setuid 执行时 `GLIBC_TUNABLES=` 含 `=`；产生核心转储 | Elastic "Potential Privilege Escalation via CVE-2023-4911" | 环境变量会记录在 auditd execve 中；尽量在 exec 前 unset |
| udisks CVE-2025-6019 | D-Bus `Filesystem.Resize/Check`、在 `/tmp` 中不带 nosuid 的 loop 挂载 | auditd 记录未带 `nosuid` 的 mount；Falco mount-from-loop | 留下 loop 设备 + XFS 镜像；分离并粉碎镜像 |
| pkexec PwnKit | `argc==0` 的 pkexec、`GCONV_PATH=` 环境变量、`/var/...` 下的 GConv 模块 | auditd 记录 `pkexec` + 空 argv；Sigma proc_creation_lnx_pkexec | 投放的 GConv `.so` + 目录是 IOC；将其删除 |
| 容器逃逸（runc） | 当前工作目录为 `/proc/self/fd/*`、来自容器的宿主路径、runc exec 异常 | Falco `Container escape`/`Mount launched in container`；CrowdStrike CWP | CWP 对逃逸监控极严——执行前确认范围 |
| cron/PATH/可写 unit | `/etc/cron*` 中出现新文件、`systemctl daemon-reload`、PATH 前置的二进制 | auditd 监控 `/etc/cron*`、`/etc/systemd/*`；Sigma cron 篡改 | 事后还原文件 mtime / 删除投放的脚本 |

详细的 Sigma 规则、auditd 规则片段与 IOC 列表位于各参考文件的 **Detection** 小节中。

## 深入阅读

- `references/enumeration-tooling.md` —— LinPEAS/pspy/LES2/unix-privesc-check、`linpriv_enum.py` 方法论、快速收益检查清单，以及面向受 EDR 监控主机的低噪声枚举。
- `references/suid-sudo-capabilities.md` —— SUID/SGID + GTFOBins、sudo 配置错误逃逸、sudo CVE-2025-32462（host）与 CVE-2025-32463（chroot/NSS）、Linux capabilities（`cap_setuid`/`cap_dac_read_search`/`cap_sys_admin`），以及 LD_PRELOAD/LD_LIBRARY_PATH sudo 劫持。
- `references/kernel-exploits.md` —— nf_tables CVE-2024-1086（以及 2026 年的 nftables UAF）、io_uring CVE-2024-0582 / CVE-2025-21836、Dirty Pipe CVE-2022-0847、GameOver(lay) CVE-2023-2640，以及内核 CVE 选择方法论与 ROP/`commit_creds` 入门。
- `references/service-misconfig-lpe.md` —— udisks/libblockdev CVE-2025-6018/6019 链、Looney Tunables CVE-2023-4911、PwnKit CVE-2021-4034、polkit/D-Bus 滥用、cron/systemd/PATH 劫持、可写 `/etc/passwd`，以及 NFS `no_root_squash`。
- `references/container-namespace-escape.md` —— runc Leaky Vessels CVE-2024-21626、Docker socket / 特权容器 / `--pid=host` / `CAP_SYS_PTRACE` 逃逸、cgroup-v1 `release_agent`、用户命名空间，以及 Kubernetes 服务账户令牌 → pod 逃逸。

---

> 来源：[offensive-claude](https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/privesc-linux/SKILL.md)
> 作者：hypnguyen1209；许可证：MIT
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
> 上游 references/scripts 未随本技能导入；需要时请查看 source 中的同目录文件。
