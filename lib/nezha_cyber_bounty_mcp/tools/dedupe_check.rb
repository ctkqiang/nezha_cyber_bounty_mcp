# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class DedupeCheck < Base
      tool(
        name: "dedupe_check",
        description: "按（平台 + 资产 + 漏洞类型 + 路径 + 参数）计算本地去重指纹，检查是否与历史报告重复。平台侧仍需自行搜索。",
        input_schema: Schema.object(
          {
            "report_id" => Schema.string("可选：直接检查已有报告"),
            "platform" => Schema.string("平台标识（未提供 report_id 时必填）"),
            "asset" => Schema.string("资产（未提供 report_id 时必填）"),
            "vuln_class" => Schema.string("漏洞类型（未提供 report_id 时必填）"),
            "target_url" => Schema.string("目标 URL/路径"),
            "parameter" => Schema.string("参数名")
          }
        )
      )

      def perform(args)
        if !args["report_id"].to_s.empty?
          report = app.reports.load(args["report_id"])
          fingerprint = report["fingerprint"]
          raise ToolError, "报告缺少指纹，无法检查" if fingerprint.to_s.empty?

          return app.dedupe.check(fingerprint, exclude_id: report["id"]).merge("ok" => true)
        end

        platform = find_platform!(args)
        result = app.dedupe.check(
          app.dedupe.fingerprint(
            platform: platform.name,
            asset: require_arg!(args, "asset"),
            vuln_class: require_arg!(args, "vuln_class"),
            target_url: args["target_url"],
            parameter: args["parameter"]
          )
        )
        result.merge("ok" => true)
      end
    end
  end
end
