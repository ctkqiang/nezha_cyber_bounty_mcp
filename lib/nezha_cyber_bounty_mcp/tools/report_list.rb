# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class ReportList < Base
      tool(
        name: "report_list",
        description: "列出本地报告，可按平台或状态过滤。",
        input_schema: Schema.object(
          {
            "platform" => Schema.string("可选：平台标识"),
            "status" => Schema.string("可选：报告状态", enum: %w[drafted validated prepared awaiting_manual submitted archived])
          }
        )
      )

      def perform(args)
        filters = {}
        filters["platform"] = find_platform!(args).name unless args["platform"].to_s.empty?
        filters["status"] = args["status"] unless args["status"].to_s.empty?
        items = app.reports.list(filters)
        {
          "ok" => true,
          "count" => items.size,
          "reports" => items
        }
      end
    end
  end
end
