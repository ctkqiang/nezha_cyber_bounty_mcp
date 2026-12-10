# frozen_string_literal: true

require "digest"
require "uri"

module NezhaCyberBountyMcp
  module Report
    # 本地去重：对（平台 + 资产 + 漏洞类型 + 路径 + 参数）做指纹。
    class Dedupe
      def initialize(reports:)
        @reports = reports
      end

      def fingerprint(platform:, asset:, vuln_class:, target_url: nil, parameter: nil)
        material = [platform, asset, vuln_class, normalize_url(target_url), parameter]
                   .map { |value| normalize(value) }
                   .join("|")
        Digest::SHA256.hexdigest(material)[0, 16]
      end

      def check(fingerprint, exclude_id: nil)
        matches = @reports.all.select do |item|
          item["fingerprint"] == fingerprint && item["id"] != exclude_id
        end
        {
          "fingerprint" => fingerprint,
          "duplicate" => matches.any?,
          "matches" => matches.map { |item| @reports.summary(item) },
          "note" => matches.any? ? "存在相同指纹的历史报告，请确认是否重复提交。" : "未发现本地重复报告（平台侧仍需自行搜索历史漏洞）。"
        }
      end

      private

      def normalize(value)
        value.to_s.downcase.strip.gsub(/\s+/, " ")
      end

      def normalize_url(url)
        return "" if url.to_s.strip.empty?

        uri = URI.parse(url.to_s.match?(%r{\Ahttps?://}i) ? url.to_s : "http://#{url}")
        [uri.host, uri.path].compact.join.downcase.delete_suffix("/")
      rescue URI::InvalidURIError
        normalize(url)
      end
    end
  end
end
