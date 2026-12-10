---
name: info-disclosure
title: 敏感信息泄露
platforms: [butian, cnvd, tencent, xiaomi, kuaishou, alibaba, bytedance, baidu, jd, meituan, netease]
severity_hint: 低危~高危
tags: [信息泄露, 配置, 密钥, 源码]
---

# 敏感信息泄露

## 适用场景

`.git`/`.svn`、`.env`、备份文件、Swagger/Actuator、source map、日志、错误堆栈、云存储桶、JS 中的密钥、员工通讯录。

## 授权范围内验证思路

1. 常见路径探测保持低频：`/.git/config`、`/.env`、`/backup.zip`、`/actuator/env`、`/swagger-ui.html`、`/debug`。
2. 前端 JS 提取 API 地址与硬编码密钥；source map 还原源码。
3. 云存储桶确认可匿名列目录/下载；只取 1 个证明文件。
4. 错误页触发堆栈：传错误参数类型、畸形 JSON、超大字段。
5. 拿到凭证类信息时，**不要使用**，只证明其有效性范围（如只读验证 1 次）。

## 高危信号

- 可下载数据库备份、源码包、包含真实 PII 的导出文件。
- 云 AK/SK、数据库密码、第三方 token 有效。
- 管理后台/内部系统未授权可访问。
- 堆栈暴露内网地址与依赖版本。

## 报告要点

- 写清 URL、读取到的敏感字段类型与量级（脱敏）。
- 影响：可进一步利用的路径（数据库、云资源、内部系统）。
- 修复建议：删除公开文件、权限校验、密钥轮换、关闭调试、Source map 私有化。
- 报告中密钥一律打码，禁止贴完整凭证。

## 平台提示

- 单纯“版本号/框架指纹”通常不收；需证明敏感性与利用价值。
- CNVD 更关注“可导致进一步攻击”的配置缺陷，纯信息展示可能低危。
