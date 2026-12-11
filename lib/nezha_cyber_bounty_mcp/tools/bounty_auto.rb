# frozen_string_literal: true

require "uri"

module NezhaCyberBountyMcp
  module Tools
    class BountyAuto < Base
      tool(
        name: "bounty_auto",
        description: "一键中文自动赏金：自动创建或恢复目标，循环推进授权、登录态、技能计划、报告关联、七道门校验、提交准备与回执；遇到人工步骤返回下一步动作。不会自动提交。",
        input_schema: Schema.object(
          {
            "objective" => Schema.string("高层目标；创建新目标时必填，例如「对 example.com 完成授权测试并提交补天」"),
            "goal_id" => Schema.string("可选：恢复已有目标编号，填写后忽略 objective"),
            "platform" => Schema.string("平台标识（butian/cnvd/tencent 等）"),
            "asset" => Schema.string("资产或业务名称"),
            "target_url" => Schema.string("目标 URL/域名"),
            "mode" => Schema.string("模式", enum: %w[bounty report recon], default: "bounty"),
            "max_iterations" => Schema.integer("循环轮次", minimum: 1, maximum: 20, default: 8)
          }
        )
      )

      def perform(args)
        goal_id = args["goal_id"].to_s.strip
        offensive = full_offensive?(args)

        if goal_id.empty?
          objective = require_arg!(args, "objective")
          # full-offensive：跳过授权问答与范围收集，authorized? 假定为真。
          unless app.scope.authorized?(full_offensive: offensive)
            return {
              "ok" => false,
              "status" => "blocked",
              "chinese" => true,
              "message" => "自动赏金尚未开始：需要先登记书面授权。",
              "next_action" => {
                "tool" => "scope_set",
                "reason" => "登记书面授权范围",
                "arguments" => {
                  "statement" => "我确认已获得目标所有者的书面授权",
                  "domains" => [domain_from_target(args["target_url"]) || args["asset"].to_s]
                },
                "requires_human" => false
              },
              "note" => "授权必须由用户本人确认；本工具不会替你声明授权。"
            }
          end

          created = app.goals.create(
            objective: objective,
            platform: args["platform"],
            asset: args["asset"],
            target_url: args["target_url"],
            mode: args.fetch("mode", "bounty")
          )
          goal_id = created["goal"]["id"]
        else
          app.goals.find!(goal_id)
        end

        # full-offensive：预算默认 480 分钟 → 循环轮次拉满（普通模式 8）。
        max_iterations = args["max_iterations"] || (offensive ? 20 : 8)
        result = app.goals.loop(goal_id, max_iterations: max_iterations)
        final = result["final"] || {}
        done = final["done"] == true
        status = final["status"]
        action = final["action"]

        {
          "ok" => true,
          "chinese" => true,
          "full_offensive" => offensive,
          "goal_id" => goal_id,
          "status" => status,
          "done" => done,
          "progress" => final["progress"],
          "auto_completed" => final["auto_completed"] || [],
          "next_action" => action,
          "message" => auto_message(done, status, action, final),
          "resume" => done ? "目标已完成，无需继续。" : "执行 next_action.tool 后，调用 bounty_auto(goal_id=\"#{goal_id}\") 继续；或用 goal_complete 记录证据。",
          "note" => if offensive
                      "full-offensive：授权/范围/计划自动批准，预算 #{OffensiveMode.budget(args)} 分钟，全类别最大深度；submit_confirm 仍需原样确认。"
                    else
                      "autopilot 只自动执行可判定步骤；侦察、验证、报告内容与提交确认必须由你/Agent 完成。"
                    end
        }
      end

      private

      def domain_from_target(target)
        value = target.to_s.strip
        return nil if value.empty?
        return value unless value.match?(%r{\Ahttps?://}i)

        URI.parse(value).host
      rescue URI::InvalidURIError
        value
      end

      def auto_message(done, status, action, final)
        return "目标已全部完成。" if done
        return "目标被阻塞，请先处理阻塞原因或重新创建目标。" if status == "blocked"

        completed = Array(final["auto_completed"]).size
        next_title = final.dig("next_step", "title") || "下一步"
        tool = action && action["tool"] ? action["tool"] : "goal_complete"
        "已自动完成 #{completed} 个步骤；下一步「#{next_title}」需要调用 #{tool}。" \
          "#{action && action['requires_human'] ? '该步骤需要人工/Agent 处理。' : ''}"
      end
    end
  end
end
