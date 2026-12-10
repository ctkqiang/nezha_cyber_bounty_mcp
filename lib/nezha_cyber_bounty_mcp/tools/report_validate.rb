# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class ReportValidate < Base
      tool(
        name: "report_validate",
        description: "对报告执行提交前七道门校验：授权范围、标题、复现步骤、影响、证据、评分、合规（BAN=DDoS）与本地去重。任一门失败则禁止提交。",
        input_schema: Schema.object(
          { "report_id" => Schema.string("报告编号，例如 RPT-20261210-AB12CD") },
          required: %w[report_id]
        )
      )

      def perform(args)
        report_id = require_arg!(args, "report_id")
        report = app.reports.load(report_id)
        result = app.validator.validate(report)

        new_status = report["status"]
        if result["passed"] && report["status"] == "drafted"
          app.reports.update(report_id, { "status" => "validated" })
          new_status = "validated"
        end

        {
          "ok" => true,
          "validation" => result,
          "report_status" => new_status,
          "next_step" => if result["passed"]
                           "校验通过。可调用 submit_prepare 生成填写包并推送到浏览器扩展。"
                         else
                           "存在未通过的门禁，请修正报告后重新校验；禁止提交未通过的报告。"
                         end
        }
      end
    end
  end
end
