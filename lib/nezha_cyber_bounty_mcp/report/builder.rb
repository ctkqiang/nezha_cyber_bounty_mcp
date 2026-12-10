# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Report
    # 报告构建器：校验必要字段、自动计算 CVSS、关联技能、生成去重指纹后入库。
    class Builder
      SEVERITIES = %w[无 低危 中危 高危 严重].freeze

      def initialize(reports:, skills:)
        @reports = reports
        @skills = skills
      end

      def build(input)
        platform = Platforms::Registry.find!(input["platform"])
        require_field!(input, "asset")
        require_field!(input, "title")
        require_field!(input, "vuln_class")
        require_field!(input, "summary")
        require_field!(input, "steps")
        require_field!(input, "impact")

        cvss = parse_cvss(input["cvss_vector"])
        severity = input["severity"].to_s.strip
        severity = cvss&.severity || "中危" if severity.empty?
        unless SEVERITIES.include?(severity)
          raise ToolError, "severity 必须是 #{SEVERITIES.join('/')} 之一"
        end

        related = @skills.related([input["vuln_class"]], platform: platform.name)
        fingerprint = dedupe.fingerprint(
          platform: platform.name,
          asset: input["asset"],
          vuln_class: input["vuln_class"],
          target_url: input["target_url"],
          parameter: input["parameter"]
        )
        mapped = Frameworks::Mapper.new.map(input["vuln_class"], frameworks: input["frameworks"]) ||
                 Frameworks::Mapper.new.map("generic")

        draft = Draft.new(
          "id" => @reports.next_id,
          "platform" => platform.name,
          "platform_display" => platform.display_name,
          "asset" => input["asset"].to_s.strip,
          "target_url" => input["target_url"].to_s.strip.empty? ? nil : input["target_url"].to_s.strip,
          "title" => input["title"].to_s.strip,
          "vuln_class" => input["vuln_class"].to_s.strip,
          "severity" => severity,
          "cvss_vector" => cvss&.vector,
          "cvss_score" => cvss&.score,
          "summary" => input["summary"].to_s.strip,
          "steps" => input["steps"].to_s.strip,
          "impact" => input["impact"].to_s.strip,
          "remediation" => input["remediation"].to_s.strip.empty? ? "建议按最小权限与输入校验原则修复，并在修复后回归验证。" : input["remediation"].to_s.strip,
          "evidence" => input["evidence"].to_s.strip,
          "skill_ids" => related.map { |skill| skill["id"] },
          "frameworks" => mapped ? mapped["frameworks"] : nil,
          "fingerprint" => fingerprint,
          "status" => "drafted"
        ).to_h

        @reports.save(draft)
      end

      private

      def require_field!(input, key)
        value = input[key]
        raise ToolError, "缺少必填字段：#{key}" if value.nil? || value.to_s.strip.empty?
      end

      def parse_cvss(vector)
        return nil if vector.to_s.strip.empty?

        CVSS.new(vector)
      end

      def dedupe
        @dedupe ||= Dedupe.new(reports: @reports)
      end
    end
  end
end
