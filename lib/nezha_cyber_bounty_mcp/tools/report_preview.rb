# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class ReportPreview < Base
      tool(
        name: "report_preview",
        description: "以中文 Markdown 预览报告全文。",
        input_schema: Schema.object(
          { "report_id" => Schema.string("报告编号") },
          required: %w[report_id]
        )
      )

      def perform(args)
        report_id = require_arg!(args, "report_id")
        report = app.reports.load(report_id)
        Report::Rendering.render(report)
      end
    end
  end
end
