---
name: ssrf
title: 服务端请求伪造（SSRF）
platforms: [butian, cnvd, tencent, xiaomi, kuaishou, alibaba, bytedance, baidu, jd, meituan, huawei]
severity_hint: 中危~严重
tags: [SSRF, 云元数据, 内网]
---

# 服务端请求伪造

## 适用场景

URL 抓取/预览、图片代理、Webhook 回调、PDF/截图生成、导入远程文件、RSS 订阅、OAuth 回调校验。

## 授权范围内验证思路

1. 用你自己控制的域名/回连地址确认请求确实由服务端发出（DNS 日志或 HTTP 请求记录）。
2. 逐步验证协议与目标：`http/https` → 内网地址 → 云元数据（**仅在授权且非生产影响下**）。
3. 云环境关注：
   - AWS `http://169.254.169.254/latest/meta-data/`
   - GCP `http://metadata.google.internal/computeMetadata/v1/`（需 `Metadata-Flavor: Google`）
   - Azure `http://169.254.169.254/metadata/instance?api-version=...`（需 `Metadata: true`）
4. 防御绕过测试：十进制/十六进制 IP、短域名、DNS rebinding、302 跳转、IPv6。
5. 只读取证明所需的 1-2 个字段（如实例 ID、角色名），不导出凭证。

## 高危信号

- 可访问云元数据并拿到临时凭证（严重）。
- 可探测内网服务并读取响应（高危）。
- 可访问 Redis/Elasticsearch 等未授权服务。
- PDF 生成器可读本地文件（结合 file://）。

## 报告要点

- 说明入口参数、回连证据、可达目标与返回内容（脱敏）。
- 明确影响：内网探测、凭证泄露、数据读取。
- 修复建议：协议/域名白名单、禁止内网/元数据地址、禁用跳转、DNS 解析后校验、网络层隔离。

## 平台提示

- 仅“能发起请求但无回显/无影响”常被判低危或忽略，尽量证明可达内容。
- 云凭证相关务必脱敏，报告里不要放完整 AK/SK。
