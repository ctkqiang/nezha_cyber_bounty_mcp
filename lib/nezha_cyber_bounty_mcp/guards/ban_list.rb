# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Guards
    # 封禁动作守卫：本项目禁止 DDoS / 拒绝服务 / 压力测试类动作。
    #
    # 注意：报告正文可以描述“拒绝服务”这一漏洞类别（CNVD 允许收录），
    # 但工具不会协助执行、编排或放大任何流量攻击。这里只拦截动作型参数
    # （test_types / action / planned_actions），不对报告正文做关键词拦截。
    module BanList
      BANNED_TEST_TYPES = %w[
        ddos dos flood http-flood https-flood syn-flood synflood udp-flood
        slowloris slowhttp stress stress-test load-test loadtest
        amplification reflection cc cc-attack brute-flood
        压测 压力测试 泛洪 流量攻击 拒绝服务攻击 拒绝服务测试 cc攻击
      ].freeze

      ACTION_PATTERNS = [
        /\bddos\b/i,
        /\bdos\b/i,
        /\bflood\b/i,
        /\bslowloris\b/i,
        /\bsyn[\s-]?flood\b/i,
        /\budp[\s-]?flood\b/i,
        /\bhttp[\s-]?flood\b/i,
        /\b(?:hping3|goldeneye|slowhttptest|loic|hoic|xerxes)\b/i,
        /\bamplification\b/i,
        /压测|压力测试|泛洪|流量攻击|拒绝服务|打瘫|打崩|打死/i
      ].freeze

      # 报告复现步骤中若出现这些“流量工具”命令，说明可能在教人做 DDoS，
      # 校验器会直接拒绝该报告。
      FLOOD_TOOL_PATTERNS = [
        /\bhping3\b/i,
        /\bslowhttptest\b/i,
        /\bgoldeneye\b/i,
        /\b(?:loic|hoic|xerxes)\b/i,
        /\bwrk\b/i,
        /\bsiege\b/i,
        /\bjmeter\b/i,
        /\blocust\b/i,
        /\bab\s+-(?:n|c)\b/i
      ].freeze

      GUARDRAIL_TEXT = "本工具禁止 DDoS、拒绝服务攻击与压力测试；仅允许在书面授权范围内做非破坏性验证。"

      module_function

      # 校验 test_types 数组，命中封禁类型直接抛异常。
      def check_test_types!(types)
        Array(types).each do |type|
          next unless banned?(type)

          raise BannedActionError,
                "禁止 #{type}：#{GUARDRAIL_TEXT}"
        end
        true
      end

      # 校验动作型参数（工具入口统一调用）。
      def check_arguments!(args)
        return true unless args.is_a?(Hash)

        %w[test_type test_types action actions planned_actions].each do |key|
          value = args[key]
          next if value.nil?

          items = value.is_a?(Array) ? value : [value]
          items.each do |item|
            next unless item.is_a?(String) && banned?(item)

            raise BannedActionError, "禁止的动作 #{item.inspect}：#{GUARDRAIL_TEXT}"
          end
        end
        true
      end

      def banned?(text)
        return false if text.to_s.strip.empty?

        ACTION_PATTERNS.any? { |pattern| pattern.match?(text.to_s) }
      end

      # 供 ban_check 工具使用的透明分类，不抛异常。
      def classify(text)
        matched = ACTION_PATTERNS.select { |pattern| pattern.match?(text.to_s) }
        {
          "input" => text,
          "banned" => matched.any?,
          "matched_patterns" => matched.map(&:source),
          "guardrail" => GUARDRAIL_TEXT
        }
      end

      def flood_tools?(text)
        FLOOD_TOOL_PATTERNS.any? { |pattern| pattern.match?(text.to_s) }
      end
    end
  end
end
