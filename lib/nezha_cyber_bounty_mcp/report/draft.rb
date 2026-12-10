# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Report
    # 报告数据视图 + Markdown 渲染。
    module Rendering
      module_function

      def render(data)
        lines = []
        lines << "# #{data['title']}"
        lines << ""
        lines << "| 字段 | 内容 |"
        lines << "| --- | --- |"
        lines << "| 报告编号 | #{data['id']} |"
        lines << "| 平台 | #{data['platform_display']} |"
        lines << "| 资产 | #{data['asset']} |"
        lines << "| 漏洞类型 | #{data['vuln_class']} |"
        lines << "| 严重程度 | #{data['severity']}#{score_suffix(data)} |"
        lines << "| 状态 | #{status_label(data['status'])} |"
        lines << ""
        section(lines, "漏洞概述", data["summary"])
        section(lines, "复现步骤", data["steps"])
        section(lines, "漏洞影响", data["impact"])
        section(lines, "修复建议", data["remediation"])
        section(lines, "证据", data["evidence"])
        lines.join("\n")
      end

      def email(data)
        subject = "[漏洞报送] #{data['asset']} - #{data['title']}"
        <<~EMAIL
          To: #{data['platform'] == 'cnvd' ? 'cnvd@cnvd.org.cn' : '（请填写平台接收邮箱）'}
          Subject: #{subject}
          MIME-Version: 1.0
          Content-Type: text/plain; charset=UTF-8

          #{render(data)}

          -- 
          本邮件由 nezha-cyber-bounty-mcp 生成，发送前请人工复核脱敏内容。
        EMAIL
      end

      def status_label(status)
        {
          "drafted" => "草稿",
          "validated" => "已通过校验",
          "prepared" => "已生成提交包",
          "awaiting_manual" => "等待人工确认提交",
          "submitted" => "已提交（待平台回执）",
          "archived" => "已归档"
        }.fetch(status.to_s, status.to_s)
      end

      def score_suffix(data)
        return "" if data["cvss_score"].nil?

        vector = data["cvss_vector"] ? "（#{data['cvss_vector']}）" : ""
        " — CVSS #{data['cvss_score']}#{vector}"
      end

      def section(lines, title, content)
        lines << ""
        lines << "## #{title}"
        lines << ""
        lines << content.to_s.strip
      end
    end

    # 草稿对象：对报告 Hash 的轻量包装，禁止写入未知字段。
    class Draft
      ALLOWED_KEYS = %w[
        id platform platform_display asset target_url title vuln_class severity
        cvss_vector cvss_score summary steps impact remediation evidence
        skill_ids fingerprint status submission commands created_at updated_at
      ].freeze

      attr_reader :data

      def initialize(data)
        @data = data.transform_keys(&:to_s).slice(*ALLOWED_KEYS)
      end

      def [](key) = @data[key.to_s]
      def []=(key, value)
        key = key.to_s
        raise ToolError, "不允许的字段：#{key}" unless ALLOWED_KEYS.include?(key)

        @data[key] = value
      end

      def to_h = @data
      def markdown = Rendering.render(@data)
      def fingerprint = @data["fingerprint"]
    end
  end
end
