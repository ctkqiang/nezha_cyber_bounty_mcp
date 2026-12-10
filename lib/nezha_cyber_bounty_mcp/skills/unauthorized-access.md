---
name: unauthorized-access
title: 未授权访问与暴露面
platforms: [butian, cnvd, tencent, xiaomi, kuaishou, alibaba, bytedance, baidu, jd, huawei]
severity_hint: 中危~严重
tags: [未授权, 暴露面, 中间件, 管理后台]
---

# 未授权访问与暴露面

## 适用场景

Redis/MongoDB/Elasticsearch、Docker API、Kubernetes API、Jenkins、Actuator、管理后台、内部 API、消息队列。

## 授权范围内验证思路

1. 低频率探测常见端口与路径，确认服务归属在授权范围内。
2. 只做**只读**证明：
   - Redis `INFO`、`KEYS` 取 1 个键名。
   - Elasticsearch `/_cat/indices`。
   - Actuator `/env`、`/heapdump`（只读少量）。
   - K8s `/version`、`/api`（不创建资源）。
3. 严禁写入、删除、创建账号、反弹 shell。
4. 发现可写权限时只记录，不再操作。

## 高危信号

- 数据库/缓存可未授权读写。
- 容器编排 API 可创建 Pod/执行命令。
- 管理后台无认证即可访问敏感功能。
- 内部 API 可读取用户数据。

## 报告要点

- 写清地址、端口、协议、返回证明（脱敏）。
- 影响：数据泄露、集群控制、横向移动。
- 修复建议：认证与网络隔离、最小暴露面、默认口令整改、安全组收敛。

## 平台提示

- 云厂商/企业 SRC 对“公网暴露的中间件”较重视，但需证明数据或控制能力。
- 不要执行写操作；CNVD 报告需写明版本与暴露条件。
