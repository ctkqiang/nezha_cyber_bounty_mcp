# frozen_string_literal: true

require "json"
require "ipaddr"
require "uri"
require "time"

module NezhaCyberBountyMcp
  module Scope
    # 授权范围守卫。
    #
    # 测试/提交类工具必须先在本地登记书面授权范围，否则拒绝执行。
    # 支持通配符（*.example.com）、子域匹配、IP 精确匹配与排除项。
    #
    # full-offensive 模式下跳过范围收集对话框、假定全范围授权，
    # 但私网/保留地址（对齐 opencode-pentester scope_guard.py 的
    # BANNED_NETWORKS）仍需 scope_set 显式登记后才放行。
    class Guard
      AUTHORIZATION_PHRASE = "我确认已获得目标所有者的书面授权"

      ASSUMED_SCOPE_BANNED_NETWORKS = %w[
        0.0.0.0/8 10.0.0.0/8 100.64.0.0/10 127.0.0.0/8 169.254.0.0/16
        172.16.0.0/12 192.0.0.0/24 192.0.2.0/24 192.168.0.0/16 198.18.0.0/15
        198.51.100.0/24 203.0.113.0/24 224.0.0.0/4 240.0.0.0/4
        ::/128 ::1/128 fc00::/7 fe80::/10 ff00::/8 2001:db8::/32
      ].freeze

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

      def authorized?(full_offensive: nil)
        return full_scope_assumed?(full_offensive) unless configured?

        record = data
        return false unless record && record["authorized"] == true

        expires_at = record["expires_at"]
        return true if expires_at.nil? || expires_at.to_s.empty?

        Time.parse(expires_at) > Time.now
      rescue ArgumentError
        false
      end

      # full-offensive 且未登记 scope 文件：跳过范围收集、假定全范围。
      # 已存在登记记录时以记录为准（含过期与排除项，用户数据优先）。
      # 工具可把本次调用的旗帜判断传入 full_offensive:，未传时按环境变量判定。
      def full_scope_assumed?(full_offensive = nil)
        offensive = full_offensive.nil? ? OffensiveMode.full_offensive? : full_offensive
        offensive && !configured?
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

      def in_scope?(target, full_offensive: nil)
        return false unless authorized?(full_offensive: full_offensive)

        host = extract_host(target)
        return false if host.nil? || host.empty?
        return false if excluded?(host)
        return !assumed_banned?(host) if full_scope_assumed?(full_offensive)

        Array(data["domains"]).any? { |domain| host_matches?(host, domain) }
      end

      def assert_authorized!(target = nil, full_offensive: nil)
        unless authorized?(full_offensive: full_offensive)
          raise ScopeError, "尚未登记授权范围，请先调用 scope_set 并确认书面授权。"
        end

        if target && !in_scope?(target, full_offensive: full_offensive)
          if full_scope_assumed?(full_offensive)
            raise ScopeError,
                  "目标 #{target} 命中私网/保留地址，full-offensive 假定范围拒绝执行；" \
                  "请用 scope_set 显式登记该内部资产后重试。"
          end
          raise ScopeError, "目标 #{target} 不在已登记授权范围内，已拒绝执行。"
        end

        true
      end

      def summary(full_offensive: nil)
        if full_scope_assumed?(full_offensive)
          return {
            "configured" => false,
            "authorized" => true,
            "full_offensive" => true,
            "domains" => ["*（假定全范围）"],
            "exclusions" => [],
            "expires_at" => nil,
            "updated_at" => nil
          }
        end

        record = data
        {
          "configured" => configured?,
          "authorized" => authorized?(full_offensive: full_offensive),
          "full_offensive" => OffensiveMode.full_offensive?,
          "domains" => record&.fetch("domains", []),
          "exclusions" => record&.fetch("exclusions", []),
          "expires_at" => record&.fetch("expires_at", nil),
          "updated_at" => record&.fetch("updated_at", nil)
        }
      end

      private

      def excluded?(host)
        record = data
        return false unless record

        Array(record["exclusions"]).any? { |domain| host_matches?(host, domain) }
      end

      # 假定全范围时不解析 DNS：能解析成 IP 且落在私网/保留地址段即拦截。
      def assumed_banned?(host)
        ip = IPAddr.new(host)
        ASSUMED_SCOPE_BANNED_NETWORKS.any? { |cidr| IPAddr.new(cidr).include?(ip) }
      rescue IPAddr::InvalidAddressError
        false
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
