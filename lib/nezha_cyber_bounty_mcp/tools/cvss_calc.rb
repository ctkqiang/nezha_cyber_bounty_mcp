# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class CvssCalc < Base
      tool(
        name: "cvss_calc",
        description: "计算 CVSS 3.1 基础评分与严重等级。输入完整向量，例如 CVSS:3.1/AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:H。",
        input_schema: Schema.object(
          { "vector" => Schema.string("CVSS 3.1 向量（以 CVSS:3.1/ 开头；缺少前缀会自动补全）") },
          required: %w[vector]
        )
      )

      def perform(args)
        vector = require_arg!(args, "vector")
        cvss = Report::CVSS.new(vector)
        {
          "ok" => true,
          "vector" => cvss.vector,
          "score" => cvss.score,
          "severity" => cvss.severity,
          "metrics" => cvss.metrics
        }
      end
    end
  end
end
