# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class SubmitPrepare < Base
      tool(
        name: "submit_prepare",
        description: "校验通过后生成平台提交包：中文表单标签、字段值、提交入口与操作说明，并推送到浏览器扩展（若桥接运行）。只填表，不自动提交。",
        input_schema: Schema.object(
          {
            "report_id" => Schema.string("报告编号"),
            "open_tab" => Schema.boolean("是否让扩展自动打开提交页", default: true)
          },
          required: %w[report_id]
        )
      )

      def perform(args)
        report_id = require_arg!(args, "report_id")
        report = app.reports.load(report_id)
        ensure_valid!(report)
        platform = find_platform!({ "platform" => report["platform"] })
        assert_scope!(report["target_url"])

        payload = Report::SubmissionPayload.new(platform: platform, report: report).build(auto_submit: false)
        payload["open_tab"] = args.fetch("open_tab", true)
        command = nil

        if app.bridge.running?
          command = app.bridge.push_command(type: "fill_form", payload: payload)
          app.reports.update(report_id, {
                               "status" => "prepared",
                               "submission" => {
                                 "mode" => "browser_bridge",
                                 "command_id" => command.id,
                                 "prepared_at" => clock
                               }
                             })
        else
          app.reports.update(report_id, {
                               "status" => "prepared",
                               "submission" => {
                                 "mode" => "external_browser",
                                 "prepared_at" => clock
                               }
                             })
        end

        {
          "ok" => true,
          "report_id" => report_id,
          "platform" => platform.display_name,
          "submit_url" => platform.submit_url,
          "bridge_running" => app.bridge.running?,
          "command_id" => command&.id,
          "browser_payload" => payload,
          "email_supported" => platform.supports_email,
          "next_step" => if command
                           "扩展领取命令后会打开/填充表单；人工复核内容后调用 submit_confirm（确认提交）或直接在浏览器点击提交。"
                         else
                           "桥接未启动。可以：1) 调用 bridge_start 后重试；2) 把 browser_payload 交给任意浏览器 MCP（如 Chrome DevTools MCP）执行填表。"
                         end
        }
      end

      private

      def ensure_valid!(report)
        result = app.validator.validate(report)
        return if result["passed"]

        failures = result["gates"].select { |gate| gate["level"] == "fail" }
                         .map { |gate| "#{gate['name']}：#{gate['detail']}" }
        raise ValidationError, "报告未通过校验，禁止提交。未通过项：#{failures.join('；')}"
      end
    end
  end
end
