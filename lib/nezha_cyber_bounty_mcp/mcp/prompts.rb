# frozen_string_literal: true

module NezhaCyberBountyMcp
  module MCP
    # MCP Prompts：预置中文工作流提示词。
    class Prompts
      def initialize(app)
        @app = app
      end

      def list
        [
          {
            "name" => "pre_submit_check",
            "title" => "提交前检查",
            "description" => "按七道门检查报告，列出未通过项并给出修复建议，禁止带病提交。",
            "arguments" => [
              { "name" => "report_id", "description" => "报告编号", "required" => true }
            ]
          },
          {
            "name" => "plan_pentest",
            "title" => "生成授权测试计划",
            "description" => "读取 skills 目录，按资产与漏洞类别生成测试计划，强调 BAN=DDoS 与授权边界。",
            "arguments" => [
              { "name" => "asset", "description" => "资产或业务名称", "required" => true },
              { "name" => "platform", "description" => "计划提交的平台", "required" => false },
              { "name" => "bug_classes", "description" => "关注漏洞类别，逗号分隔", "required" => false }
            ]
          },
          {
            "name" => "draft_report",
            "title" => "起草中文漏洞报告",
            "description" => "按平台规范起草报告，结合技能库与 CVSS 评分，禁止模糊表述。",
            "arguments" => [
              { "name" => "platform", "description" => "提交平台", "required" => true },
              { "name" => "notes", "description" => "测试笔记/请求响应摘要", "required" => true }
            ]
          },
          {
            "name" => "engineering_loop",
            "title" => "循环工程直到目标完成",
            "description" => "自动设定目标并循环推进：goal_advance → 执行 action → goal_complete，直到 status=done；遇到人工步骤才暂停。",
            "arguments" => [
              { "name" => "goal_id", "description" => "目标编号（可留空先创建目标）", "required" => false }
            ]
          }
        ]
      end

      def get(name, arguments)
        args = arguments.is_a?(Hash) ? arguments : {}
        case name
        when "pre_submit_check" then pre_submit_check(args)
        when "plan_pentest" then plan_pentest(args)
        when "draft_report" then draft_report(args)
        when "engineering_loop" then engineering_loop(args)
        else
          raise ToolError, "未知提示词：#{name}。可用：#{list.map { |item| item['name'] }.join('、')}"
        end
      end

      private

      def message(text, description)
        {
          "description" => description,
          "messages" => [
            { "role" => "user", "content" => { "type" => "text", "text" => text } }
          ]
        }
      end

      def pre_submit_check(args)
        report_id = args["report_id"].to_s.strip
        report = begin
          @app.reports.load(report_id)
        rescue StandardError
          nil
        end

        if report.nil?
          return message(
            "请先调用 report_list 找到报告编号，再调用 report_validate 执行七道门校验。" \
            "报告不存在或编号为空：#{report_id.inspect}。",
            "提交前检查（未找到报告）"
          )
        end

        validation = @app.validator.validate(report)
        gates = validation["gates"].map do |gate|
          "- [#{gate['level']}] #{gate['name']}：#{gate['detail']}"
        end.join("\n")

        message(
          <<~TEXT,
            请检查报告 #{report['id']}（#{report['platform_display']}）是否可以提交。

            七道门结果：
            #{gates}

            总体：#{validation['passed'] ? '通过' : '未通过'}（失败 #{validation['failed_count']} 项，警告 #{validation['warning_count']} 项）。

            要求：
            1. 任何 fail 必须先修复，再重新调用 report_validate；
            2. 警告项逐条判断是否需要补充；
            3. 严禁使用 DDoS、压力测试或流量攻击作为复现手段；
            4. 通过后调用 submit_prepare，由浏览器扩展在已登录页面填表。
          TEXT
          "提交前检查：#{report['id']}"
        )
      end

      def plan_pentest(args)
        asset = args["asset"].to_s
        platform = args["platform"].to_s
        classes = args["bug_classes"].to_s
        message(
          <<~TEXT,
            请为资产「#{asset}」生成授权测试计划#{platform.empty? ? '' : "（计划提交平台：#{platform}）"}。

            步骤：
            1. 调用 scope_status 确认授权范围；未登记则先 scope_set（必须包含书面授权确认语句）。
            2. 调用 pentest_plan，参数 asset=#{asset.inspect}#{classes.empty? ? '' : "，bug_classes=#{classes.split(',').map(&:strip).inspect}"}。
            3. pentest_plan 会强制读取 #{@app.skills.dir} 下的技能文件，并按类别给出测试清单。
            4. 严格只做非破坏性验证；BAN=DDoS，禁止任何压力测试/泛洪/流量攻击。
            5. 发现有效漏洞后按技能规范收集最小证据，再调用 report_draft。
          TEXT
          "授权测试计划：#{asset}"
        )
      end

      def draft_report(args)
        platform_name = args["platform"].to_s
        notes = args["notes"].to_s
        platform = Platforms::Registry.find(platform_name)
        platform_line = platform ? "#{platform.display_name}（表单字段：#{platform.form_fields.values.join('、')}）" : "平台 #{platform_name.inspect} 未内置"

        message(
          <<~TEXT,
            请根据以下测试笔记，为 #{platform_line} 起草中文漏洞报告。

            测试笔记：
            #{notes}

            要求：
            1. 先调用 skill_read 读取 report-writing 技能；
            2. 标题必须明确资产 + 漏洞类型 + 影响，禁止“疑似/可能存在”；
            3. 复现步骤分编号，包含请求/响应或可核验证据；
            4. 影响必须写具体后果，不写空话；
            5. 用 cvss_calc 给出 CVSS 3.1 评分；
            6. 调用 report_draft 落库，再调用 report_validate 校验；
            7. 禁止写入 DDoS 或压测工具命令。
          TEXT
          "起草报告：#{platform_name}"
        )
      end

      def engineering_loop(args)
        goal_id = args["goal_id"].to_s.strip
        if goal_id.empty?
          return message(
            <<~TEXT,
              当前没有指定目标。请先调用 goal_list 查看活跃目标；若为空，调用 goal_create 自动拆解目标，
              例如 goal_create(objective="对 example.com 完成授权测试并提交补天", platform="butian",
              asset="example.com", target_url="https://example.com", mode="bounty")。
              创建后再次调用本提示词，并把 goal_id 传入。
            TEXT
            "循环工程：尚未指定目标"
          )
        end

        message(
          <<~TEXT,
            目标编号：#{goal_id}。请执行循环工程，直到目标状态为 done 或遇到必须人工处理的步骤。

            循环协议：
            1. 调用 goal_status(goal_id="#{goal_id}") 查看进度与下一步；
            2. 调用 goal_loop(goal_id="#{goal_id}") 自动推进可判定步骤；
            3. 若返回 status=waiting，执行 action.tool，并把返回结果作为证据；
            4. 调用 goal_complete(goal_id="#{goal_id}", step_id="...", evidence="...") 标记完成；
            5. 重复 2-4，直到 goal_status.done=true；
            6. 任何一步都不得跳过授权检查、七道门校验或用户提交确认。

            红线：
            - BAN=DDoS：禁止任何压力测试、泛洪、流量攻击；
            - 只测试书面授权范围内的资产；
            - submit_confirm 必须由用户原样传入「确认提交」；
            - 不得在报告中写入 DDoS/压测工具命令。

            现在开始第 1 步。
          TEXT
          "循环工程：#{goal_id}"
        )
      end
    end
  end
end
