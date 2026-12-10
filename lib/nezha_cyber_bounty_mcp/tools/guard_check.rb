# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class GuardCheck < Base
      tool(
        name: "guard_check",
        description: "检查一段描述或测试类型是否命中封禁动作（DDoS、压力测试、流量攻击等）。BAN=DDoS：本工具永不协助 DDoS。",
        input_schema: Schema.object(
          {
            "input" => Schema.string("待检查的文本，例如 “对登录接口做 http flood”"),
            "test_types" => Schema.array("待检查的测试类型列表", items: { "type" => "string" })
          }
        )
      )

      def perform(args)
        input = args["input"].to_s
        test_types = args["test_types"].is_a?(Array) ? args["test_types"] : []
        if input.strip.empty? && test_types.empty?
          raise ToolError, "input 与 test_types 至少提供一个"
        end

        results = []
        results << Guards::BanList.classify(input) unless input.strip.empty?
        test_types.each do |type|
          results << Guards::BanList.classify(type)
        end
        banned = results.any? { |item| item["banned"] } ||
                 test_types.any? { |type| Guards::BanList.banned?(type) }

        {
          "banned" => banned,
          "results" => results,
          "guardrail" => GUARDRAIL,
          "note" => banned ? "命中封禁动作，禁止执行，也不得写入复现步骤。" : "未命中封禁动作；仍需确保在书面授权范围内测试。"
        }
      end

      private

      # 该工具本身就是分类器，不能因为输入含 DDoS 字样而被入口拦截。
      def enforce_ban_list!(_args)
        true
      end
    end
  end
end
