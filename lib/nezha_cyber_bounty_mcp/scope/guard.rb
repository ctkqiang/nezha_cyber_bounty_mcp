# frozen_string_literal: true

require "json"
require "uri"
require "time"

module NezhaCyberBountyMcp
  module Scope
    # 授权范围守卫。
    #
    # 测试/提交类工具必须先在本地登记书面授权范围，否则拒绝执行。
    # 支持通配符（*.example.com）、子域匹配、IP 精确匹配与排除项。
    class Guard
      AUTHORIZATION_PHRASE = "我确认已获得目标所有者的书面授权"

      attr_reader :config

      def initialize(config:)
        @config = config
      end

      def configured?
        File.exist?(@config.scope_path)
      end

      def data
        return nil unless configured?

        JSON.parse(File.read(@config.scope_path))
      rescue JSON::ParserError
        raise ScopeError, "授权范围文件已损坏：#{@config.scope_path}"
      end

      def authorized?
        record = data
        return false unless record && record["authorized"] == true

        expires_at = record["expires_at"]
        return true if expires_at.nil? || expires_at.to_s.empty?

        Time.parse(expires_at) > Time.now
      rescue ArgumentError
        false
      end

      def authorize!(statement:, domains:, exclusions: [], expires_at: nil)
        unless statement.to_s.include?(AUTHORIZATION_PHRASE)
          raise ScopeError,
                "必须原样包含授权确认语句：#{AUTHORIZATION_PHRASE}。" \
                "未获得书面授权前，禁止对本工具登记任何测试范围。"
        end

        domain_list = Array(domains).map(&:to_s).map(&:strip).reject(&:empty?)
        raise ScopeError, "授权范围至少需要一个域名或 IP" if domain_list.empty?

        record = {
          "authorized" => true,
          "statement" => statement,
          "domains" => domain_list.uniq,
          "exclusions" => Array(exclusions).map(&:to_s).map(&:strip).reject(&:empty?),
          "expires_at" => normalize_time(expires_at),
          "updated_at" => Time.now.utc.iso8601
        }
        atomic_write(JSON.pretty_generate(record))
        record
      end

      def in_scope?(target)
        return false unless authorized?

        host = extract_host(target)
        return false if host.nil? || host.empty?
        return false if excluded?(host)

        Array(data["domains"]).any? { |domain| host_matches?(host, domain) }
      end

      def assert_authorized!(target = nil)
        raise ScopeError, "尚未登记授权范围，请先调用 scope_set 并确认书面授权。" unless authorized?

        if target && !in_scope?(target)
          raise ScopeError, "目标 #{target} 不在已登记授权范围内，已拒绝执行。"
        end

        true
      end

      def summary
        record = data
        {
          "configured" => configured?,
          "authorized" => authorized?,
          "domains" => record&.fetch("domains", []),
          "exclusions" => record&.fetch("exclusions", []),
          "expires_at" => record&.fetch("expires_at", nil),
          "updated_at" => record&.fetch("updated_at", nil)
        }
      end

      private

      def excluded?(host)
        Array(data["exclusions"]).any? { |domain| host_matches?(host, domain) }
      end

      def host_matches?(host, domain)
        normalized = domain.to_s.downcase.strip.sub(/\A\*\./, "")
        return false if normalized.empty?
        return host == normalized if ip_literal?(normalized)

        host == normalized || host.end_with?(".#{normalized}")
      end

      def ip_literal?(value)
        value.match?(/\A\d{1,3}(?:\.\d{1,3}){3}\z/) || value.include?(":")
      end

      def extract_host(target)
        value = target.to_s.strip
        return nil if value.empty?

        with_scheme = value.match?(%r{\Ahttps?://}i) ? value : "http://#{value}"
        URI.parse(with_scheme).host&.downcase
      rescue URI::InvalidURIError
        value.split("/").first.to_s.downcase
      end

      def normalize_time(value)
        return nil if value.nil? || value.to_s.strip.empty?

        Time.parse(value.to_s).utc.iso8601
      rescue ArgumentError
        raise ScopeError, "expires_at 不是合法时间，请使用 ISO8601 格式（例如 2026-12-31T23:59:59Z）"
      end

      def atomic_write(content)
        tmp = "#{@config.scope_path}.tmp.#{Process.pid}"
        File.write(tmp, content)
        File.chmod(0o600, tmp) if File.respond_to?(:chmod)
        File.rename(tmp, @config.scope_path)
      ensure
        File.delete(tmp) if tmp && File.exist?(tmp)
      end
    end
  end
end
