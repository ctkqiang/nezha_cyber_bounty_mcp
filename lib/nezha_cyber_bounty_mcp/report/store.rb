# frozen_string_literal: true

require "json"
require "securerandom"
require "time"
require "fileutils"

module NezhaCyberBountyMcp
  module Report
    # 报告存储：每个报告一个 JSON 文件，位于 ~/.nezha-cyber-bounty-mcp/reports/。
    class Store
      attr_reader :config

      def initialize(config:)
        @config = config
        FileUtils.mkdir_p(config.reports_dir, mode: 0o700)
      end

      def next_id
        "RPT-#{Time.now.strftime('%Y%m%d')}-#{SecureRandom.hex(3).upcase}"
      end

      def save(data)
        data = data.transform_keys(&:to_s)
        data["id"] ||= next_id
        now = Time.now.utc.iso8601
        data["created_at"] ||= now
        data["updated_at"] = now
        data["status"] ||= "drafted"
        write(data)
        data
      end

      def update(id, changes)
        data = load(id)
        merged = data.merge(changes.transform_keys(&:to_s))
        merged["id"] = id
        merged["updated_at"] = Time.now.utc.iso8601
        write(merged)
        merged
      end

      def load(id)
        path = report_path(id)
        raise ValidationError, "报告不存在：#{id}" unless File.exist?(path)

        JSON.parse(File.read(path))
      rescue JSON::ParserError
        raise ValidationError, "报告文件损坏：#{path}"
      end

      def exist?(id)
        File.exist?(report_path(id))
      end

      def all
        Dir.glob(File.join(@config.reports_dir, "*.json")).sort.filter_map do |path|
          JSON.parse(File.read(path))
        rescue JSON::ParserError
          nil
        end
      end

      def list(filters = {})
        items = all
        items = items.select { |item| item["platform"] == filters["platform"] } if filters["platform"]
        items = items.select { |item| item["status"] == filters["status"] } if filters["status"]
        items.sort_by { |item| item["updated_at"].to_s }.reverse.map { |item| summary(item) }
      end

      def summary(item)
        {
          "id" => item["id"],
          "title" => item["title"],
          "platform" => item["platform"],
          "asset" => item["asset"],
          "vuln_class" => item["vuln_class"],
          "severity" => item["severity"],
          "status" => item["status"],
          "fingerprint" => item["fingerprint"],
          "updated_at" => item["updated_at"]
        }
      end

      def mark_submitted(id, proof)
        update(id, {
                 "status" => "submitted",
                 "submission" => {
                   "mode" => proof["mode"] || "browser_bridge",
                   "receipt" => proof["receipt"],
                   "url" => proof["url"],
                   "submitted_at" => Time.now.utc.iso8601
                 }
               })
      end

      private

      def write(data)
        id = data.fetch("id")
        raise ValidationError, "报告编号非法：#{id}" unless id.match?(/\ARPT-\d{8}-[A-F0-9]{6}\z/)

        tmp = "#{report_path(id)}.tmp.#{Process.pid}"
        File.write(tmp, JSON.pretty_generate(data))
        File.rename(tmp, report_path(id))
      ensure
        File.delete(tmp) if tmp && File.exist?(tmp)
      end

      def report_path(id)
        sanitized = id.to_s.gsub(/[^A-Za-z0-9\-]/, "")
        raise ValidationError, "报告编号非法：#{id}" if sanitized.empty? || sanitized != id.to_s

        File.join(@config.reports_dir, "#{sanitized}.json")
      end
    end
  end
end
