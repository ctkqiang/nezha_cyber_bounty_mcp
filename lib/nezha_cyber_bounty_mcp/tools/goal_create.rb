# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class GoalCreate < Base
      tool(
        name: "goal_create",
        description: "自动设定目标：把一句高层目标拆成可执行步骤（授权、登录态、技能计划、侦察、验证、报告、校验、提交、回执），持久化并返回进度。默认 bounty 模式。",
        input_schema: Schema.object(
          {
            "objective" => Schema.string("高层目标，例如「对 example.com 完成授权测试并提交补天」"),
            "platform" => Schema.string("目标平台标识（butian/cnvd/tencent 等）"),
            "asset" => Schema.string("资产或业务名称"),
            "target_url" => Schema.string("目标 URL/域名"),
            "mode" => Schema.string("目标模式", enum: %w[bounty report recon], default: "bounty")
          },
          required: %w[objective]
        )
      )

      def perform(args)
        objective = require_arg!(args, "objective")
        result = app.goals.create(
          objective: objective,
          platform: args["platform"],
          asset: args["asset"],
          target_url: args["target_url"],
          mode: args.fetch("mode", "bounty")
        )
        result.merge("ok" => true, "next_step" => "调用 goal_advance 自动推进；或 goal_loop 循环直到 done。")
      end
    end
  end
end
