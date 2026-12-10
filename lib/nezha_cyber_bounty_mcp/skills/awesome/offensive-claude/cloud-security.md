---
name: cloud-security
title: 云安全与攻击
description: 用于攻击 AWS/Azure/GCP 云时——IAM/身份提权、IMDS/元数据 SSRF、Entra 设备代码与 PRT 窃取、GCP 模拟链、Kubernetes/容器逃逸、IaC/CI-CD 联合身份滥用
platforms: [all]
severity_hint: 按实际影响评估
tags: [offensive-claude, cloud-security]
source: https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/cloud-security/SKILL.md
license: MIT
author: hypnguyen1209
---

# 云安全与攻击

## 使用场景

- 针对 AWS、Azure（Entra ID）或 GCP 的云渗透测试 / 红队行动
- IAM / 身份提权以及跨账户或跨租户横向移动
- 从云上计算资源可触及的已失陷 Web 应用或 SSRF——窃取元数据凭据
- Kubernetes / 容器评估、节点突破、集群接管
- CI/CD 与 IaC 审查：Terraform state、OIDC 联合身份信任策略、流水线机密
- 失陷后利用：机密提取、横向移动、在云控制面持久化

## 技术映射

| 技术 | ATT&CK | CWE | 参考 | 脚本 |
|-----------|--------|-----|-----------|--------|
| AWS IAM 提权（CreatePolicyVersion、PassRole、AttachPolicy） | T1098.001 | CWE-269 | references/aws-iam-privesc.md | scripts/aws_privesc_enum.py |
| AWS `sts:AssumeRoot` 成员账户提权 | T1078.004 | CWE-269 | references/aws-iam-privesc.md | scripts/aws_privesc_enum.py |
| 跨账户 confused deputy / 缺少 ExternalId | T1078.004 | CWE-441 | references/aws-iam-privesc.md | scripts/oidc_trust_auditor.py |
| IMDS / 元数据 SSRF 凭据窃取（AWS/Azure/GCP） | T1552.005 | CWE-918 | references/imds-metadata-ssrf.md | scripts/imds_harvester.py |
| EKS 节点凭据 → IRSA / Pod Identity 横向移动 | T1552.007 | CWE-668 | references/imds-metadata-ssrf.md | scripts/imds_harvester.py |
| Entra 设备代码钓鱼 → PRT / 设备加入 | T1528 | CWE-287 | references/azure-entra-attacks.md | scripts/entra_device_code_phish.py |
| FOCI 刷新令牌族滥用 | T1550.001 | CWE-613 | references/azure-entra-attacks.md | scripts/entra_device_code_phish.py |
| Azure 托管标识 / 应用管理员 → SP 提权 | T1098.001 | CWE-269 | references/azure-entra-attacks.md | scripts/imds_harvester.py |
| GCP `actAs` + 资源创建模拟链 | T1078.004 | CWE-269 | references/gcp-attacks.md | scripts/gcp_impersonation_mapper.py |
| GCP `serviceAccountTokenCreator` 令牌链 | T1528 | CWE-269 | references/gcp-attacks.md | scripts/gcp_impersonation_mapper.py |
| Vertex AI P4SA / Ray 头节点提权 | T1078.004 | CWE-732 | references/gcp-attacks.md | scripts/gcp_impersonation_mapper.py |
| 容器逃逸（runc Leaky Vessels CVE-2024-21626） | T1611 | CWE-668 | references/kubernetes-container-escape.md | - |
| IngressNightmare（CVE-2025-1974）集群接管 | T1190 | CWE-94 | references/kubernetes-container-escape.md | scripts/k8s_can_i_abuse.py |
| K8s RBAC 提权（pods/exec、token 挂载、node proxy） | T1078 | CWE-269 | references/kubernetes-container-escape.md | scripts/k8s_can_i_abuse.py |
| Terraform state 机密提取 | T1552.001 | CWE-312 | references/iac-secrets-ci-cd.md | scripts/oidc_trust_auditor.py |
| OIDC 联合身份信任策略滥用（GitHub/TF Cloud） | T1199 | CWE-441 | references/iac-secrets-ci-cd.md | scripts/oidc_trust_auditor.py |

## 快速开始

```bash
# --- 0. 识别你所在的位置 ---
aws sts get-caller-identity                       # AWS
az account show && az ad signed-in-user show      # Azure
gcloud auth list && gcloud config get-value project  # GCP

# --- 1. AWS：先枚举，再映射提权路径 ---
python3 scripts/aws_privesc_enum.py --profile compromised --json paths.json
cloudfox aws --profile compromised all-checks      # 备选：广泛清点
pacu  # > run iam__enum_permissions ; run iam__privesc_scan

# --- 2. SSRF / 元数据：从可触及的计算目标中窃取凭据 ---
python3 scripts/imds_harvester.py --ssrf "https://app/fetch?url=" --provider aws
python3 scripts/imds_harvester.py --local --provider azure --resource https://vault.azure.net/

# --- 3. Azure Entra：通过设备代码钓鱼获取令牌（仅限授权钓鱼） ---
python3 scripts/entra_device_code_phish.py --resource https://graph.microsoft.com \
    --client-id 29d9ed98-a469-4536-ade2-f981bc1d605e   # Auth Broker -> PRT 路径

# --- 4. GCP：构建服务账户模拟图 ---
python3 scripts/gcp_impersonation_mapper.py --project TARGET --out gcp_graph.json

# --- 5. Kubernetes：这个令牌能做什么，我们能否逃逸？ ---
python3 scripts/k8s_can_i_abuse.py --kubeconfig ./kubeconfig
kubectl auth can-i --list ; peirates

# --- 6. CI/CD + IaC：审计联合身份信任 + 导出 state 中的机密 ---
python3 scripts/oidc_trust_auditor.py --profile compromised
aws s3 cp s3://tf-state/prod/terraform.tfstate - | jq '.. | .password? // empty'
```

