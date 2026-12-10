# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class GoalComplete < Base
      tool(
        name: "goal_complete",
        description: "标记目标步骤完成并记录证据；全部步骤完成后目标自动变为 done。只允许标记当前目标中存在的步骤。",
        input_schema: Schema.object(
          {
            "goal_id" => Schema.string("目标编号"),
            "step_id" => Schema.string("步骤编号，例如 s1"),
            "evidence" => Schema.string("完成证据（报告编号、请求记录、回执等）")
          },
          required: %w[goal_id step_id]
        )
      )

      def perform(args)
        app.goals.complete(
          require_arg!(args, "goal_id"),
          require_arg!(args, "step_id"),
          evidence: args["evidence"]
        ).merge("ok" => true)
      end
    end
  end
end
