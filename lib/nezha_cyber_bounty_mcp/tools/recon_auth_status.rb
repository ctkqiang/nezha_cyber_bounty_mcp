# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class ReconAuthStatus < Base
      tool(
        name: "recon_auth_status",
        description: "查看 FOFA/Censys 凭据配置状态（来源、模式、掩码），不返回任何明文密钥。",
        input_schema: Schema.object({})
      )

      def perform(_args)
        {
          "ok" => true,
          "providers" => Recon::Credentials.new(vault: app.vault).status,
          "env_alternative" => {
            "fofa" => %w[FOFA_EMAIL FOFA_KEY],
            "censys_platform" => %w[CENSYS_API_TOKEN CENSYS_ORG_ID],
            "censys_legacy" => %w[CENSYS_API_ID CENSYS_API_SECRET]
          }
        }
      end
    end
  end
end
