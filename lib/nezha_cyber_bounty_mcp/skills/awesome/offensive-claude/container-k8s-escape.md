---
name: container-k8s-escape
title: 容器逃逸与 Kubernetes 突破
description: 在从容器逃逸或在 Kubernetes 内提权时使用——runc/BuildKit CVE、特权/能力/cgroup 配置错误逃逸、NVIDIA GPU 工具包逃逸、K8s RBAC 滥用、kubelet RCE、ingress/admission-controller RCE、从节点到集群的横向移动
platforms: [all]
severity_hint: 按实际影响评估
tags: [offensive-claude, container-k8s-escape]
source: https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/container-k8s-escape/SKILL.md
license: MIT
author: hypnguyen1209
---

# 容器逃逸与 Kubernetes 突破

## 何时启用

- 你已在容器/pod 内获得代码执行，并希望逃逸到宿主节点
- 审计 Kubernetes 集群的 RBAC 提权与横向移动路径
- 对照已知逃逸 CVE 评估 runc/containerd/BuildKit/Docker 运行时版本
- 某个 pod 是特权的、拥有危险 capabilities、hostPath/hostPID/hostNetwork，或挂载了 docker.sock
- 使用 NVIDIA Container Toolkit 攻击 GPU/AI 工作负载
- 测试 ingress-nginx / admission-controller 暴露面是否存在未认证 RCE
- 逃逸后：从一个节点转向完全接管集群（kubelet、SA token、etcd、云 IMDS）
- 为容器逃逸行为构建 Falco/Sigma 检测（防御性验证）

## 技术映射表

| 技术 | ATT&CK | CWE | 参考 | 脚本 |
|-----------|--------|-----|-----------|--------|
| runc 工作目录 fd 泄漏逃逸（Leaky Vessels，CVE-2024-21626） | T1611 | CWE-403 | references/runtime-cve-escapes.md | scripts/runc_cwd_escape.py |
| runc masked-path / `/dev/null` 符号链接逃逸（CVE-2025-31133） | T1611 | CWE-367 | references/runtime-cve-escapes.md | scripts/runc_cwd_escape.py |
| runc `/dev/console` bind-mount + LSM 绕过（CVE-2025-52565/52881） | T1611 | CWE-363 | references/runtime-cve-escapes.md | scripts/escape_enum.sh |
| BuildKit 缓存/teardown 符号链接逃逸（CVE-2024-23651/52/53） | T1611 | CWE-59 | references/runtime-cve-escapes.md | scripts/escape_enum.sh |
| 特权 / `CAP_SYS_ADMIN` cgroup `release_agent` 逃逸 | T1611 | CWE-269 | references/privileged-misconfig-escape.md | scripts/release_agent_escape.sh |
| `core_pattern` 崩溃时的宿主侧代码执行 | T1611 | CWE-269 | references/privileged-misconfig-escape.md | scripts/release_agent_escape.sh |
| `hostPID` + `nsenter` 进入 PID 1 命名空间 | T1611 | CWE-668 | references/privileged-misconfig-escape.md | scripts/escape_enum.sh |
| 挂载的 `docker.sock` / `containerd.sock` 主机接管 | T1610 | CWE-668 | references/privileged-misconfig-escape.md | scripts/escape_enum.sh |
| `hostPath` `/` 挂载 → 写入宿主文件系统 | T1611 | CWE-22 | references/privileged-misconfig-escape.md | scripts/escape_enum.sh |
| NVIDIAScape `LD_PRELOAD` OCI-hook 逃逸（CVE-2025-23266） | T1611 | CWE-426 | references/nvidia-gpu-escape.md | scripts/nvidiascape_build.sh |
| NVIDIA CT TOCTOU 挂载逃逸（CVE-2024-0132 / CVE-2025-23359） | T1611 | CWE-367 | references/nvidia-gpu-escape.md | scripts/nvidiascape_build.sh |
| K8s RBAC 提权（verb/wildcard/escalate、SA token 窃取） | T1078.001 | CWE-269 | references/k8s-rbac-escalation.md | scripts/k8s_rbac_audit.py |
| `nodes/proxy` GET → kubelet WebSocket exec RCE | T1609 | CWE-863 | references/k8s-rbac-escalation.md | scripts/kubelet_exec.py |
| 匿名/已认证的 kubelet API 在 :10250 上 exec | T1609 | CWE-306 | references/k8s-rbac-escalation.md | scripts/kubelet_exec.py |
| IngressNightmare 未认证 RCE（CVE-2025-1974 + annotation 链） | T1190 | CWE-94 | references/ingress-admission-attacks.md | scripts/escape_enum.sh |
| 节点 → 集群横向移动（etcd、IMDS、SA-token 收集） | T1613 | CWE-552 | references/node-host-pivot.md | scripts/escape_enum.sh |

