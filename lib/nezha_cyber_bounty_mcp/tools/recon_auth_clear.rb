# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class ReconAuthClear < Base
      tool(
        name: "recon_auth_clear",
        description: "清除保险库中保存的 FOFA/Censys API 凭据。",
        input_schema: Schema.object(
          { "provider" => Schema.string("服务商", enum: %w[fofa censys]) },
          required: %w[provider]
        )
      )

      def perform(args)
        provider = require_arg!(args, "provider")
        result = Recon::Credentials.new(vault: app.vault).clear(provider)
        result.merge("ok" => true)
      end
    end
  end
end
