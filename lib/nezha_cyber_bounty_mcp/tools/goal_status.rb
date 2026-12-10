# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class GoalStatus < Base
      tool(
        name: "goal_status",
        description: "查看目标完整状态：步骤、进度、下一步建议与循环协议。不给 goal_id 时返回活跃目标摘要。",
        input_schema: Schema.object(
          { "goal_id" => Schema.string("目标编号，例如 G-20261210-AB12CD；留空则列出活跃目标") }
        )
      )

      def perform(args)
        goal_id = args["goal_id"].to_s.strip
        if goal_id.empty?
          goals = app.goals.list(status: "active")
          return { "ok" => true, "count" => goals.size, "goals" => goals, "note" => "传入 goal_id 查看单目标详情。" }
        end

        app.goals.status(goal_id).merge("ok" => true)
      end
    end
  end
end
