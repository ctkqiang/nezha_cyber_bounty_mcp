# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class ReconAuthSet < Base
      tool(
        name: "recon_auth_set",
        description: "加密保存 FOFA/Censys API 凭据到本地保险库（AES-256-GCM）。支持环境变量作为替代；工具不会返回明文。",
        input_schema: Schema.object(
          {
            "provider" => Schema.string("服务商", enum: %w[fofa censys]),
            "email" => Schema.string("FOFA 账号邮箱（仅 fofa）"),
            "key" => Schema.string("FOFA API Key（仅 fofa）"),
            "token" => Schema.string("Censys Personal Access Token（仅 censys platform）"),
            "id" => Schema.string("Censys API ID（仅 censys legacy）"),
            "secret" => Schema.string("Censys API Secret（仅 censys legacy）"),
            "org_id" => Schema.string("Censys Organization ID（可选）"),
            "mode" => Schema.string("Censys 模式", enum: %w[platform legacy])
          },
          required: %w[provider]
        )
      )

      def perform(args)
        provider = require_arg!(args, "provider")
        data = args.slice("email", "key", "token", "id", "secret", "org_id", "mode")
        status = Recon::Credentials.new(vault: app.vault).set(provider, data)
        { "ok" => true, "provider" => provider, "status" => status, "note" => "凭据已加密保存；不会返回明文。" }
      end
    end
  end
end
