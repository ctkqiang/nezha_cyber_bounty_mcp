# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class SubmitConfirm < Base
      tool(
        name: "submit_confirm",
        description: "用户明确确认后，向浏览器扩展推送「自动提交」命令。需要桥接运行、报告校验通过、授权有效，且扩展设置中开启 allowAutoSubmit 才会真正点击提交。",
        input_schema: Schema.object(
          {
            "report_id" => Schema.string("报告编号"),
            "confirm" => Schema.string("必须原样填写「确认提交」，表示用户已授权本次提交")
          },
          required: %w[report_id confirm]
        )
      )

      CONFIRM_PHRASE = "确认提交"

      def perform(args)
        report_id = require_arg!(args, "report_id")
        confirm = require_arg!(args, "confirm")
        unless confirm == CONFIRM_PHRASE
          raise ToolError, "确认短语不正确。必须原样传入「#{CONFIRM_PHRASE}」。"
        end

        report = app.reports.load(report_id)
        result = app.validator.validate(report)
        unless result["passed"]
          failures = result["gates"].select { |gate| gate["level"] == "fail" }
                           .map { |gate| "#{gate['name']}：#{gate['detail']}" }
          raise ValidationError, "报告未通过校验，禁止提交：#{failures.join('；')}"
        end
        platform = find_platform!({ "platform" => report["platform"] })
        assert_scope!(report["target_url"])
        raise BridgeError, "浏览器桥接未运行，无法自动提交。请先调用 bridge_start。" unless app.bridge.running?

        payload = Report::SubmissionPayload.new(platform: platform, report: report).build(auto_submit: true)
        payload["open_tab"] = true
        command = app.bridge.push_command(type: "fill_form", payload: payload)
        app.reports.update(report_id, {
                             "status" => "awaiting_manual",
                             "submission" => {
                               "mode" => "browser_bridge",
                               "command_id" => command.id,
                               "auto_submit_requested" => true,
                               "requested_at" => clock
                             }
                           })

        {
          "ok" => true,
          "report_id" => report_id,
          "command_id" => command.id,
          "platform" => platform.display_name,
          "note" => "已推送提交命令。仅当扩展设置开启 allowAutoSubmit 时会自动点击提交；否则扩展只填充并高亮提交按钮，由你人工确认。",
          "receipt_note" => "提交成功后扩展会回传回执，报告状态自动变为 submitted；也可调用 submit_status 查看命令执行结果。",
          "guardrail" => GUARDRAIL
        }
      end
    end
  end
end
