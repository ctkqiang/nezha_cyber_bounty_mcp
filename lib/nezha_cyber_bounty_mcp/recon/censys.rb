# frozen_string_literal: true

require "uri"

module NezhaCyberBountyMcp
  module Recon
    # Censys 客户端（只读）。
    #
    # Platform API（推荐）：
    #   POST https://api.platform.censys.io/v3/global/search/query
    #   Authorization: Bearer <PAT>
    #   X-Organization-ID: <org>（可选，也可用 ?organization_id=）
    #   body: {"query": "host.services.port: 443", "page_size": 50}
    #
    # Legacy API（兼容旧账号）：
    #   GET https://search.censys.io/api/v2/hosts/search?q=...&per_page=...
    #   Authorization: Basic base64(id:secret)
    class Censys
      PLATFORM_BASE = "https://api.platform.censys.io"
      LEGACY_BASE = "https://search.censys.io"
      MAX_SIZE = 100
      KINDS = %w[hosts certificates].freeze

      def initialize(vault:, http: HttpClient.new, base_url: nil)
        @credentials = Credentials.new(vault: vault)
        @http = http
        @base_url = base_url
      end

      def search(query:, size: 50, kind: "hosts")
        query = query.to_s.strip
        raise ToolError, "Censys 查询不能为空" if query.empty?

        kind = kind.to_s
        raise ToolError, "kind 必须是 #{KINDS.join('/')}" unless KINDS.include?(kind)

        size = size.to_i.clamp(1, MAX_SIZE)
        credentials = @credentials.censys!

        if credentials["mode"] == "platform"
          platform_search(query: query, size: size, credentials: credentials)
        else
          legacy_search(query: query, size: size, kind: kind, credentials: credentials)
        end
      end

      private

      def platform_search(query:, size:, credentials:)
        base = (@base_url || ENV.fetch("CENSYS_API_BASE", PLATFORM_BASE)).to_s.delete_suffix("/")
        org_id = credentials["org_id"].to_s.strip
        url = "#{base}/v3/global/search/query"
        url = "#{url}?#{URI.encode_www_form('organization_id' => org_id)}" unless org_id.empty?
        headers = { "Authorization" => "Bearer #{credentials['token']}" }
        headers["X-Organization-ID"] = org_id unless org_id.empty?

        response = @http.post_json(url, body: { "query" => query, "page_size" => size }, headers: headers)
        result = response["result"].is_a?(Hash) ? response["result"] : response
        hits = Array(result["hits"] || result["results"] || response["hits"])
        {
          "ok" => true,
          "provider" => "censys",
          "mode" => "platform",
          "query" => query,
          "size" => hits.size,
          "total" => result["total_hits"] || result["total"],
          "next_page_token" => result["next_page_token"],
          "results" => hits
        }
      end

      def legacy_search(query:, size:, kind:, credentials:)
        base = (@base_url || ENV.fetch("CENSYS_API_BASE", LEGACY_BASE)).to_s.delete_suffix("/")
        url = "#{base}/api/v2/#{kind}/search?#{URI.encode_www_form('q' => query, 'per_page' => size)}"
        token = ["#{credentials['id']}:#{credentials['secret']}"].pack("m0")
        response = @http.get_json(url, headers: { "Authorization" => "Basic #{token}" })
        result = response["result"].is_a?(Hash) ? response["result"] : response
        hits = Array(result["hits"] || result["results"] || response["hits"])
        {
          "ok" => true,
          "provider" => "censys",
          "mode" => "legacy",
          "query" => query,
          "kind" => kind,
          "size" => hits.size,
          "total" => result["total"],
          "results" => hits
        }
      end
    end
  end
end
