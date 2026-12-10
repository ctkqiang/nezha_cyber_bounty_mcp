# 第三方内容

## 来源

`lib/nezha_cyber_bounty_mcp/skills/awesome/` 下的 232 个 Markdown 文件是
以下两个上游项目的中文逐句翻译。

### awesome-offensive-security-skills

- 仓库：<https://github.com/akashrpatil/awesome-offensive-security-skills>
- 路径：`skills/`
- 提交：`529e1f36ec42d2c5f5d81f1f499a640ddbfad92b`（2026-03-29）
- 许可证：Apache License 2.0（仓库 LICENSE）；个别文件另行声明 MIT 或
  Apache-2.0，译文保留该声明。
- 作者：以每个文件 front matter 的 `author` 为准；未署名文件标注
  “未署名（上游仓库）”。

### offensive-claude

- 仓库：<https://github.com/hypnguyen1209/offensive-claude>
- 路径：`skills/*/SKILL.md`
- 提交：`7baa2fdea777f638a63b8a7071ef973881bdbfcc`（2026-10-22）
- 许可证：MIT
- 作者：hypnguyen1209（Nguyen Van Hiep）
- 仅导入 38 个 `SKILL.md`；上游 `references/` 与 `scripts/` 未导入，
  每篇文末保留 source 链接。

完整声明见仓库根目录的 `THIRD_PARTY_NOTICES.md`。

## 修改说明

依据 Apache-2.0 第 4 条：

1. 正文与标题逐句翻译为简体中文；
2. 为适配加载器，重排/补充 front matter：
   `name/title/description/platforms/severity_hint/tags/source/license/author`；
3. 文末增加来源、作者、许可证与“中文逐句翻译”声明；
4. 代码块、命令、Payload、URL、CVE、工具名保持原文；
5. 未对技术内容做删减、改写或修复；上游截断/畸形内容按原样保留。

每个文件的 front matter 都能追溯到 `source` 与 `license`。

## 数量与分类

| 类别 | 数量 |
| --- | --- |
| bug-hunting | 89 |
| penetration-testing | 40 |
| ai-red-teaming | 25 |
| red-teaming | 21 |
| incident-response | 10 |
| _shared | 3 |
| bug-bounty-report-writer-extracted | 1 |
| exploit-development | 1 |
| forensics-ir | 1 |
| malware-analysis | 1 |
| osint | 1 |
| reconnaissance（Shodan） | 1 |
| offensive-claude | 38 |
| **合计** | **232** |

## 质量记录

- awesome 194/194、offensive-claude 38/38 文件存在；
- 标题数、代码围栏数、表格行、链接数与英文源一致；
- front matter 必填字段完整；
- 文末 footer 完整；
- 无新增占位/省略；
- 上游本身的 TODO/截断不视为翻译缺陷。

结构化 QA 脚本在导入时运行；结果：
`awesome checked=194/194 problems=0`、`offensive-claude checked=38/38 problems=0`。

## 安全边界

上游包含红队、恶意软件分析、无线、浏览器利用等双用途内容。仅可用于：

- 已获得明确书面授权的安全测试；
- 防御研究、检测工程、安全教学；
- 合法漏洞赏金/红队项目。

禁止：

- 未授权攻击；
- DDoS/拒绝服务/压力测试/流量攻击；
- 真实恶意软件投递、凭据窃取、数据外泄；
- 任何破坏性活动。

本项目的授权范围守卫与 BAN=DDoS 守卫继续适用，不因第三方内容而放宽。

## 更新上游

1. 记录新 commit；
2. 重新拉取变更的 `SKILL.md`；
3. 按同样规则逐句翻译；
4. 更新每个文件的 `source` 与文末来源；
5. 更新 `THIRD_PARTY_NOTICES.md` 的 commit 与修改说明；
6. 运行结构 QA 与 `bundle exec rake test`；
7. 在 CHANGELOG 记录。

## 许可文本

- Apache-2.0：<https://www.apache.org/licenses/LICENSE-2.0>
- MIT：<https://opensource.org/licenses/MIT>

如上游作者要求移除或调整署名，请通过仓库 issue 联系维护者。
