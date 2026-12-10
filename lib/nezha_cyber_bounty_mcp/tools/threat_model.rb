# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class ThreatModelTool < Base
      tool(
        name: "threat_model",
        description: "生成中文威胁建模：STRIDE、PASTA 七阶段、OWASP Top 10 2021、MITRE ATT&CK、NIST CSF 2.0 与 SP 800-115。需要已登记授权。",
        input_schema: Schema.object(
          {
            "asset" => Schema.string("资产或业务名称"),
            "platform" => Schema.string("可选：平台标识"),
            "frameworks" => Schema.array("要包含的框架", items: { "type" => "string" }, default: %w[stride pasta owasp mitre nist]),
            "notes" => Schema.string("可选：补充说明/已知架构")
          },
          required: %w[asset]
        )
      )

      def perform(args)
        asset = require_arg!(args, "asset")
        assert_scope!
        frameworks = args["frameworks"].is_a?(Array) ? args["frameworks"] : %w[stride pasta owasp mitre nist]
        result = Frameworks::ThreatModel.new.generate(
          asset: asset,
          platform: args["platform"],
          frameworks: frameworks,
          notes: args["notes"]
        )
        result.merge("ok" => true, "chinese" => true, "note" => "威胁建模为分析产物；实际验证仍需授权与最小化证明。")
      end
    end
  end
end
