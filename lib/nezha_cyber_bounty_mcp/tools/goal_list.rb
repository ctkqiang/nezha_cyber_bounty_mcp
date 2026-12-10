# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class GoalList < Base
      tool(
        name: "goal_list",
        description: "列出本地持久化的目标（按状态过滤），显示进度、下一步与更新时间。",
        input_schema: Schema.object(
          { "status" => Schema.string("按状态过滤", enum: %w[active done blocked]) }
        )
      )

      def perform(args)
        goals = app.goals.list(status: args["status"])
        {
          "ok" => true,
          "count" => goals.size,
          "goals" => goals
        }
      end
    end
  end
end
