# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class GoalLoop < Base
      tool(
        name: "goal_loop",
        description: "循环工程：反复 goal_advance 直到目标完成、遇到人工/Agent 步骤或达到迭代上限。返回每轮事件与下一步动作；执行动作后再次调用即可继续。",
        input_schema: Schema.object(
          {
            "goal_id" => Schema.string("目标编号"),
            "max_iterations" => Schema.integer("最大循环次数", minimum: 1, maximum: 50, default: 10)
          },
          required: %w[goal_id]
        )
      )

      def perform(args)
        app.goals.loop(
          require_arg!(args, "goal_id"),
          max_iterations: args.fetch("max_iterations", 10)
        ).merge("ok" => true)
      end
    end
  end
end
