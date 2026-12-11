# frozen_string_literal: true

require "json"
require "securerandom"
require "time"
require "fileutils"

module NezhaCyberBountyMcp
  module Goals
    # 目标引擎：把一句高层目标自动拆成可执行步骤，持久化到 goals.json，
    # 并对可判定的步骤自动推进；需要人/Agent 的步骤返回明确的下一步动作。
    #
    # 说明：MCP 服务端不能自己调用 LLM 或浏览器，所以“循环”由调用方
    # （Claude/OpenCode/自建 Agent）根据 goal_loop 的返回反复执行，直到
    # status=done。所有自动推进都只做只读检查或本地校验，不会自动提交。
    class Engine
      VERSION = 1
      MAX_AUTO_STEPS = 12

      STEP_TEMPLATES = {
        "bounty" => [
          { "key" => "scope", "title" => "登记书面授权范围", "tool" => "scope_set", "auto" => "scope" },
          { "key" => "session", "title" => "手动登录并同步平台登录态", "tool" => "bridge_start", "auto" => "session" },
          { "key" => "plan", "title" => "读取技能库并生成测试计划", "tool" => "pentest_plan", "auto" => "plan" },
          { "key" => "recon", "title" => "资产侦察与攻击面梳理", "tool" => "skill_read", "auto" => nil },
          { "key" => "verify", "title" => "最小化漏洞验证与证据固定", "tool" => "guard_check", "auto" => nil },
          { "key" => "draft", "title" => "起草中文漏洞报告", "tool" => "report_draft", "auto" => "draft" },
          { "key" => "validate", "title" => "执行七道门校验", "tool" => "report_validate", "auto" => "validate" },
          { "key" => "prepare", "title" => "生成平台提交包", "tool" => "submit_prepare", "auto" => "prepare" },
          { "key" => "submit", "title" => "用户确认并提交", "tool" => "submit_confirm", "auto" => nil, "human" => true },
          { "key" => "receipt", "title" => "回执归档与目标收尾", "tool" => "submit_status", "auto" => "receipt" }
        ],
        "report" => [
          { "key" => "scope", "title" => "登记书面授权范围", "tool" => "scope_set", "auto" => "scope" },
          { "key" => "draft", "title" => "起草中文漏洞报告", "tool" => "report_draft", "auto" => "draft" },
          { "key" => "validate", "title" => "执行七道门校验", "tool" => "report_validate", "auto" => "validate" },
          { "key" => "prepare", "title" => "生成平台提交包", "tool" => "submit_prepare", "auto" => "prepare" },
          { "key" => "submit", "title" => "用户确认并提交", "tool" => "submit_confirm", "auto" => nil, "human" => true },
          { "key" => "receipt", "title" => "回执归档", "tool" => "submit_status", "auto" => "receipt" }
        ],
        "recon" => [
          { "key" => "scope", "title" => "登记书面授权范围", "tool" => "scope_set", "auto" => "scope" },
          { "key" => "plan", "title" => "读取技能库并生成测试计划", "tool" => "pentest_plan", "auto" => "plan" },
          { "key" => "recon", "title" => "资产侦察与攻击面梳理", "tool" => "skill_read", "auto" => nil }
        ]
      }.freeze

      MODES = STEP_TEMPLATES.keys.freeze

      attr_reader :config, :app

      def initialize(config:, app:)
        @config = config
        @app = app
        @path = config.path("goals.json")
        @lock_path = config.path("goals.lock")
      end

      def create(objective:, platform: nil, asset: nil, target_url: nil, mode: "bounty")
        raise ToolError, "objective 不能为空" if objective.to_s.strip.empty?
        raise ToolError, "未知目标模式：#{mode}，可选：#{MODES.join('/')}" unless MODES.include?(mode.to_s)

        platform_obj = platform.to_s.empty? ? nil : Platforms::Registry.find!(platform)
        steps = STEP_TEMPLATES.fetch(mode.to_s).each_with_index.map do |template, index|
          template.merge(
            "id" => "s#{index + 1}",
            "status" => "pending",
            "evidence" => nil,
            "started_at" => nil,
            "completed_at" => nil
          )
        end
        goal = {
          "id" => generate_id,
          "objective" => objective.to_s.strip,
          "mode" => mode.to_s,
          "platform" => platform_obj&.name,
          "asset" => asset.to_s.strip.empty? ? nil : asset.to_s.strip,
          "target_url" => target_url.to_s.strip.empty? ? nil : target_url.to_s.strip,
          "report_id" => nil,
          "status" => "active",
          "steps" => steps,
          "created_at" => now,
          "updated_at" => now
        }
        mutate { |data| data["goals"] << goal }
        status(goal["id"])
      end

      def list(status: nil)
        goals = load_all["goals"]
        goals = goals.select { |goal| goal["status"] == status.to_s } if status && !status.to_s.empty?
        goals.map { |goal| summary(goal) }
      end

      def find!(id)
        goal = load_all["goals"].find { |item| item["id"] == id.to_s }
        raise ToolError, "目标不存在：#{id}" unless goal

        goal
      end

      def status(id)
        goal = find!(id)
        next_step = next_step(goal)
        {
          "goal" => goal,
          "progress" => progress(goal),
          "next_step" => next_step,
          "action" => next_step ? action_for(goal, next_step) : nil,
          "done" => goal["status"] == "done",
          "loop" => loop_instruction(goal)
        }
      end

      def summary(goal)
        {
          "id" => goal["id"],
          "objective" => goal["objective"],
          "mode" => goal["mode"],
          "platform" => goal["platform"],
          "asset" => goal["asset"],
          "status" => goal["status"],
          "progress" => progress(goal),
          "next_step" => next_step(goal)&.slice("id", "key", "title", "tool", "status"),
          "updated_at" => goal["updated_at"]
        }
      end

      def complete(goal_id, step_id, evidence: nil)
        goal = find!(goal_id)
        step = goal["steps"].find { |item| item["id"] == step_id.to_s }
        raise ToolError, "步骤不存在：#{step_id}" unless step

        step["status"] = "done"
        step["evidence"] = evidence.to_s.strip.empty? ? step["evidence"] : evidence.to_s
        step["completed_at"] = now
        goal["status"] = "done" if goal["steps"].all? { |item| item["status"] == "done" }
        goal["updated_at"] = now
        replace(goal)
        status(goal["id"])
      end

      def block(goal_id, step_id, reason:)
        goal = find!(goal_id)
        step = goal["steps"].find { |item| item["id"] == step_id.to_s }
        raise ToolError, "步骤不存在：#{step_id}" unless step

        step["status"] = "blocked"
        step["evidence"] = reason.to_s
        goal["status"] = "blocked"
        goal["updated_at"] = now
        replace(goal)
        status(goal["id"])
      end

      def attach_report(goal_id, report_id)
        return true if goal_id.to_s.empty?

        goal = find!(goal_id)
        goal["report_id"] = report_id.to_s
        goal["updated_at"] = now
        replace(goal)
        true
      rescue ToolError
        false
      end

      # 自动推进：对可判定步骤执行检查并标记完成，遇到需要人/Agent 的步骤返回 waiting。
      def advance(goal_id)
        goal = find!(goal_id)
        if goal["status"] == "blocked"
          return {
            "goal_id" => goal["id"],
            "status" => "blocked",
            "auto_completed" => [],
            "next_step" => nil,
            "action" => nil,
            "progress" => progress(goal),
            "done" => false,
            "message" => "目标已被阻塞，请先处理阻塞原因或重新创建目标。",
            "loop" => loop_instruction(goal)
          }
        end

        auto_completed = []
        auto_steps = 0

        while auto_steps < MAX_AUTO_STEPS
          step = next_step(goal)
          break if step.nil?

          result = try_auto_complete(goal, step)
          if result[:completed]
            step["status"] = "done"
            step["evidence"] = result[:evidence] if result[:evidence]
            step["completed_at"] = now
            auto_completed << { "id" => step["id"], "title" => step["title"], "evidence" => step["evidence"] }
            auto_steps += 1
            goal["updated_at"] = now
            next
          end

          step["status"] = "in_progress" if step["status"] == "pending"
          step["started_at"] ||= now
          goal["updated_at"] = now
          replace(goal)
          return waiting_state(goal, step, result[:reason], result[:action], auto_completed)
        end

        goal["status"] = "done" if goal["steps"].all? { |item| item["status"] == "done" }
        goal["updated_at"] = now
        replace(goal)
        {
          "goal_id" => goal["id"],
          "status" => goal["status"],
          "auto_completed" => auto_completed,
          "next_step" => next_step(goal),
          "action" => nil,
          "progress" => progress(goal),
          "done" => goal["status"] == "done",
          "message" => goal["status"] == "done" ? "目标已全部完成。" : "达到自动推进上限，请人工检查。",
          "loop" => loop_instruction(goal)
        }
      end

      # 循环推进：反复 advance，直到 done、遇到人工步骤或达到迭代上限。
      def loop(goal_id, max_iterations: 10)
        iterations = 0
        events = []
        state = nil
        while iterations < [max_iterations.to_i, 1].max
          iterations += 1
          state = advance(goal_id)
          events << {
            "iteration" => iterations,
            "status" => state["status"],
            "auto_completed" => state["auto_completed"],
            "next_step" => state["next_step"]&.slice("id", "title"),
            "action" => state["action"]
          }
          break if state["done"] || state["status"] == "waiting"
        end

        {
          "goal_id" => goal_id,
          "iterations" => iterations,
          "events" => events,
          "final" => state,
          "should_continue" => !(state && state["done"]),
          "message" => if state && state["done"]
                         "目标已完成，循环结束。"
                       else
                         "循环在需要人工/Agent 的步骤暂停；执行 action 后调用 goal_complete 或再次 goal_loop。"
                       end
        }
      end

      def next_step(goal)
        goal["steps"].find { |step| %w[pending in_progress].include?(step["status"]) }
      end

      def progress(goal)
        total = goal["steps"].size
        done = goal["steps"].count { |step| step["status"] == "done" }
        percent = total.zero? ? 0 : ((done * 100.0) / total).round(0)
        { "done" => done, "total" => total, "percent" => percent }
      end

      private

      def try_auto_complete(goal, step)
        case step["auto"]
        when "scope"
          if app.scope.authorized?
            evidence = if app.scope.full_scope_assumed?
                         "full-offensive：假定全范围授权（未登记 scope 文件，私网/保留地址仍拦截）"
                       else
                         "授权有效：#{app.scope.summary['domains'].join('、')}"
                       end
            { completed: true, evidence: evidence }
          else
            { completed: false, reason: "尚未登记授权", action: action(step, "先登记书面授权范围", arguments: { "domains" => [goal["asset"] || "目标域名"] }, requires_human: false) }
          end
        when "session"
          platform = goal["platform"]
          key = platform ? "session:#{platform}" : nil
          if key && app.vault.exist?(key)
            { completed: true, evidence: "已导入 #{platform} 登录态" }
          else
            { completed: false, reason: "需在浏览器手动登录并同步登录态", action: action(step, "启动桥接并在浏览器同步 Cookie", arguments: { "platform" => platform }, requires_human: true) }
          end
        when "plan"
          sources = app.skills.playbook_sources(classes_from(goal), limit: 6)
          evidence = "已读取技能目录（#{app.skills.index.size} 个技能），关联：#{sources.map { |s| s['id'] }.join('、')}"
          { completed: true, evidence: evidence }
        when "draft"
          report = find_report(goal)
          if report
            goal["report_id"] = report["id"]
            { completed: true, evidence: "已关联报告 #{report['id']}" }
          else
            { completed: false, reason: "需要起草报告", action: action(step, "调用 report_draft 创建报告（可传 goal_id 自动关联）", arguments: draft_arguments(goal), requires_human: true) }
          end
        when "validate"
          report = goal_report(goal)
          unless report
            return { completed: false, reason: "尚未关联报告", action: action(step, "先起草报告", arguments: draft_arguments(goal), requires_human: true) }
          end
          result = app.validator.validate(report)
          if result["passed"]
            { completed: true, evidence: "七道门通过（#{result['gates'].count { |g| g['level'] == 'pass' }} 项通过）" }
          else
            failures = result["gates"].select { |gate| gate["level"] == "fail" }.map { |gate| "#{gate['name']}：#{gate['detail']}" }
            { completed: false, reason: "报告未通过校验", action: action(step, "修复未通过项后重新校验", arguments: { "report_id" => report["id"] }, details: failures, requires_human: true) }
          end
        when "prepare"
          report = goal_report(goal)
          if report && %w[prepared awaiting_manual submitted].include?(report["status"])
            { completed: true, evidence: "提交包已生成（状态 #{report['status']}）" }
          elsif report
            { completed: false, reason: "报告已校验，等待生成提交包", action: action(step, "调用 submit_prepare", arguments: { "report_id" => report["id"] }, requires_human: false) }
          else
            { completed: false, reason: "尚未关联报告", action: action(step, "先起草并校验报告", arguments: draft_arguments(goal), requires_human: true) }
          end
        when "receipt"
          report = goal_report(goal)
          if report && report["status"] == "submitted"
            { completed: true, evidence: "已收到提交回执：#{report.dig('submission', 'receipt')}" }
          elsif report
            { completed: false, reason: "等待平台/扩展回传提交回执", action: action(step, "在扩展回传回执后调用 submit_status", arguments: { "report_id" => report["id"] }, requires_human: true) }
          else
            { completed: false, reason: "尚未关联报告", action: action(step, "完成前序步骤", arguments: {}, requires_human: true) }
          end
        else
          { completed: false, reason: "该步骤需要人工或 Agent 执行", action: action(step, step["title"], requires_human: true) }
        end
      rescue StandardError => e
        { completed: false, reason: "自动检查失败：#{e.message}", action: action(step, "人工检查该步骤", requires_human: true) }
      end

      def waiting_state(goal, step, reason, action, auto_completed)
        replace(goal)
        {
          "goal_id" => goal["id"],
          "status" => "waiting",
          "auto_completed" => auto_completed,
          "next_step" => step,
          "action" => action || action_for(goal, step),
          "reason" => reason,
          "progress" => progress(goal),
          "done" => false,
          "message" => "目标未完成，循环在「#{step['title']}」等待执行。",
          "loop" => loop_instruction(goal)
        }
      end

      def action_for(goal, step)
        action(step, step["title"], requires_human: step["human"] == true || step["auto"].nil?)
      end

      def action(step, reason, arguments: {}, requires_human: true, details: nil)
        {
          "tool" => step["tool"],
          "reason" => reason,
          "arguments" => arguments,
          "requires_human" => requires_human,
          "details" => details
        }
      end

      def loop_instruction(goal)
        {
          "should_continue" => goal["status"] != "done" && goal["status"] != "blocked",
          "protocol" => "调用 goal_loop 自动推进；遇到 action 时执行建议工具；完成后 goal_complete；循环直到 done。",
          "guardrails" => if OffensiveMode.full_offensive?
                            [
                              "full-offensive：假定全范围授权；私网/保留地址仍需 scope_set 显式登记",
                              "BAN=DDoS：禁止压力测试/流量攻击",
                              "submit_confirm 必须由用户原样确认「确认提交」"
                            ]
                          else
                            [
                              "仅限书面授权范围",
                              "BAN=DDoS：禁止压力测试/流量攻击",
                              "submit_confirm 必须由用户原样确认「确认提交」"
                            ]
                          end
        }
      end

      def goal_report(goal)
        return nil if goal["report_id"].to_s.empty?
        return nil unless app.reports.exist?(goal["report_id"])

        app.reports.load(goal["report_id"])
      rescue ValidationError
        nil
      end

      def find_report(goal)
        return goal_report(goal) if goal["report_id"]

        candidates = app.reports.all.select { |report| report["platform"] == goal["platform"] }
        unless goal["asset"].to_s.empty?
          candidates = candidates.select do |report|
            report["asset"].to_s.include?(goal["asset"].to_s) ||
              report["target_url"].to_s.include?(goal["asset"].to_s) ||
              goal["asset"].to_s.include?(report["asset"].to_s)
          end
        end
        candidates.max_by { |report| report["updated_at"].to_s }
      end

      def draft_arguments(goal)
        {
          "platform" => goal["platform"],
          "asset" => goal["asset"],
          "target_url" => goal["target_url"],
          "goal_id" => goal["id"]
        }
      end

      def classes_from(goal)
        text = [goal["objective"], goal["asset"]].compact.join(" ").downcase
        %w[sqli xss ssrf idor csrf rce upload business-logic auth-bypass].select { |klass| text.include?(klass) }
      end

      def generate_id
        "G-#{Time.now.strftime('%Y%m%d')}-#{SecureRandom.hex(3).upcase}"
      end

      def now
        Time.now.utc.iso8601
      end

      def load_all
        return { "version" => VERSION, "goals" => [] } unless File.exist?(@path)

        parsed = JSON.parse(File.read(@path))
        parsed["goals"] = [] unless parsed["goals"].is_a?(Array)
        parsed
      rescue JSON::ParserError
        raise ToolError, "目标文件已损坏：#{@path}"
      end

      def mutate
        with_lock do
          data = load_all
          yield data
          persist(data)
        end
      end

      def replace(goal)
        mutate do |data|
          index = data["goals"].index { |item| item["id"] == goal["id"] }
          if index
            data["goals"][index] = goal
          else
            data["goals"] << goal
          end
        end
      end

      def persist(data)
        tmp = "#{@path}.tmp.#{Process.pid}"
        File.write(tmp, JSON.pretty_generate(data))
        File.chmod(0o600, tmp)
        File.rename(tmp, @path)
      ensure
        File.delete(tmp) if tmp && File.exist?(tmp)
      end

      def with_lock
        FileUtils.mkdir_p(File.dirname(@path), mode: 0o700)
        File.open(@lock_path, File::RDWR | File::CREAT, 0o600) do |lock|
          lock.flock(File::LOCK_EX)
          yield
        ensure
          lock&.flock(File::LOCK_UN)
        end
      end
    end
  end
end
