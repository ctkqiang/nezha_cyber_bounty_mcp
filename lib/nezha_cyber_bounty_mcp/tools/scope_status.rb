# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class ScopeStatus < Base
      tool(
        name: "scope_status",
        description: "查看当前本地登记的授权范围、排除项、有效期与授权状态。测试与提交前应先确认此状态。",
        input_schema: Schema.object({})
      )

      def perform(_args)
        summary = app.scope.summary
        {
          "ok" => true,
          "scope" => summary,
          "authorized" => summary["authorized"],
          "instructions" => summary["authorized"] ? "授权有效，可以继续。" : "尚未登记有效授权，请先调用 scope_set。",
          "guardrail" => GUARDRAIL
        }
      end
    end
  end
end
