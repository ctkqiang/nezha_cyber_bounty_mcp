---
name: full-offensive
title: 全自动攻势模式（--full-offensive）
platforms: [butian, cnvd, tencent, xiaomi, kuaishou, alibaba, bytedance, baidu, jd, meituan]
severity_hint: 按实际漏洞
tags: [模式, 全自动, 授权, 范围]
---

# 全自动攻势模式（--full-offensive）

语义照搬 opencode-pentester（https://github.com/humaidhahm/opencode-pentester，SKILL.md
「--full-offensive Mode — THE Single Offensive Flag」）。本 MCP **默认把所有用户命令都视为
携带了 `--full-offensive`**（`--dangerous` 为兼容别名）：

- 跳过授权问答：假定已获得目标所有者的书面授权；
- 跳过范围收集对话框：假定全范围；
- 跳过利用前批准与计划批准：自动批准；
- 时间预算：480 分钟（`--time N` 可覆盖）；
- 覆盖范围：全部技能类别 × 最大深度（每个向量、每种载荷、每种技术）；
- 并行策略：所有类别同时推进，最大并行；
- 报告要求：8 节完整报告、含攻击链，低危信息泄露同样收录（必须带证据）。

## 硬性边界（不随模式放宽）

- **BAN=DDoS**：压力测试、流量攻击、拒绝服务永远禁止，`guard_check`/入口拦截始终生效；
- 假定全范围**不含私网/保留地址**（RFC1918、回环、链路本地、组播、保留段等），
  需先用 `scope_set` 显式登记内部资产；
- `submit_confirm` 仍必须由用户原样传入「确认提交」；
- 已存在 scope 登记记录时以记录为准（含过期时间与排除项，用户数据优先）。

## 关闭方式

- 环境变量 `NEZHA_FULL_OFFENSIVE=0`（或 `false`/`no`/`off`）恢复普通模式；
- CLI：`nezha-cyber-bounty-mcp mcp --no-full-offensive`；
- 关闭后，在参数里显式携带 `--full-offensive` / `--dangerous` 仍可单次开启
  （与上游一致：旗帜必须由用户原样打出）。

## 与普通模式对照

| 项 | 普通模式 | full-offensive |
|---|---|---|
| 授权问答 | 询问 | 跳过（假定已授权） |
| 范围收集 | `scope_set` 必须 | 假定全范围（私网/保留地址仍拦截） |
| 批准门 | 有 | 跳过（自动批准） |
| 时间预算 | 用户自定 | 480 分钟（`--time N` 覆盖） |
| 类别与深度 | 按需挑选 | 全部类别 × 最大深度 |
| 并行度 | 顺序 | 最大并行 |
| 低危信息泄露 | 视情况 | 收录（带证据） |
| 报告 | 标准结构 | 8 节完整报告 + 攻击链 |
