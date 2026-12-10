---
name: cicd-supply-chain
title: CI/CD 流水线投毒与供应链攻击
description: 用于攻击或审计 CI/CD 流水线或软件供应链时——pwn request、被投毒的流水线执行、被攻陷/可变标签的 action、依赖混淆、注册表蠕虫、runner 后门、OIDC 信任滥用、SLSA/来源证明
platforms: [all]
severity_hint: 按实际影响评估
tags: [offensive-claude, cicd-supply-chain]
source: https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/cicd-supply-chain/SKILL.md
license: MIT
author: hypnguyen1209
---

# CI/CD 流水线投毒与供应链攻击

## 何时启用

- 审计或攻击 GitHub Actions / GitLab CI / Jenkins 流水线以获取代码执行
- 搜寻 `pull_request_target` / `workflow_run` “pwn request”以及被投毒的流水线执行（PPE）
- 评估被攻陷的第三方 Action、可变版本标签以及 Actions 缓存投毒
- 依赖混淆、typo/slopsquatting，以及恶意包/安装钩子 Payload
- 自托管 / 非临时 runner 滥用与 runner 后门
- CI 机密外泄与 OIDC 云角色（AWS/GCP/Azure）信任策略滥用
- 验证 SLSA 构建来源与签名门禁（防御 / 蓝队验证）

## 技术地图

| 技术 | ATT&CK | CWE | 参考 | 脚本 |
|-----------|--------|-----|-----------|--------|
| Pwn request（`pull_request_target` 检出 fork head） | T1195.001 | CWE-269 | references/pipeline-poisoning.md | scripts/workflow_auditor.py |
| 脚本注入（`${{ github.event.* }}` 进入 `run:`） | T1059 | CWE-94 | references/pipeline-poisoning.md | scripts/workflow_auditor.py |
| 直接 / 间接 PPE（工作流或构建文件修改） | T1195.001 | CWE-913 | references/pipeline-poisoning.md | scripts/workflow_auditor.py |
| GitLab `.gitlab-ci.yml` 投毒 / pipeline-as-user（CVE-2024-6678） | T1648 | CWE-863 | references/pipeline-poisoning.md | scripts/workflow_auditor.py |
| 通过可变标签攻陷 Action（CVE-2025-30066 tj-actions） | T1195.001 | CWE-494 | references/action-dependency-compromise.md | scripts/malicious_action_scanner.py |
| 传递性 Action 攻陷（CVE-2025-30154 reviewdog） | T1195.001 | CWE-1357 | references/action-dependency-compromise.md | scripts/malicious_action_scanner.py |
| Actions 缓存投毒（跨工作流提权） | T1525 | CWE-349 | references/action-dependency-compromise.md | scripts/malicious_action_scanner.py |
| 依赖混淆（公共注册表上的内部名称） | T1195.002 | CWE-427 | references/package-registry-attacks.md | scripts/dependency_confusion.py |
| Typo / slopsquatting + 恶意安装钩子 | T1195.002 | CWE-829 | references/package-registry-attacks.md | scripts/dependency_confusion.py |
| 自复制注册表蠕虫（Shai-Hulud npm） | T1195.002 | CWE-829 | references/package-registry-attacks.md | scripts/malicious_action_scanner.py |
| 自托管 / 非临时 runner 滥用与后门 | T1199 | CWE-668 | references/runner-attacks.md | scripts/runner_recon.sh |
| Jenkins Script Console RCE（`/script`，CVE-2024-23897） | T1648 | CWE-306 | references/runner-attacks.md | scripts/runner_recon.sh |
| CI 机密外泄（`toJSON(secrets)`、GhostAction） | T1552.004 | CWE-522 | references/secrets-oidc-abuse.md | scripts/oidc_trust_auditor.py |
| OIDC 信任策略滥用（缺失/`*` `sub`、错误的 org 通配符） | T1078.004 | CWE-1390 | references/secrets-oidc-abuse.md | scripts/oidc_trust_auditor.py |
| 构建来源 / 签名门验证（防御） | T1195 | CWE-347 | references/build-integrity-defense.md | scripts/provenance_verify.sh |

## 快速开始

```bash
# 0. 侦察：枚举组织内的 workflows、触发器、使用的 actions（只读 token）
gh repo list ORG --limit 1000 --json nameWithOwner -q '.[].nameWithOwner' > repos.txt
python3 scripts/workflow_auditor.py --repos repos.txt --token "$GH_TOKEN" --out findings.json

# 1. 对任何已克隆的仓库做静态审计，查找 pwn-request + 注入 sink（离线，无需 token）
git clone https://github.com/ORG/REPO && python3 scripts/workflow_auditor.py --path REPO

# 2. 标记有风险/可变的第三方 Action 引用（未固定标签 = 供应链暴露）
python3 scripts/malicious_action_scanner.py --path REPO --check-pins --check-known-bad

# 3. 依赖混淆：查找未在公共注册表注册的内部名称
python3 scripts/dependency_confusion.py --manifest REPO/package.json --registry npm
python3 scripts/dependency_confusion.py --manifest REPO/requirements.txt --registry pypi

# 4. OIDC 滥用：审计绑定到 GitHub OIDC 提供方的 AWS IAM 信任策略
python3 scripts/oidc_trust_auditor.py --provider github --cloud aws --profile target

# 5. Runner 侦察（在交战期间于被攻陷的自托管 runner 上运行）
bash scripts/runner_recon.sh

# 6. 防御验证：在 promote 之前验证 SLSA 来源 + cosign 签名
bash scripts/provenance_verify.sh --image ghcr.io/org/app:tag --repo org/app
```

