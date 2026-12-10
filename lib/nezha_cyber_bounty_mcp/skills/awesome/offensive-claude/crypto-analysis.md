---
name: crypto-analysis
title: 密码学分析
description: 当评估密码学时使用 —— TLS/PKI 审计、RSA/ECC 密钥攻击、ECDSA nonce 格恢复、对称/AEAD 误用、JWT/JOSE 伪造、哈希破解、后量子迁移审查
platforms: [all]
severity_hint: 按实际影响评估
tags: [offensive-claude, crypto-analysis]
source: https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/crypto-analysis/SKILL.md
license: MIT
author: hypnguyen1209
---

# 密码学分析

## 何时启用

- 审计 TLS/SSL/SSH 配置与 X.509 PKI（密码套件、降级、协议缺陷）
- 审查源码或捕获流量中的密码学实现
- 攻击弱 RSA/ECC 密钥（CTF 与真实世界弱密钥卫生）
- 从重用或有偏 nonce 中恢复 ECDSA/DSA 私钥（格/HNP）
- 利用对称/AEAD 误用：填充预言、GCM nonce 重用、密钥承诺
- 伪造 JWT/JOSE token（算法混淆、none、jwk/jku/kid 注入）
- 破解口令哈希并评估 KDF 强度
- 评估后量子就绪度（“先收集、后解密”暴露面）

## 技术映射

| 技术 | ATT&CK | CWE | 参考 | 脚本 |
|-----------|--------|-----|-----------|--------|
| TLS 密码套件/协议降级审计 | T1600.001 | CWE-326 | references/tls-pki-audit.md | scripts/tls_audit.py |
| Terrapin SSH 前缀截断（CVE-2023-48795） | T1557 | CWE-222 | references/tls-pki-audit.md | scripts/tls_audit.py |
| Marvin/Bleichenbacher RSA 时序预言 | T1600 | CWE-208 | references/tls-pki-audit.md | scripts/tls_audit.py |
| X.509 / CT 日志影子资产发现 | T1589 | CWE-295 | references/tls-pki-audit.md | scripts/tls_audit.py |
| RSA 弱密钥分解（Fermat/Wiener/公共模数） | T1600 | CWE-326 | references/rsa-attacks.md | scripts/rsa_attack.py |
| Coppersmith 部分密钥与 ROCA（CVE-2017-15361） | T1600 | CWE-310 | references/rsa-attacks.md | scripts/rsa_attack.py |
| Hastad 广播攻击 / 批量 GCD | T1600 | CWE-326 | references/rsa-attacks.md | scripts/rsa_attack.py |
| ECDSA nonce 重用密钥恢复 | T1552.004 | CWE-323 | references/ecc-nonce-attacks.md | scripts/ecdsa_lattice.py |
| 有偏 nonce 格/HNP（Minerva、PuTTY CVE-2024-31497） | T1552.004 | CWE-1241 | references/ecc-nonce-attacks.md | scripts/ecdsa_lattice.py |
| 通灵签名（0,0）（CVE-2022-21449） | T1606.001 | CWE-347 | references/ecc-nonce-attacks.md | scripts/ecdsa_lattice.py |
| CBC 填充预言（逐字节解密） | T1040 | CWE-209 | references/symmetric-aead.md | scripts/padding_oracle.py |
| AES-GCM nonce 重用“forbidden attack” | T1040 | CWE-323 | references/symmetric-aead.md | scripts/gcm_nonce_reuse.py |
| AEAD 密钥承诺 / 隐形蝾螈 / 分区预言 | T1606 | CWE-347 | references/symmetric-aead.md | scripts/gcm_nonce_reuse.py |
| JWT 算法混淆 RS256→HS256（CVE-2024-54150） | T1606.001 | CWE-347 | references/jwt-jose.md | scripts/jwt_forge.py |
| JWT alg=none / jwk / jku / kid 注入 | T1606.001 | CWE-347 | references/jwt-jose.md | scripts/jwt_forge.py |
| 哈希识别与 GPU 破解 | T1110.002 | CWE-916 | references/hash-pq.md | scripts/hash_triage.py |
| 弱 KDF / 快速哈希口令存储 | T1110.002 | CWE-916 | references/hash-pq.md | scripts/hash_triage.py |
| 后量子 / HNDL 暴露面审查 | T1600 | CWE-327 | references/hash-pq.md | scripts/tls_audit.py |

## 快速开始

