# 架构与开发

## 目录

```text
lib/nezha_cyber_bounty_mcp/
├── mcp/                  # JSON-RPC 服务端、Logger、Prompts
├── cli/                  # 彩色 CLI 与 UI
├── tools/                # 41 个工具，一文件一工具
├── platforms/            # 33 家平台适配器
│   └── src/              # 企业 SRC
├── goals/                # 目标引擎
├── report/               # 报告构建/校验/存储/去重/CVSS/提交包
├── skills/               # 13 内置 + awesome/** 194 翻译
├── browser_bridge/       # 本地 HTTP 桥接 + 命令队列
├── guards/               # BAN=DDoS
├── scope/                # 授权范围
├── crypto/ + vault.rb    # AES-256-GCM 保险库
└── registry/             # 工具注册表
exe/                      # 可执行入口
extension/                # Chrome/Edge MV3
doc/                      # GitBook 文档
test/                     # minitest
```

## 依赖方向

```mermaid
flowchart TD
    CLI[CLI] --> App[App 组合根]
    MCP[MCP Server] --> App
    App --> Config
    App --> Vault
    App --> Scope
    App --> Skills
    App --> Reports
    App --> Goals
    App --> Bridge
    App --> Tools[ToolRegistry]
    Tools --> Guard[BanList]
    Tools --> Vault
    Tools --> Scope
    Tools --> Skills
    Tools --> Reports
    Tools --> Goals
    Tools --> Bridge
```

规则：

- 工具之间不互相引用，统一通过 `app` 依赖注入；
- 平台适配器只描述元数据，不含攻击逻辑；
- 报告/目标/桥接/保险库互相解耦；
- 新增模块通过 `App` 装配，不在工具里直接 new。

## 一次工具调用的生命周期

```mermaid
sequenceDiagram
    participant C as Client
    participant S as MCP Server
    participant R as ToolRegistry
    participant T as Tool
    participant G as BanList

    C->>S: tools/call
    S->>R: call(name, args)
    R->>T: call(args)
    T->>G: check_arguments!
    G-->>T: ok / BannedActionError
    T->>T: perform(args)
    T-->>S: content + isError
    S-->>C: JSON-RPC result
```

## 新增工具

1. 在 `lib/nezha_cyber_bounty_mcp/tools/` 新建文件；
2. 继承 `Tools::Base`；
3. 用 `tool(...)` 声明名称、中文描述、Schema；
4. 实现 `perform(args)`，返回 Hash 或 String；
5. 自动注册，无需改入口。

模板：

```ruby
# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class Hello < Base
      tool(
        name: "hello",
        description: "示例工具：返回中文问候。",
        input_schema: Schema.object(
          { "name" => Schema.string("名字") },
          required: %w[name]
        )
      )

      def perform(args)
        name = require_arg!(args, "name")
        { "ok" => true, "message" => "你好，#{name}" }
      end
    end
  end
end
```

注意事项：

- 需要授权/提交的工具调用 `assert_scope!`；
- 需要平台时用 `find_platform!(args)`；
- 不要自行输出明文凭证；
- 业务错误抛中文 `ToolError`/`ScopeError` 等；
- 入口守卫会检查动作型参数。

## 新增平台

见[平台矩阵](platforms.md#新增平台)。

## 新增技能

见[技能库](skills.md#新增内置技能)。

## 目标模板

`Goals::Engine::STEP_TEMPLATES` 是纯数据：

```ruby
"bounty" => [
  { "key" => "scope", "title" => "登记书面授权范围",
    "tool" => "scope_set", "auto" => "scope" },
  ...
]
```

新增模式：添加 key + 步骤数组，并在 `try_auto_complete` 中为新的
`auto` 类型添加判定。默认未知类型会返回人工步骤。

## 测试

```bash
bundle exec rake test
make check
```

覆盖：

- 保险库加解密/篡改/口令；
- BAN=DDoS；
- 授权范围/通配/排除/过期；
- 技能加载/嵌套/来源元数据/限流；
- CVSS 官方向量；
- 报告构建/七道门/去重/导出；
- 41 个工具注册与关键流程；
- 桥接 HTTP/Bearer/Cookie/命令/回执；
- MCP initialize/tools/resources/prompts/templates/logging；
- Logger 颜色/级别/参数键/明文文件；
- 目标引擎/循环/阻塞；
- CLI 帮助/doctor/version/目标命令。

新增测试放在 `test/test_*.rb`，用 `with_app` 隔离临时目录。

## 代码风格

- frozen_string_literal；
- 两空格缩进；
- 模块/类职责单一；
- 中文注释与错误消息；
- 不引入运行时 gem；
- 不记录敏感值；
- 工具/平台一文件一职责。

## 发布

1. 更新 `version.rb`；
2. 更新 `CHANGELOG.md`；
3. 更新 README/doc 数量；
4. `make ci`；
5. `gem build`；
6. 打 tag 并 push；
7. `gem push`。

## 文档

- `doc/SUMMARY.md` 是 GitBook 目录；
- `.gitbook.yaml` 指向 `doc/`；
- `make docs-check` 校验内部链接；
- 文档数量（工具/平台/技能）必须与代码一致。
