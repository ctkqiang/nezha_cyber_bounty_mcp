# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class CensysSearch < Base
      tool(
        name: "censys_search",
        description: "Censys 被动资产搜索（只读）。支持 Platform API（PAT + org）与 Legacy API（ID/secret）。不会向目标发送流量；需要已登记授权。",
        input_schema: Schema.object(
          {
            "query" => Schema.string("Censys 查询语法，例如 host.services.port: 443"),
            "size" => Schema.integer("返回条数", minimum: 1, maximum: 100, default: 50),
            "kind" => Schema.string("检索类型（legacy 模式有效）", enum: %w[hosts certificates], default: "hosts")
          },
          required: %w[query]
        )
      )

      def perform(args)
        query = require_arg!(args, "query")
        assert_scope!
        result = Recon::Censys.new(vault: app.vault).search(
          query: query,
          size: args.fetch("size", 50),
          kind: args.fetch("kind", "hosts")
        )
        result.merge("ok" => true, "note" => "Censys 结果为被动数据，需人工核实资产归属与授权范围。")
      end
    end
  end
end
