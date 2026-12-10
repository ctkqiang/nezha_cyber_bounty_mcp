# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class FofaSearch < Base
      tool(
        name: "fofa_search",
        description: "FOFA 被动资产搜索（只读）。使用 FOFA API 查询互联网资产，不会向目标发送流量。需要已登记授权，并配置 FOFA_EMAIL/FOFA_KEY 或 recon_auth_set。",
        input_schema: Schema.object(
          {
            "query" => Schema.string("FOFA 查询语法，例如 domain=\"example.com\" && port=\"443\""),
            "size" => Schema.integer("返回条数", minimum: 1, maximum: 500, default: 50),
            "fields" => Schema.string("逗号分隔字段，默认 host,ip,port,title,domain", default: "host,ip,port,title,domain")
          },
          required: %w[query]
        )
      )

      def perform(args)
        query = require_arg!(args, "query")
        assert_scope!
        result = Recon::Fofa.new(vault: app.vault).search(
          query: query,
          size: args.fetch("size", 50),
          fields: args.fetch("fields", Recon::Fofa::DEFAULT_FIELDS)
        )
        result.merge("ok" => true, "note" => "FOFA 结果为被动数据，需人工核实资产归属与授权范围。")
      end
    end
  end
end
