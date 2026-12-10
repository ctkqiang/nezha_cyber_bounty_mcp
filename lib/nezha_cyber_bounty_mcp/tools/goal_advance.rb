# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class GoalAdvance < Base
      tool(
        name: "goal_advance",
        description: "自动推进目标：对授权、登录态、技能计划、报告关联、七道门校验等可判定步骤自动检查并标记完成；遇到人工步骤返回 waiting 与建议动作。",
        input_schema: Schema.object(
          { "goal_id" => Schema.string("目标编号") },
          required: %w[goal_id]
        )
      )

      def perform(args)
        app.goals.advance(require_arg!(args, "goal_id")).merge("ok" => true)
      end
    end
  end
end
