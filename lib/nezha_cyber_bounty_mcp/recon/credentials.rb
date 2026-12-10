# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Recon
    # FOFA / Censys 的 API 凭据管理：优先读加密保险库，其次读环境变量。
    # 所有输出只返回掩码，绝不返回明文。
    class Credentials
      PROVIDERS = %w[fofa censys].freeze

      def initialize(vault:)
        @vault = vault
      end

      def status
        {
          "fofa" => fofa_status,
          "censys" => censys_status
        }
      end

      def fofa_status
        data = fofa_data
        return { "configured" => false, "source" => nil, "instruction" => "设置 FOFA_EMAIL/FOFA_KEY，或调用 recon_auth_set(provider=\"fofa\")" } unless data

        {
          "configured" => true,
          "source" => data["source"],
          "email" => Support::Redactor.mask(data["email"]),
          "key" => Support::Redactor.mask(data["key"])
        }
      end

      def censys_status
        data = censys_data
        return { "configured" => false, "source" => nil, "instruction" => "设置 CENSYS_API_TOKEN + CENSYS_ORG_ID（或 CENSYS_API_ID/SECRET），或调用 recon_auth_set(provider=\"censys\")" } unless data

        {
          "configured" => true,
          "source" => data["source"],
          "mode" => data["mode"],
          "token" => data["token"].to_s.empty? ? nil : Support::Redactor.mask(data["token"]),
          "id" => data["id"].to_s.empty? ? nil : Support::Redactor.mask(data["id"]),
          "org_id" => data["org_id"].to_s.empty? ? nil : Support::Redactor.mask(data["org_id"])
        }
      end

      def set(provider, data)
        provider = provider.to_s.downcase
        raise ToolError, "未知 recon provider：#{provider}，可选：#{PROVIDERS.join('/')}" unless PROVIDERS.include?(provider)

        record = case provider
                 when "fofa" then validate_fofa(data)
                 when "censys" then validate_censys(data)
                 end
        record["type"] = "api_key"
        record["provider"] = provider
        record["stored_at"] = Time.now.utc.iso8601
        @vault.store("api:#{provider}", record)
        status.fetch(provider)
      end

      def clear(provider)
        provider = provider.to_s.downcase
        raise ToolError, "未知 recon provider：#{provider}" unless PROVIDERS.include?(provider)

        existed = @vault.exist?("api:#{provider}")
        @vault.delete("api:#{provider}")
        { "provider" => provider, "deleted" => existed }
      end

      # 供 Fofa/Censys 服务使用；缺失时给出可执行的中文提示。
      def fofa!
        data = fofa_data
        raise ToolError, "未配置 FOFA API：请设置 FOFA_EMAIL/FOFA_KEY，或调用 recon_auth_set(provider=\"fofa\", email=\"...\", key=\"...\")。" unless data

        data
      end

      def censys!
        data = censys_data
        raise ToolError, "未配置 Censys API：请设置 CENSYS_API_TOKEN + CENSYS_ORG_ID（Platform API）或 CENSYS_API_ID/CENSYS_API_SECRET（Legacy），或调用 recon_auth_set(provider=\"censys\")。" unless data

        data
      end

      private

      def fofa_data
        record = safe_fetch("api:fofa")
        return record.merge("source" => "vault", "mode" => "api") if record

        email = ENV["FOFA_EMAIL"].to_s.strip
        key = ENV["FOFA_KEY"].to_s.strip
        return nil if email.empty? || key.empty?

        { "email" => email, "key" => key, "source" => "env", "mode" => "api" }
      end

      def censys_data
        record = safe_fetch("api:censys")
        return normalize_censys(record.merge("source" => "vault")) if record

        token = ENV["CENSYS_API_TOKEN"].to_s.strip
        org_id = ENV["CENSYS_ORG_ID"].to_s.strip
        id = ENV["CENSYS_API_ID"].to_s.strip
        secret = ENV["CENSYS_API_SECRET"].to_s.strip
        mode = ENV["CENSYS_API_MODE"].to_s.strip
        return nil if token.empty? && (id.empty? || secret.empty?)

        normalize_censys(
          "token" => token,
          "org_id" => org_id,
          "id" => id,
          "secret" => secret,
          "mode" => mode,
          "source" => "env"
        )
      end

      def normalize_censys(data)
        mode = data["mode"].to_s.strip
        mode = if mode.empty?
                 data["token"].to_s.empty? ? "legacy" : "platform"
               else
                 mode
               end
        raise ToolError, "Censys mode 必须是 platform 或 legacy" unless %w[platform legacy].include?(mode)

        data.merge("mode" => mode)
      end

      def validate_fofa(data)
        email = data["email"].to_s.strip
        key = data["key"].to_s.strip
        raise ToolError, "FOFA 需要 email 与 key" if email.empty? || key.empty?

        { "email" => email, "key" => key }
      end

      def validate_censys(data)
        token = data["token"].to_s.strip
        org_id = data["org_id"].to_s.strip
        id = data["id"].to_s.strip
        secret = data["secret"].to_s.strip
        mode = data["mode"].to_s.strip
        mode = if mode.empty?
                 token.empty? ? "legacy" : "platform"
               else
                 mode
               end
        raise ToolError, "Censys mode 必须是 platform 或 legacy" unless %w[platform legacy].include?(mode)
        if mode == "platform" && token.empty?
          raise ToolError, "Censys platform 模式需要 token（Personal Access Token）"
        end
        if mode == "legacy" && (id.empty? || secret.empty?)
          raise ToolError, "Censys legacy 模式需要 id 与 secret"
        end

        { "token" => token, "org_id" => org_id, "id" => id, "secret" => secret, "mode" => mode }
      end

      def safe_fetch(key)
        @vault.fetch(key)
      rescue VaultError
        nil
      end
    end
  end
end
