# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Report
    # 提交前校验器：七道门，任一 fail 即不可提交。
    #
    # 门禁：授权范围 / 标题质量 / 复现步骤 / 影响证明 / 证据 /
    #       严重性评分 / 合规（禁止 DDoS 与流量工具）。
    class Validator
      FUZZY_WORDS = /疑似|可能存在|可能|也许|或许|大概|待确认|疑似存在/.freeze
      WEAK_IMPACT = /\A(?:暂无|无|不知道|待补充|n\/a)\z/i.freeze
      REQUEST_ARTIFACT = %r{https?://|(?:GET|POST|PUT|DELETE|PATCH)\s|curl|请求|响应|Burp|抓包}i.freeze

      def initialize(scope:, dedupe:)
        @scope = scope
        @dedupe = dedupe
      end

      def validate(report)
        gates = [
          scope_gate(report),
          title_gate(report),
          steps_gate(report),
          impact_gate(report),
          evidence_gate(report),
          score_gate(report),
          compliance_gate(report),
          dedupe_gate(report)
        ]
        failed = gates.count { |gate| gate["level"] == "fail" }
        warnings = gates.count { |gate| gate["level"] == "warn" }
        {
          "report_id" => report["id"],
          "passed" => failed.zero?,
          "failed_count" => failed,
          "warning_count" => warnings,
          "gates" => gates,
          "checked_at" => Time.now.utc.iso8601
        }
      end

      private

      def gate(id, name, level, detail)
        { "id" => id, "name" => name, "level" => level, "detail" => detail }
      end

      def scope_gate(report)
        offensive = OffensiveMode.full_offensive?
        unless @scope.authorized?(full_offensive: offensive)
          return gate("scope", "授权与范围", "fail", "尚未登记有效授权。请先调用 scope_set 登记书面授权范围。")
        end

        target = report["target_url"].to_s.strip
        if target.empty?
          return gate("scope", "授权与范围", "warn", "报告未填写 target_url，无法自动核对目标是否在授权范围内。")
        end

        if @scope.in_scope?(target, full_offensive: offensive)
          detail = if @scope.full_scope_assumed?(offensive)
                     "full-offensive：假定全范围授权（私网/保留地址仍拦截）。"
                   else
                     "目标在已登记授权范围内。"
                   end
          gate("scope", "授权与范围", "pass", detail)
        else
          gate("scope", "授权与范围", "fail", "目标 #{target} 不在授权范围内，禁止提交。")
        end
      end

      def title_gate(report)
        title = report["title"].to_s.strip
        return gate("title", "标题质量", "fail", "标题为空。") if title.empty?
        return gate("title", "标题质量", "fail", "标题含“#{title[FUZZY_WORDS]}”等不确定表述，请给出可验证结论。") if title.match?(FUZZY_WORDS)
        return gate("title", "标题质量", "fail", "标题过短（至少 8 个字符），应包含资产 + 漏洞类型 + 影响。") if title.length < 8

        gate("title", "标题质量", "pass", "标题包含明确资产与漏洞结论。")
      end

      def steps_gate(report)
        steps = report["steps"].to_s.strip
        return gate("steps", "复现步骤", "fail", "复现步骤为空。") if steps.length < 40

        numbered = steps.scan(/^\s*(?:\d+[.、)]|第[一二三四五六七八九十]+步)/).size
        lines = steps.lines.size
        if numbered < 2 && lines < 3
          return gate("steps", "复现步骤", "fail", "请提供分步复现（至少 2 个编号步骤或 3 行内容）。")
        end

        unless steps.match?(REQUEST_ARTIFACT)
          return gate("steps", "复现步骤", "warn", "步骤中未发现 URL/请求/响应等证据，建议补充可核验细节。")
        end

        gate("steps", "复现步骤", "pass", "步骤可分段复现且包含请求细节。")
      end

      def impact_gate(report)
        impact = report["impact"].to_s.strip
        return gate("impact", "影响证明", "fail", "漏洞影响为空。") if impact.length < 20
        return gate("impact", "影响证明", "fail", "影响描述过于笼统，请写明可达到的具体后果。") if impact.match?(WEAK_IMPACT)

        gate("impact", "影响证明", "pass", "影响描述具体。")
      end

      def evidence_gate(report)
        evidence = report["evidence"].to_s.strip
        return gate("evidence", "证据", "fail", "缺少证据，请附请求记录/截图说明/日志。") if evidence.length < 8
        return gate("evidence", "证据", "fail", "证据仍是占位符（TODO/待补充）。") if evidence.match?(/\bTODO\b|待补充/i)

        gate("evidence", "证据", "pass", "已包含证据说明。")
      end

      def score_gate(report)
        vector = report["cvss_vector"].to_s.strip
        if vector.empty?
          return gate("score", "严重性评分", "warn", "未提供 CVSS 3.1 向量，仅使用人工定级 #{report['severity']}。")
        end

        cvss = CVSS.new(vector)
        if report["severity"] && report["severity"] != cvss.severity
          return gate("score", "严重性评分", "warn",
                      "人工定级 #{report['severity']} 与 CVSS 计算 #{cvss.severity}（#{cvss.score}）不一致。")
        end

        gate("score", "严重性评分", "pass", "CVSS #{cvss.score}（#{cvss.severity}）。")
      rescue ToolError => e
        gate("score", "严重性评分", "fail", "CVSS 向量无效：#{e.message}")
      end

      def compliance_gate(report)
        steps = report["steps"].to_s
        if Guards::BanList.flood_tools?(steps)
          return gate("compliance", "合规与封禁动作", "fail",
                      "复现步骤包含流量/压测工具命令，违反 BAN=DDoS 规则，禁止提交。")
        end

        unknown = Platforms::Registry.find(report["platform"]).nil?
        return gate("compliance", "合规与封禁动作", "fail", "未知平台 #{report['platform']}。") if unknown

        gate("compliance", "合规与封禁动作", "pass", "未包含 DDoS/压力测试内容，平台有效。")
      end

      def dedupe_gate(report)
        fingerprint = report["fingerprint"]
        return gate("dedupe", "本地去重", "warn", "缺少去重指纹，建议重新生成报告。") if fingerprint.to_s.empty?

        result = @dedupe.check(fingerprint, exclude_id: report["id"])
        if result["duplicate"]
          ids = result["matches"].map { |item| item["id"] }.join("、")
          return gate("dedupe", "本地去重", "fail", "与历史报告重复：#{ids}。请确认是否为同一漏洞。")
        end

        gate("dedupe", "本地去重", "pass", "本地无重复指纹（平台侧仍需自行检索）。")
      end
    end
  end
end
