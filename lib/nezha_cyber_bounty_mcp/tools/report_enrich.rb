# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class ReportEnrich < Base
      tool(
        name: "report_enrich",
        description: "给已有报告补充/刷新安全框架映射（MITRE/STRIDE/PASTA/OWASP/NIST），并写入报告 JSON。报告预览会自动展示。",
        input_schema: Schema.object(
          {
            "report_id" => Schema.string("报告编号"),
            "frameworks" => Schema.array("要包含的框架", items: { "type" => "string" }, default: %w[mitre stride pasta owasp nist])
          },
          required: %w[report_id]
        )
      )

      def perform(args)
        report_id = require_arg!(args, "report_id")
        report = app.reports.load(report_id)
        frameworks = args["frameworks"].is_a?(Array) && !args["frameworks"].empty? ? args["frameworks"] : %w[mitre stride pasta owasp nist]
        mapped = Frameworks::Mapper.new.map(report["vuln_class"], frameworks: frameworks)
        raise ToolError, "无法映射漏洞类型：#{report['vuln_class']}" unless mapped

        updated = app.reports.update(report_id, { "frameworks" => mapped["frameworks"] })
        {
          "ok" => true,
          "report_id" => updated["id"],
          "vuln_class" => updated["vuln_class"],
          "frameworks" => mapped["frameworks"].keys,
          "note" => "报告已更新，report_preview 将显示框架映射。"
        }
      end
    end
  end
end
