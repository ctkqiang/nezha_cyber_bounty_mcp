# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class SubmitStatus < Base
      tool(
        name: "submit_status",
        description: "查看报告提交状态、提交回执与浏览器扩展命令执行结果。",
        input_schema: Schema.object(
          { "report_id" => Schema.string("报告编号") },
          required: %w[report_id]
        )
      )

      def perform(args)
        report_id = require_arg!(args, "report_id")
        report = app.reports.load(report_id)
        snapshot = app.bridge.snapshot
        command_id = report.dig("submission", "command_id")
        command = command_id && app.bridge.queue.find(command_id)

        {
          "ok" => true,
          "report_id" => report_id,
          "status" => report["status"],
          "status_label" => Report::Rendering.status_label(report["status"]),
          "submission" => report["submission"],
          "bridge_running" => snapshot["running"],
          "command" => command ? app.bridge.queue.serialize(command) : nil,
          "receipt" => report.dig("submission", "receipt"),
          "note" => case report["status"]
                    when "submitted" then "已收到平台提交回执。"
                    when "awaiting_manual" then "等待扩展完成提交并回传回执；若已手动提交，请通过扩展回传或保留页面截图归档。"
                    when "prepared" then "提交包已生成，尚未确认提交。"
                    else "报告尚未进入提交流程。"
                    end
        }
      end
    end
  end
end
