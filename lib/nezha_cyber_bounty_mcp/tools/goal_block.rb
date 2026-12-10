# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class GoalBlock < Base
      tool(
        name: "goal_block",
        description: "把目标步骤标记为 blocked 并记录原因，目标整体暂停。适合授权缺失、资产不可达或用户中止。",
        input_schema: Schema.object(
          {
            "goal_id" => Schema.string("目标编号"),
            "step_id" => Schema.string("步骤编号"),
            "reason" => Schema.string("阻塞原因")
          },
          required: %w[goal_id step_id reason]
        )
      )

      def perform(args)
        app.goals.block(
          require_arg!(args, "goal_id"),
          require_arg!(args, "step_id"),
          reason: require_arg!(args, "reason")
        ).merge("ok" => true)
      end
    end
  end
end
