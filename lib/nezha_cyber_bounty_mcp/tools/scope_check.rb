# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class ScopeCheck < Base
      tool(
        name: "scope_check",
        description: "检查某个 URL、域名或 IP 是否在当前授权范围内（含通配符与排除项）。",
        input_schema: Schema.object(
          {
            "target" => Schema.string("待检查的目标，例如 https://api.example.com/path 或 example.com")
          },
          required: %w[target]
        )
      )

      def perform(args)
        target = require_arg!(args, "target")
        authorized = app.scope.authorized?
        in_scope = authorized && app.scope.in_scope?(target)
        {
          "target" => target,
          "authorized" => authorized,
          "in_scope" => in_scope,
          "note" => if authorized
                      in_scope ? "目标在授权范围内。" : "目标不在授权范围内，禁止测试或提交。"
                    else
                      "尚未登记授权，请先调用 scope_set。"
                    end
        }
      end
    end
  end
end
