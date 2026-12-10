# frozen_string_literal: true

require "json"
require "net/http"
require "openssl"
require "uri"

module NezhaCyberBountyMcp
  module Recon
    # 极简 JSON HTTP 客户端：只用于 FOFA/Censys 的只读查询。
    # 不跟随任意跳转、不记录 URL（URL 可能含 API key）。
    class HttpClient
      USER_AGENT = "nezha-cyber-bounty-mcp/#{NezhaCyberBountyMcp::VERSION}"
      MAX_BODY = 2 * 1024 * 1024

      def get_json(url, headers: {})
        request(Net::HTTP::Get, url, headers: headers)
      end

      def post_json(url, body:, headers: {})
        request(Net::HTTP::Post, url, headers: headers, body: JSON.generate(body))
      end

      private

      def request(klass, url, headers:, body: nil)
        uri = URI(url)
        unless uri.is_a?(URI::HTTPS) || (uri.is_a?(URI::HTTP) && %w[127.0.0.1 localhost ::1].include?(uri.host))
          raise ToolError, "只允许 HTTPS 或回环 HTTP API"
        end

        request = klass.new(uri)
        request["User-Agent"] = USER_AGENT
        request["Accept"] = "application/json"
        headers.each { |key, value| request[key] = value.to_s unless value.to_s.empty? }
        if body
          request["Content-Type"] = "application/json"
          request.body = body
        end

        response = Net::HTTP.start(
          uri.host,
          uri.port,
          use_ssl: uri.scheme == "https",
          open_timeout: 10,
          read_timeout: 30
        ) { |http| http.request(request) }

        payload = response.body.to_s
        if payload.bytesize > MAX_BODY
          raise ToolError, "API 响应过大（#{payload.bytesize} 字节），已拒绝"
        end

        unless response.is_a?(Net::HTTPSuccess)
          raise ToolError, "API 请求失败（HTTP #{response.code}）：#{truncate(payload)}"
        end

        JSON.parse(payload)
      rescue JSON::ParserError
        raise ToolError, "API 返回不是合法 JSON"
      rescue Timeout::Error, Errno::ECONNREFUSED, Errno::EHOSTUNREACH, SocketError, OpenSSL::SSL::SSLError => e
        raise ToolError, "API 请求失败：#{e.class}"
      end

      def truncate(text)
        Support::Redactor.scrub_string(text.to_s)[0, 300]
      end
    end
  end
end
