# Makefile 与开发

仓库自带彩色 Makefile，默认目标为 `help`。

```bash
make            # 等价 make help
make test
make check
make doctor
```

## 目标列表

| 目标 | 说明 |
| --- | --- |
| `help` | 彩色帮助（默认） |
| `install` | `bundle install` |
| `setup` | 一键安装：依赖 + 环境诊断 |
| `test` | `bundle exec rake test` |
| `syntax` | 编译所有 Ruby 文件，检查语法 |
| `check` | 语法 + 测试 + 扩展 JS 语法（有 node 时） |
| `ci` | 本地 CI：`check` + gem build |
| `build` | `gem build nezha_cyber_bounty_mcp.gemspec` |
| `run` / `mcp` | 启动 MCP stdio 服务端 |
| `cli` | 彩色 CLI 帮助 |
| `doctor` | 环境诊断 |
| `status` | 运行状态 |
| `platforms` | 平台矩阵 |
| `skills` | 技能库 |
| `goals` | 目标列表 |
| `docs-check` | 校验 `doc/SUMMARY.md` 内部链接 |
| `clean` | 删除 `pkg/`、`tmp/`、`coverage/`、`*.gem` |
| `release` | 构建并提示发布命令 |
| `all` | `check` + `build` |

## 颜色

```bash
make help                 # 终端彩色
NO_COLOR=1 make help      # 纯文本
```

Makefile 变量：

- `RUBY`：默认 `ruby`，可 `make test RUBY=/opt/ruby/bin/ruby`
- `BUNDLE`：默认 `bundle`
- 颜色变量在 `NO_COLOR` 非空时全部置空

## 典型开发循环

```bash
make install        # 首次
make test           # 改代码后
make check          # 提交前（语法 + 测试 + 扩展）
make doctor         # 环境异常时
make docs-check     # 改文档后
```

## CI

GitHub Actions 在 Ruby 3.2 / 3.3 / 3.4 上运行：

1. `bundle exec rake test`
2. 通过 stdio 发送 initialize/tools.list，校验 stdout 每行是 JSON
3. `doc/SUMMARY.md` 链接检查

本地等价：

```bash
make ci
```

## 构建与发布

```bash
make build
gem install ./nezha_cyber_bounty_mcp-1.7.0.gem
make release   # 构建后提示 gem push 与 tag 检查
```

发布前检查：

- `lib/nezha_cyber_bounty_mcp/version.rb` 已更新
- `CHANGELOG.md` 有对应条目
- `README.md` / `doc/` 数量与功能一致
- `THIRD_PARTY_NOTICES.md` 已包含新增上游内容
- `bundle exec rake test` 全绿
- `make check` 全绿

## 目录约定

| 目录 | 内容 |
| --- | --- |
| `lib/nezha_cyber_bounty_mcp/tools/` | 一个工具一个文件 |
| `lib/nezha_cyber_bounty_mcp/platforms/` | 一个平台一个文件 |
| `lib/nezha_cyber_bounty_mcp/skills/` | 内置技能与 `awesome/**` 翻译 |
| `lib/nezha_cyber_bounty_mcp/goals/` | 目标引擎 |
| `doc/` | GitBook 文档 |
| `extension/` | Chrome/Edge MV3 扩展 |
| `test/` | minitest 用例 |

更详细的架构与扩展示例见[架构与开发](development.md)。
