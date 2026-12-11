# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class ScopeCheck < Base
      tool(
        name: "scope_check",
        description: "检查某个 URL、域名或 IP 是否在当前授权范围内（含通配符与排除项）。full-offensive 模式下假定全范围授权，私网/保留地址仍拦截。",
        input_schema: Schema.object(
          {
            "target" => Schema.string("待检查的目标，例如 https://api.example.com/path 或 example.com")
          },
          required: %w[target]
        )
      )

      def perform(args)
        target = require_arg!(args, "target")
        offensive = full_offensive?(args)
        assumed = offensive && !app.scope.configured?
        authorized = app.scope.authorized?(full_offensive: offensive)
        in_scope = authorized && app.scope.in_scope?(target, full_offensive: offensive)
        result = {
          "target" => target,
          "full_offensive" => offensive,
          "authorized" => authorized,
          "in_scope" => in_scope
        }
        result["note"] =
          if assumed
            if in_scope
              "full-offensive：假定全范围授权（私网/保留地址与登记排除项仍会拦截）。"
            else
              "full-offensive：目标命中私网/保留地址，假定范围拒绝执行；请用 scope_set 显式登记。"
            end
          elsif authorized
            in_scope ? "目标在授权范围内。" : "目标不在授权范围内，禁止测试或提交。"
          else
            "尚未登记授权，请先调用 scope_set。"
          end
        result
      end
    end
  end
end
