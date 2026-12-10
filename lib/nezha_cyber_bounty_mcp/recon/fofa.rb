# frozen_string_literal: true

require "uri"

module NezhaCyberBountyMcp
  module Recon
    # FOFA API 客户端（只读）。
    # 文档：GET /api/v1/search/all?email=&key=&qbase64=&fields=&page=&size=
    class Fofa
      DEFAULT_BASE = "https://fofa.info"
      DEFAULT_FIELDS = "host,ip,port,title,domain"
      MAX_SIZE = 500

      def initialize(vault:, http: HttpClient.new, base_url: nil)
        @credentials = Credentials.new(vault: vault)
        @http = http
        @base_url = (base_url || ENV.fetch("FOFA_BASE_URL", DEFAULT_BASE)).to_s.delete_suffix("/")
      end

      def search(query:, size: 50, fields: DEFAULT_FIELDS)
        query = query.to_s.strip
        raise ToolError, "FOFA 查询不能为空" if query.empty?

        fields = normalize_fields(fields)
        size = size.to_i.clamp(1, MAX_SIZE)
        credentials = @credentials.fofa!

        params = {
          "email" => credentials["email"],
          "key" => credentials["key"],
          "qbase64" => [query].pack("m0"),
          "fields" => fields,
          "page" => 1,
          "size" => size
        }
        url = "#{@base_url}/api/v1/search/all?#{URI.encode_www_form(params)}"
        response = @http.get_json(url)
        if response["error"] == true || response["errmsg"]
          raise ToolError, "FOFA API 错误：#{response['errmsg'] || 'unknown'}"
        end

        rows = Array(response["results"]).map do |row|
          if row.is_a?(Hash)
            row
          else
            fields.split(",").zip(Array(row)).to_h
          end
        end
        {
          "ok" => true,
          "provider" => "fofa",
          "query" => query,
          "fields" => fields.split(","),
          "size" => rows.size,
          "total" => response["size"],
          "results" => rows
        }
      end

      private

      def normalize_fields(fields)
        value = fields.to_s.strip
        value = DEFAULT_FIELDS if value.empty?
        unless value.match?(/\A[A-Za-z0-9_,.]+\z/)
          raise ToolError, "FOFA fields 只能包含字母、数字、下划线、逗号和点"
        end

        value
      end
    end
  end
end