推荐 OSS 工具：`gato-x`（攻击性 GHA 枚举/PPE）、`zizmor`/`octoscan`/`poutine`/`raven`
（静态工作流分析）、`step-security/harden-runner`（出口控制）、`cosign`+`slsa-verifier`（门禁）。

## OPSEC 与检测（摘要）

| 技术 | 遥测 / IOC | 检测（Sigma/EDR） | OPSEC 说明 |
|-----------|-----------------|------------------------|------------|
| Pwn request / PPE | Fork PR 触发特权运行；PR 中新增 `.github/workflows/*`；出站到非允许列表主机 | GH 审计日志 `workflows`；对 runner 出站到新域名的 Sigma；CI 中的 zizmor | Payload 在构建日志中运行；公共仓库日志全球可读——假设会被检测 |
| 被攻陷 Action / 可变标签 | Action ref 解析到新 SHA；标签 force-push 事件；action 源码中的 base64 | 对比解析后的 SHA 与锁文件；对审计日志中的标签重指向告警 | 标签重指向会在组织侧记录；固定 SHA 的受害者免疫 |
| 缓存投毒 | 由只读/低权限 job 写入的缓存键，被发布 job 恢复 | 监控 `actions/cache` 保存/恢复键的所有权；来源不匹配 | 跨工作流存活；比直接编辑更难归因 |
| 依赖混淆 | 构建主机在安装时出站；包版本异常（非常高的版本） | EDR 进程树 `npm/pip` -> `curl/node -e`；注册表遥测 | 更高的公共版本在解析器中胜出；若强制使用作用域注册表则噪声较大 |
| 注册表蠕虫（Shai-Hulud） | `bundle.js` postinstall；`trufflehog filesystem /`；公开的 `Shai-Hulud` 仓库；`shai-hulud-workflow.yml` | EDR：npm 子进程派生 trufflehog/git push；对工作流文件创建的 Sigma | 自我传播 = 响亮且快速；会烧掉维护者 token |
| Runner 后门 | 恶意 runner 注册；主机上的持久进程；仅出站到 github.com | Runner 主机 EDR；GH 审计 `self_hosted_runner` 事件；每 runner 一个 job | 流量与 github.com 混合；非临时 = 持久化 |
| 机密外泄 / `toJSON(secrets)` | run 步骤中的 `${{ toJSON(secrets) }}`；将 base64 POST 到 webhook | 静态扫描 `toJSON(secrets)`；出口允许列表 | GitHub 在日志中掩码为 `***`——编码可绕过掩码 |
| OIDC 信任滥用 | `AssumeRoleWithWebIdentity`；CloudTrail `userName` = `repo:org/repo:ref` | CloudTrail 对联合主体的过滤；IAM Access Analyzer 外部发现 | 短期凭证，日志中归属到仓库；AWS 阻止新的不良策略（2025 年 6 月） |

## 深度阅读

- references/pipeline-poisoning.md —— Pwn request、PPE（直接/间接）、脚本注入、GitLab/Jenkins 流水线投毒，附有漏洞+修复后的 YAML 以及可用的漏洞利用 PR Payload。
- references/action-dependency-compromise.md —— 第三方 Action 攻陷、可变 git 标签、tj-actions（CVE-2025-30066）/ reviewdog（CVE-2025-30154）链，以及 Actions 缓存投毒；SHA 固定检测。
- references/package-registry-attacks.md —— 依赖混淆、typo/slopsquatting、恶意安装钩子，以及 Shai-Hulud 自复制 npm 蠕虫及具体 IOC。
- references/runner-attacks.md —— 自托管 / 非临时 runner 滥用、JIT/临时加固、runner 后门，以及 Jenkins Script Console RCE。
- references/secrets-oidc-abuse.md —— CI 机密枚举/外泄（GhostAction）、`toJSON(secrets)`，以及 AWS/GCP/Azure OIDC 信任策略配置错误。
- references/build-integrity-defense.md —— SLSA 来源、in-toto 证明、Sigstore/cosign 无密钥签名、slsa-verifier 门禁，以及准入控制强制执行（防御性制衡）。

---

> 来源：[offensive-claude](https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/cicd-supply-chain/SKILL.md)
> 作者：hypnguyen1209；许可证：MIT
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
> 上游 references/scripts 未随本技能导入；需要时请查看 source 中的同目录文件。