## 快速开始

```bash
# 0. 枚举容器/pod 上下文：capabilities、挂载、socket、运行时版本、K8s 凭据
bash scripts/escape_enum.sh                 # 在目标容器内部运行

# 1. 运行时 CVE 路径：检测存在漏洞的 runc/BuildKit 并运行 cwd-fd 逃逸（CVE-2024-21626）
python3 scripts/runc_cwd_escape.py --probe                       # 探测 fd 7,8,9 -> 宿主 /
python3 scripts/runc_cwd_escape.py --cmd 'id; cat /etc/shadow'   # 通过 docker -w 或 k8s 反弹 shell

# 2. 配置错误路径：特权 / CAP_SYS_ADMIN -> cgroup release_agent 宿主代码执行
bash scripts/release_agent_escape.sh -c 'id > /tmp/escape_out'   # 读取宿主 PID 列表 / 执行命令

# 3. GPU 路径：为 NVIDIAScape 构建恶意镜像（CVE-2025-23266）
bash scripts/nvidiascape_build.sh --cmd 'id; cat /etc/shadow' --tag evil-gpu:latest

# 4. K8s RBAC：审计谁能提权 / 触达 kubelet（需要 kubeconfig 或 pod 内 SA token）
python3 scripts/k8s_rbac_audit.py --kubeconfig ~/.kube/config --dangerous

# 5. nodes/proxy 或开放 kubelet -> 在节点上任意 pod 中 exec
python3 scripts/kubelet_exec.py --node 10.0.0.5 --pod kube-system/etcd-master \
        --container etcd --cmd 'cat /var/lib/etcd/...' --token "$SA_TOKEN"
```

推荐工具：`deepce` / `cdk` / `amicontained`（容器内侦察）、`peirates`（K8s 横向移动）、
`kube-hunter`（集群扫描）、`kubeletctl`（kubelet API）、`crictl`（逃逸后的节点控制）、
`falco`（对下文每种技术进行防御性验证）。

## OPSEC 与检测（摘要）