## OPSEC 与检测（摘要）

| 技术 | 遥测 / IOC | 检测（Sigma / EDR / 云） | OPSEC 备注 |
|-----------|-----------------|---------------------------------|------------|
| IAM 提权 API 调用 | CloudTrail `CreatePolicyVersion`、`AttachUserPolicy`、`CreateLoginProfile` | 对非 IAM 管理员主体发起的 IAM 写入告警；GuardDuty `PrivilegeEscalation:IAMUser/*` | 复用已有的管理员会话；避免触发异常检测的大规模枚举 |
| `sts:AssumeRoot` | CloudTrail `AssumeRoot`（仅限区域） | Elastic "AssumeRoot by Rare User and Member Account"（新词规则） | 稀有事件检测会在每个（主体、成员账户）首次使用时触发 |
| IMDS SSRF | Web 层到 169.254.169.254 的 VPC 流；来自新 ASN 的 STS 使用 | GuardDuty `UnauthorizedAccess:IAMUser/InstanceCredentialExfiltration*`（凭据在实例外使用） | 尽量从相同出口 IP 使用凭据；凭据会过期——尽快刷新 |
| Entra 设备代码钓鱼 | 登录日志 `authenticationProtocol=deviceCode`；Auth Broker 客户端 `29d9ed98-...`；新设备注册 | Sentinel 设备代码异常；CA "block device code flow" | 密码重置后令牌仍然有效；设备加入 = 抗 MFA 的持久化 |
| GCP 模拟 | Admin Activity + Data Access 日志中的 `GenerateAccessToken` / `generateAccessToken` | 对缺少文档化链条的主体发起模拟告警 | 需要启用 Data Access（`DATA_READ`）审计日志才能看到令牌签发 |
| 容器逃逸（runc） | 从 `/proc/self/fd/*` 工作目录启动的新进程；宿主二进制写入；容器内 `nsenter` | Falco `Container escape`/`Drop and execute new binary`；runc ≤1.1.11 清点 | 覆写宿主 runc → 噪声大；为隐蔽性优先只读访问宿主文件系统 |
| IngressNightmare | NGINX ingress pod 从 `/proc` 加载 `.so`；控制器发起出站连接 | Falco/Sysdig "IngressNightmare" 共享库加载；ingress-nginx < 1.11.5/1.12.1 | 利用点命中准入 webhook（通常仅内网可达）——外部噪声低 |
| OIDC 信任滥用 | 来自意外 `sub`/仓库的 CloudTrail `AssumeRoleWithWebIdentity` | 对 `aud`/`sub` 不匹配的 web 身份代入告警；RCP 阻断 | 通配符 `sub`（`org:foo*`）仍可被利用；无需凭据 |

## 深入阅读

- **references/aws-iam-privesc.md** —— 经典 + 2024 年 IAM 提权链、`sts:AssumeRoot`、跨账户 confused deputy / ExternalId、Cognito、机密窃取；逐个 API 的检测。
- **references/imds-metadata-ssrf.md** —— IMDSv1/v2 机制、SSRF 绕过、Azure 与 GCP 元数据令牌窃取、EKS 节点凭据 → IRSA/Pod Identity 横向移动。
- **references/azure-entra-attacks.md** —— Storm-2372 设备代码 → PRT → 设备加入链、FOCI 令牌族、托管标识滥用、应用管理员 → 服务主体 → 全局管理员。
- **references/gcp-attacks.md** —— `actAs` + 资源创建模拟、`serviceAccountTokenCreator` 链、Cloud Functions 接管、Vertex AI ModeLeak/P4SA/Ray 提权。
- **references/kubernetes-container-escape.md** —— runc Leaky Vessels（CVE-2024-21626）、特权/hostPID/Docker socket 逃逸、IngressNightmare（CVE-2025-1974）、RBAC 原语、kubelet/etcd。
- **references/iac-secrets-ci-cd.md** —— Terraform state 机密提取、OIDC 联合身份信任策略滥用（GitHub Actions / Terraform Cloud）、流水线机密窃取、RCP/SCP 防御。

---

> 来源：[offensive-claude](https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/cloud-security/SKILL.md)
> 作者：hypnguyen1209；许可证：MIT
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
> 上游 references/scripts 未随本技能导入；需要时请查看 source 中的同目录文件。
