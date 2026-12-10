# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class SkillSearch < Base
      tool(
        name: "skill_search",
        description: "在技能库中按关键词搜索（标题、标签、正文均参与匹配），返回命中技能与摘要。",
        input_schema: Schema.object(
          { "query" => Schema.string("关键词，例如 SSRF、越权、支付、报告") },
          required: %w[query]
        )
      )

      def perform(args)
        query = require_arg!(args, "query")
        matches = app.skills.search(query)
        {
          "ok" => true,
          "query" => query,
          "count" => matches.size,
          "results" => matches.map do |skill|
            {
              "id" => skill["id"],
              "title" => skill["meta"]["title"],
              "platforms" => Array(skill["meta"]["platforms"]),
              "excerpt" => excerpt(skill["body"], query)
            }
          end
        }
      end

      private

      def excerpt(body, query)
        index = body.downcase.index(query.downcase)
        return body[0, 200] if index.nil?

        start = [index - 60, 0].max
        body[start, 240].to_s
      end
    end
  end
end
