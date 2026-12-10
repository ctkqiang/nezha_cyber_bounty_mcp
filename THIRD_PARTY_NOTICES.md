# 第三方内容声明（Third-Party Notices）

## awesome-offensive-security-skills（中文翻译）

本项目在以下目录中收录了第三方安全技能文档的简体中文逐句翻译：

```
lib/nezha_cyber_bounty_mcp/skills/awesome/
```

- 上游仓库：https://github.com/akashrpatil/awesome-offensive-security-skills
- 上游路径：`skills/`
- 上游提交：`529e1f36ec42d2c5f5d81f1f499a640ddbfad92b`（2026-03-29）
- 上游许可证：Apache License 2.0（仓库 `LICENSE`）；个别文件在自身 front matter 中另行声明 MIT 或 Apache-2.0，译文保留该声明。
- 上游作者：以各文件 front matter 的 `author` 字段为准；未署名文件标注为“未署名（上游仓库）”。

### 修改说明

根据 Apache License 2.0 第 4 条，我们对上游内容作了以下修改：

1. 将正文与标题逐句翻译为简体中文；
2. 为适配本项目技能加载器，重排/补充了 front matter 字段
   （`name`、`title`、`description`、`platforms`、`severity_hint`、
   `tags`、`source`、`license`、`author`）；
3. 在每个文件末尾添加来源、作者、许可证与“中文逐句翻译”声明；
4. 代码块、命令、Payload、URL、CVE 编号、工具名保持原文；
5. 未对上游的技术内容进行删减、改写或修复。

每个翻译文件均在 front matter 中保留 `source` 与 `license`，并在文末附有来源声明。

### 使用限制

上游内容包含红队、渗透测试、恶意软件分析等攻防技术文档，仅可用于：

- 已获得明确书面授权的安全测试；
- 防御研究、检测工程与安全教学；
- 在合法漏洞赏金/红队项目范围内验证。

**禁止**将相关内容用于未授权攻击、DDoS/拒绝服务、压力测试、真实用户数据窃取或任何破坏性活动。本项目自身的 `BAN=DDoS` 守卫与授权范围守卫仍然适用。

Apache License 2.0 全文见：https://www.apache.org/licenses/LICENSE-2.0

## offensive-claude（中文翻译）

本项目在以下目录中收录了 `offensive-claude` 的 38 个 `SKILL.md` 简体中文逐句翻译：

```
lib/nezha_cyber_bounty_mcp/skills/awesome/offensive-claude/
```

- 上游仓库：https://github.com/hypnguyen1209/offensive-claude
- 上游路径：`skills/*/SKILL.md`
- 上游提交：`7baa2fdea777f638a63b8a7071ef973881bdbfcc`（2026-10-22）
- 上游许可证：MIT License
- 上游作者：hypnguyen1209（Nguyen Van Hiep）

### 修改说明

1. 将 `SKILL.md` 正文与标题逐句翻译为简体中文；
2. 为适配本项目加载器，补充 front matter 字段
   （`name`、`title`、`description`、`platforms`、`severity_hint`、
   `tags`、`source`、`license`、`author`）；
3. 每个文件末尾添加来源、作者、许可证与“中文逐句翻译”声明；
4. 代码块、命令、Payload、URL、CVE、工具名保持原文；
5. 未导入上游 `references/` 与 `scripts/`，每篇文末注明需要时查看 source 同目录；
6. 未对上游技术内容进行删减、改写或修复。

### 使用限制

上游内容包含红队、EDR 规避、浏览器利用、Shellcode 等双用途技术文档，
仅可用于已获得明确书面授权的安全测试、防御研究与安全教学。
**禁止**未授权攻击、DDoS/压力测试、真实恶意软件投递或数据窃取。

MIT License 全文见：https://opensource.org/licenses/MIT

