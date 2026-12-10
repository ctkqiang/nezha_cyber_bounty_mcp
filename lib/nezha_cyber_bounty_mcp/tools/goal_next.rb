# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class GoalNext < Base
      tool(
        name: "goal_next",
        description: "只读查看目标的下一步动作（不改变状态）。适合 Agent 在执行前确认要调用哪个工具。",
        input_schema: Schema.object(
          { "goal_id" => Schema.string("目标编号") },
          required: %w[goal_id]
        )
      )

      def perform(args)
        result = app.goals.status(require_arg!(args, "goal_id"))
        {
          "ok" => true,
          "goal_id" => result["goal"]["id"],
          "progress" => result["progress"],
          "next_step" => result["next_step"],
          "action" => result["action"],
          "done" => result["done"]
        }
      end
    end
  end
end