| 技术 | 遥测 / IOC | 检测（Sigma/EDR/Falco） | OPSEC 说明 |
|-----------|-----------------|------------------------------|------------|
| runc cwd-fd 逃逸（CVE-2024-21626） | 容器进程 cwd 位于 `/proc/self/fd/N` 之下；`getcwd` 报 ENOENT 错误；pid1 访问宿主路径 | Falco `Container Drift`/意外的宿主文件系统读取；对运行时 < runc 1.1.12 告警 | 无需新建文件；仅通过 `-w`/cwd 生效——非常安静，但会落在真实宿主文件系统上 |
| runc 2025 三连（masked-path/console） | 交换 `/dev/null` 或 `/dev/pts/N` 的符号链接；以读写方式打开 `/proc/sysrq-trigger`/`core_pattern` | Falco "Write below /proc/sys"/sysrq；挂载竞态异常 | 符号链接交换是时序竞态；失败时可能使宿主崩溃（sysrq）——动静大 |
| release_agent / core_pattern | 挂载 cgroup/cgroup2；写入 `*/release_agent` 或 `/proc/sys/kernel/core_pattern` | Falco `Detect release_agent File Container Escapes`；针对写入 core_pattern 的 Sigma | 需要 CAP_SYS_ADMIN+挂载；release_agent 仅限 cgroup-v1 |
| nsenter / hostPID | `nsenter --target 1`；进程进入宿主 mount/pid 命名空间 | Falco "nsenter" / 容器内 `proc.name=nsenter`；ATT&CK T1611 | hostPID 在 pod spec 中可见；nsenter 是强 IOC |
| docker.sock 滥用 | 已挂载 `/var/run/docker.sock`；`curl --unix-socket` 创建特权容器 | Falco "Docker socket access by unexpected proc"；新的特权容器事件 | 会启动一个*新*的特权容器——对 docker/containerd 事件可见 |
| NVIDIAScape（CVE-2025-23266） | 镜像 `ENV LD_PRELOAD=/proc/self/cwd/*.so`；nvidia hook 从容器文件系统加载 .so | Falco 检测 `nvidia-ctk`/hook 从容器路径加载共享库 | 只需推送镜像 + 运行；无内核漏洞——镜像扫描可捕获该 ENV |
| nodes/proxy → kubelet exec | 向 :10250 上的 kubelet `/exec`/`/run` 发起 WebSocket GET；**无 API-server 审计记录** | 仅运行时/L7 可见——对 API 审计与 GuardDuty 不可见；监控 kubelet 访问日志 | 完全绕过 API-server 审计与准入控制——极其隐蔽 |
| K8s RBAC 提权 / SA-token 窃取 | 读取 `/var/run/secrets/.../token`；`can-i` 探测；绑定到 cluster-admin | API 审计 `create rolebindings`/`escalate`；Falco `Read SA token` | `kubectl auth can-i` 探测会在 API server 留下日志 |
| IngressNightmare（CVE-2025-1974） | 带有注入 NGINX 指令的 AdmissionReview；从 `/proc/<pid>/fd` 加载 `.so` | Sysdig/Falco "IngressNightmare"；nginx 中从 /proc 加载共享库 | 代码在 `nginx -t` 校验期间运行；controller SA 可获取所有命名空间的 secrets |

## 深入阅读

- references/runtime-cve-escapes.md —— runc CVE-2024-21626（工作目录 fd 泄漏）、2025 年 11 月的 runc 三连（CVE-2025-31133/52565/52881 masked-path 与 `/dev/console`），以及 BuildKit Leaky Vessels CVE，含完整 PoC 与版本矩阵。
- references/privileged-misconfig-escape.md —— `--privileged`/capability 逃逸：cgroup-v1 `release_agent`、`core_pattern`、`hostPID`+`nsenter`、挂载的 docker/containerd socket，以及 `hostPath`/`/` 挂载，含完整脚本。
- references/nvidia-gpu-escape.md —— NVIDIAScape（CVE-2025-23266 `LD_PRELOAD` OCI-hook）与 NVIDIA Container Toolkit 中的 CVE-2024-0132 / CVE-2025-23359 TOCTOU 挂载逃逸；构建并运行的 PoC。
- references/k8s-rbac-escalation.md —— RBAC 提权（通配符、`escalate`/`bind`、`pods/exec`、身份冒充）、SA-token 收集、`nodes/proxy` GET → kubelet WebSocket exec RCE，以及开放的 kubelet :10250。
- references/ingress-admission-attacks.md —— IngressNightmare（CVE-2025-1974 + annotation 注入链）、admission-webhook 滥用，以及 controller SA 如何导致集群范围的 secret 窃取。
- references/node-host-pivot.md —— 逃逸后作战手册：从一个节点到整个集群——etcd 掠夺、kubelet/crictl、跨 pod 挖掘 SA-token、云 IMDS 角色窃取，以及防御性制衡措施。

---

> 来源：[offensive-claude](https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/container-k8s-escape/SKILL.md)
> 作者：hypnguyen1209；许可证：MIT
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
> 上游 references/scripts 未随本技能导入；需要时请查看 source 中的同目录文件。
