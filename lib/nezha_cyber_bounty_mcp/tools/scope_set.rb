# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class ScopeSet < Base
      tool(
        name: "scope_set",
        description: "登记授权测试范围。必须原样包含授权确认语句「#{Scope::Guard::AUTHORIZATION_PHRASE}」。仅登记你真实获得书面授权的域名或 IP。",
        input_schema: Schema.object(
          {
            "statement" => Schema.string("授权确认语句，必须包含「#{Scope::Guard::AUTHORIZATION_PHRASE}」"),
            "domains" => Schema.array("授权域名或 IP 列表，支持 *.example.com 通配", items: { "type" => "string" }),
            "exclusions" => Schema.array("排除项（不测试的子域或资产）", items: { "type" => "string" }),
            "expires_at" => Schema.string("授权到期时间（ISO8601，例如 2026-12-31T23:59:59Z），可留空表示长期")
          },
          required: %w[statement domains]
        )
      )

      def perform(args)
        statement = require_arg!(args, "statement")
        domains = args["domains"]
        raise ToolError, "domains 必须是数组" unless domains.is_a?(Array)

        record = app.scope.authorize!(
          statement: statement,
          domains: domains,
          exclusions: args["exclusions"].is_a?(Array) ? args["exclusions"] : [],
          expires_at: args["expires_at"]
        )
        {
          "ok" => true,
          "scope" => {
            "domains" => record["domains"],
            "exclusions" => record["exclusions"],
            "expires_at" => record["expires_at"],
            "updated_at" => record["updated_at"]
          },
          "guardrail" => GUARDRAIL
        }
      end
    end
  end
end