```bash
# 0. 一次完成 TLS/PKI 态势检查（降级、ROBOT、SWEET32、Terrapin、证书/CT）
python3 scripts/tls_audit.py target.com:443 --ssh target.com:22 --ct --json out.json
testssl.sh --full --robot --sweet32 https://target.com   # 用权威工具交叉验证

# 1. 对捕获的公钥进行 RSA 弱密钥分类
python3 scripts/rsa_attack.py --pubkey server.pem --ct ciphertext.b64 --auto
#   尝试 Fermat（p~=q）、Wiener（小 d）、批量 GCD/公共模数、ROCA 指纹

# 2. 从签名语料库恢复 ECDSA 密钥（重用或有偏）
python3 scripts/ecdsa_lattice.py recover sigs.json --curve secp256r1 --known-msb 4
#   重用：需要 2 个具有相同 r 的签名；有偏：取决于泄漏，约 256-1200 个签名

# 3. 对称/AEAD 误用
python3 scripts/padding_oracle.py --url https://t/dec --ct $CT --block 16   # CBC 预言
python3 scripts/gcm_nonce_reuse.py forbidden ct1.bin ct2.bin --nonce $N     # 恢复 H + 伪造

# 4. JWT 伪造链
python3 scripts/jwt_forge.py confusion --pubkey jwt_pub.pem --claims '{"role":"admin"}'
python3 scripts/jwt_forge.py none      --claims '{"sub":"admin"}'

# 5. 哈希分类 + 破解计划
python3 scripts/hash_triage.py hashes.txt            # 识别并输出 hashcat -m / john 格式
hashcat -m 22000 capture.hc22000 wl.txt -r rules/best64.rule
```

## OPSEC 与检测（摘要）

| 技术 | 遥测 / IOC | 检测（Sigma/EDR） | OPSEC 备注 |
|-----------|-----------------|-----------------------|------------|
| TLS 扫描 / testssl | 握手突发、大量密码套件重协商、畸形 ClientHello | NIDS：单一来源的 TLS 告警率高；Zeek `ssl.log` 异常的密码套件提议 | 限速，分散到多个源 IP；被动证书/CT 侦察不会在目标侧留下痕迹 |
| Marvin/ROBOT 预言探测 | 约 10^4–10^6 次 RSA 解密、反复发送畸形的 pre-master/CMS | WAF/IDS：TLS 解密错误峰值、大小一致的 Payload | 极其嘈杂；仅针对授权主机；使用最小查询预算 |
| Terrapin MitM | 注入 SSH_MSG_IGNORE、NEWKEYS 处的序列号缺口 | SSH 服务器记录 `kex` 不匹配；netflow 显示在路径上的设备 | 需要主动 MitM；会被 strict-kex 对端检测到；若存在 `kex-strict` 则中止 |
| ECDSA nonce 收集 | 批量签名收集（Git、TLS、SSH、区块链） | 基本离线 —— 一旦捕获签名即无目标遥测 | 收集是被动的；恢复是离线的；在报告中给出轮换密钥建议 |
| CBC 填充预言 | 数千次解密请求，交替使用有效/无效填充 | Web 日志：对单个端点约 256×块数 的请求；Sigma 针对 4xx 突发 | 非常嘈杂（256×块数×消息数）；限速、随机化时序 |
| GCM nonce 重用 / 分区预言 | 重复的 (nonce,key) 对；多密钥密文 blob | 应用密码学审计；在日志中标记重用的 IV | 一旦捕获两段密文，forbidden attack 的数学计算即可离线完成 |
| JWT 伪造 | 异常的 `alg`、外部 `jku`/`x5u` 获取、全零 ES 签名 | Sigma：预期 RS 却出现 `alg:none`/HS 的 JWT；外连到攻击者 JWKS URL | 每个伪造 token 只是一次请求；噪声极小 |
| 哈希破解 | 目标上无（离线） | 不适用，除非在线喷洒（则属 T1110） | 离线；保护静态战利品；未经授权范围绝不进行在线喷洒 |

## 深度分析

- **references/tls-pki-audit.md** —— TLS/SSL/SSH 态势：密码套件/协议降级、Terrapin（CVE-2023-48795）、Marvin/Bleichenbacher（CVE-2022-4304、CVE-2024-2236）、SWEET32/DROWN/Logjam/POODLE、X.509 与 Certificate-Transparency 分析。
- **references/rsa-attacks.md** —— 弱密钥分解：Fermat、Wiener、公共模数、Hastad 广播、Coppersmith 部分密钥、批量 GCD、ROCA（CVE-2017-15361）；RsaCtfTool / cado-nfs / SageMath 工作流。
- **references/ecc-nonce-attacks.md** —— ECDSA/DSA nonce 重用、有偏 nonce 格/HNP 恢复（Minerva、PuTTY CVE-2024-31497）、无效曲线攻击、通灵签名（CVE-2022-21449）。
- **references/symmetric-aead.md** —— 分组密码模式误用：ECB 检测、CBC 填充预言、CTR/GCM nonce 重用（forbidden attack）、AEAD 密钥承诺 / 隐形蝾螈 / 分区预言。
- **references/jwt-jose.md** —— JWT/JOSE token 伪造：算法混淆（CVE-2024-54150）、alg=none、jwk/jku/x5u/kid 注入、弱密钥破解、库级 CVE 全貌。
- **references/hash-pq.md** —— 哈希识别、现代 GPU 破解经济学（RTX 40/50 系列）、KDF 强度评级，以及后量子迁移 / “先收集、后解密”评估（ML-KEM/ML-DSA、混合 TLS、密码学敏捷性）。

---

> 来源：[offensive-claude](https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/crypto-analysis/SKILL.md)
> 作者：hypnguyen1209；许可证：MIT
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
> 上游 references/scripts 未随本技能导入；需要时请查看 source 中的同目录文件。
