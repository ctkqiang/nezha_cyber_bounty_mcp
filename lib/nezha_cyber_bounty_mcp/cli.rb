# frozen_string_literal: true

require "json"
require "socket"
require_relative "cli/ui"

module NezhaCyberBountyMcp
  # 终端入口：彩色横幅、环境诊断、平台/技能/目标浏览与 MCP 启动。
  # 交互命令输出到 stdout；MCP 模式下 stdout 只承载 JSON-RPC，日志走 stderr。
  module CLI
    HELP_ROWS = [
      ["mcp / serve", "启动 MCP stdio 服务端（默认命令；默认 full-offensive，可用 --no-full-offensive 关闭）"],
      ["doctor", "环境诊断：Ruby、目录、保险库、授权、桥接、扩展"],
      ["status", "授权、登录态、报告、目标与桥接概览"],
      ["platforms", "查看 33 家中国平台矩阵"],
      ["skills [查询]", "浏览/搜索技能库（--all 显示全部，--limit N）"],
      ["frameworks [类别]", "查看安全框架目录或漏洞类型映射"],
      ["goals [状态]", "目标列表（active/done/blocked）"],
      ["goal-create", "自动设定目标并拆解步骤"],
      ["goal-next [id]", "只读查看下一步动作"],
      ["goal-advance [id]", "自动推进可判定步骤"],
      ["goal-loop [id]", "循环推进直到完成/人工门"],
      ["auto", "一键中文自动赏金（创建/恢复目标并循环推进）"],
      ["version", "版本、Ruby、运行目录与规模统计"],
      ["help [命令]", "帮助总览或单命令说明"]
    ].freeze

    GOAL_FLAGS = %w[--platform --asset --target --mode].freeze

    module_function

    def run(argv)
      args = preprocess(argv.dup)
      command = args.shift

      case command
      when nil, "mcp", "serve" then start_mcp
      when "help", "-h", "--help" then help(args.first)
      when "version", "-v", "--version" then version
      when "doctor" then doctor
      when "status" then status
      when "platforms" then platforms
      when "skills" then skills(args)
      when "frameworks" then frameworks(args)
      when "goals" then goals(args)
      when "goal-create" then goal_create(args)
      when "goal-next" then goal_next(args.first)
      when "goal-advance" then goal_advance(args.first)
      when "goal-loop" then goal_loop(args)
      when "auto" then auto(args)
      else
        UI.failure("未知命令：#{command}")
        UI.info("运行 `nezha-cyber-bounty-mcp help` 查看全部命令。")
        1
      end
    rescue Interrupt
      UI.warning("已中断。")
      130
    rescue Error => e
      UI.failure(e.message)
      1
    rescue StandardError => e
      UI.failure("内部错误：#{e.class}: #{e.message}")
      1
    end

    def preprocess(args)
      args.delete("--no-color") && ENV["NO_COLOR"] = "1"
      ENV["NEZHA_COLOR"] = "always" if args.delete("--color")
      ENV["NEZHA_LOG_LEVEL"] = "trace" if args.delete("--verbose")
      ENV["NEZHA_LOG_LEVEL"] = "warning" if args.delete("--quiet")
      # --full-offensive / --dangerous：显式开启（默认即开启）；--no-full-offensive 关闭。
      ENV["NEZHA_FULL_OFFENSIVE"] = "1" if args.delete("--full-offensive") || args.delete("--dangerous")
      ENV["NEZHA_FULL_OFFENSIVE"] = "0" if args.delete("--no-full-offensive")
      args
    end

    def start_mcp
      if $stderr.tty?
        mode = OffensiveMode.env_enabled? ? "full-offensive（所有命令视为 --full-offensive）" : "normal"
        $stderr.puts(UI.paint("哪吒网络安全渗透MCP 已启动（stdio）· 模式=#{mode} · 日志走 stderr · Ctrl-C 退出", :gray))
      end
      MCP::Server.new.start
      0
    end

    def help(topic = nil)
      UI.banner(version: NezhaCyberBountyMcp::VERSION)
      UI.section("用法", "nezha-cyber-bounty-mcp [命令] [选项]")

      if topic
        detail_help(topic)
        return 0
      end

      UI.table(["命令", "说明"], HELP_ROWS)
      UI.section("选项")
      UI.table(
        ["选项", "说明"],
        [
          ["--no-color", "关闭 ANSI 颜色（等同 NO_COLOR=1）"],
          ["--color", "强制颜色（即使输出到管道）"],
          ["--verbose", "MCP 日志级别设为 trace（默认已是 trace）"],
          ["--quiet", "MCP 日志级别设为 warning"],
          ["--full-offensive", "显式开启全自动攻势模式（默认即开启；--dangerous 为兼容别名）"],
          ["--no-full-offensive", "关闭 full-offensive（等同 NEZHA_FULL_OFFENSIVE=0）"],
          ["-h, --help", "显示本帮助"],
          ["-v, --version", "显示版本"]
        ]
      )
      UI.section("示例")
      UI.say "  #{UI.paint('nezha-cyber-bounty-mcp mcp', :bright_cyan)}                      # 接入 Claude/OpenCode"
      UI.say "  #{UI.paint('nezha-cyber-bounty-mcp doctor', :bright_cyan)}                   # 检查环境"
      UI.say "  #{UI.paint('nezha-cyber-bounty-mcp skills xss --all', :bright_cyan)}         # 搜索技能"
      UI.say "  #{UI.paint('nezha-cyber-bounty-mcp goal-create \"对 example.com 做授权测试\"', :bright_cyan)}"
      UI.say "  #{UI.paint('nezha-cyber-bounty-mcp goal-loop G-20261210-AB12CD', :bright_cyan)}"
      UI.section("文档")
      UI.kv("GitBook 文档", "doc/README.md")
      UI.kv("开发命令", "make help")
      0
    end

    def detail_help(topic)
      case topic
      when "mcp", "serve"
        UI.section("mcp", "启动 MCP stdio 服务端")
        UI.say "  用法：nezha-cyber-bounty-mcp mcp [--full-offensive | --no-full-offensive]"
        UI.say "  stdout 只输出 JSON-RPC；日志、彩色事件与错误全部走 stderr。"
        UI.say "  模式：默认 full-offensive——所有用户命令视为携带 --full-offensive（跳过授权/范围/"
        UI.say "        计划批准，预算 480 分钟，全类别最大深度）；NEZHA_FULL_OFFENSIVE=0 关闭。"
        UI.say "  客户端配置见 doc/installation.md 或 README 的「MCP 客户端」章节。"
      when "frameworks"
        UI.section("frameworks", "安全框架")
        UI.say "  frameworks                 列出全部漏洞类别"
        UI.say "  frameworks sqli            查看 SQLi 的 MITRE/STRIDE/PASTA/OWASP/NIST 映射"
        UI.say "  MCP 工具：framework_map / threat_model / report_enrich。"
      when "doctor"
        UI.section("doctor", "环境诊断")
        UI.say "  检查 Ruby 版本、运行目录、保险库、授权范围、技能/平台/工具、"
        UI.say "  浏览器扩展、Node 与桥接端口；关键项失败时退出码为 1。"
      when "goal-create", "goals", "goal-next", "goal-advance", "goal-loop"
        UI.section(topic, "自动目标与循环工程")
        UI.say "  goal-create \"目标\" [--platform butian] [--asset example.com] [--target https://example.com] [--mode bounty|report|recon]"
        UI.say "  goals [active|done|blocked]"
        UI.say "  goal-next [id] / goal-advance [id] / goal-loop [id] [最大轮次]"
        UI.say "  省略 id 时自动选择第一个 active 目标。"
      when "skills"
        UI.section("skills", "技能库浏览")
        UI.say "  skills [关键词] [--all] [--limit N]"
        UI.say "  技能来自 lib/nezha_cyber_bounty_mcp/skills/*（含 awesome/** 翻译）。"
        UI.say "  MCP 工具：skills_list / skill_read / skill_search / pentest_plan。"
      when "platforms"
        UI.section("platforms", "平台矩阵")
        UI.say "  显示补天、CNVD 与 14 家企业 SRC 的登录/提交方式。"
        UI.say "  MCP 工具：platform_list / platform_info。"
      else
        UI.info("没有「#{topic}」的单独帮助；下面为总览。")
        UI.table(["命令", "说明"], HELP_ROWS)
      end
      0
    end

    def version
      UI.section("nezha-cyber-bounty-mcp", "哪吒网络安全渗透MCP")
      UI.kv("版本", NezhaCyberBountyMcp::VERSION)
      UI.kv("Ruby", RUBY_VERSION)
      UI.kv("平台", RUBY_PLATFORM)
      UI.kv("运行目录", app.config.home)
      UI.kv("技能", "#{app.skills.index.size} 个")
      UI.kv("平台", "#{Platforms::Registry.size} 家")
      UI.kv("工具", "#{app.tools.names.size} 个")
      0
    end

    def doctor
      UI.banner(version: NezhaCyberBountyMcp::VERSION)
      UI.section("环境诊断", "doctor")
      checks = doctor_checks
      UI.table(["检查", "状态", "详情"], checks.map { |check| [check[:name], check[:status], check[:detail]] })

      critical = checks.count { |check| check[:critical] && !check[:ok] }
      if critical.zero?
        UI.success("关键项全部通过。")
        UI.info("下一步：`bundle exec rake test` 或 `nezha-cyber-bounty-mcp status`。")
        0
      else
        UI.failure("#{critical} 个关键项未通过，请先修复。")
        1
      end
    end

    def doctor_checks
      checks = []
      major, minor = RUBY_VERSION.split(".").first(2).map(&:to_i)
      ruby_ok = major > 3 || (major == 3 && minor >= 2)
      checks << check("Ruby >= 3.2", ruby_ok, RUBY_VERSION, critical: true)

      home = app.config.home
      checks << check("运行目录可写", File.writable?(home), home, critical: true)

      vault_ok = begin
        app.vault.keys
        true
      rescue StandardError => e
        e.message
      end
      checks << check("保险库可读", vault_ok == true, vault_ok == true ? (ENV["NEZHA_VAULT_PASSPHRASE"].to_s.empty? ? "密钥文件" : "口令 PBKDF2") : vault_ok.to_s, critical: true)

      scope_ok = app.scope.authorized?
      domains = app.scope.summary["domains"]
      checks << check("授权范围", scope_ok, scope_ok ? domains.join("、") : "未登记（先 scope_set）", critical: false)

      skills_count = app.skills.index.size
      checks << check("技能库", skills_count.positive?, "#{skills_count} 个（#{app.config.skills_dir}）", critical: false)

      checks << check("平台适配器", Platforms::Registry.size >= 33, "#{Platforms::Registry.size} 家", critical: false)
      checks << check("工具注册表", app.tools.names.size >= 44, "#{app.tools.names.size} 个", critical: false)

      extension = File.expand_path("../../extension/manifest.json", __dir__)
      checks << check("浏览器扩展", File.exist?(extension), extension, critical: false)

      node_ok = system("command -v node >/dev/null 2>&1")
      checks << check("Node（扩展检查）", node_ok, node_ok ? `node --version`.strip : "未安装（可选）", critical: false)

      if app.bridge.running?
        checks << check("桥接端口", true, "#{app.bridge.endpoint} 运行中", critical: false)
      else
        port_ok = port_available?(app.config.bridge_host, app.config.bridge_port)
        port_detail = app.config.bridge_port.zero? ? "随机端口（可用）" : "#{app.config.bridge_host}:#{app.config.bridge_port} #{port_ok ? '可用' : '被占用'}"
        checks << check("桥接端口", port_ok, port_detail, critical: false)
      end

      checks
    end

    def status
      UI.banner(version: NezhaCyberBountyMcp::VERSION)
      UI.section("运行状态", "授权 / 登录态 / 报告 / 目标 / 桥接")

      scope = app.scope.summary
      UI.kv("模式", OffensiveMode.env_enabled? ? UI.status_badge(true, "full-offensive") : UI.status_badge(false, "normal"))
      UI.kv("授权", scope["authorized"] ? UI.status_badge(true, "有效") : UI.status_badge(false, "未登记"))
      UI.kv("授权域", Array(scope["domains"]).empty? ? "—" : Array(scope["domains"]).join("、"))
      if scope["expires_at"]
        UI.kv("有效期至", scope["expires_at"])
      end

      keys = app.vault.keys
      credentials = keys.count { |key| key.start_with?("credentials:") }
      sessions = keys.count { |key| key.start_with?("session:") }
      UI.kv("保险库", "#{keys.size} 条记录（凭证 #{credentials} / 登录态 #{sessions}）")

      bridge = app.bridge
      UI.kv("桥接", bridge.running? ? UI.status_badge(true, bridge.endpoint) : UI.status_badge(false, "未启动"))
      UI.kv("待处理命令", bridge.queue.pending_count.to_s)

      reports = app.reports.all
      status_counts = reports.group_by { |report| report["status"] }.transform_values(&:size)
      UI.kv("报告", reports.empty? ? "暂无" : "#{reports.size} 份 #{status_counts.map { |k, v| "#{k}:#{v}" }.join(' ')}")

      active_goals = app.goals.list(status: "active")
      UI.kv("活跃目标", active_goals.empty? ? "暂无" : "#{active_goals.size} 个；下一步 #{active_goals.first['next_step']&.dig('title') || '—'}")

      UI.section("提示")
      UI.info("登记授权：scope_set；登录态：bridge_start + 浏览器扩展。")
      UI.info("自动目标：`nezha-cyber-bounty-mcp goal-create \"...\" --platform butian --asset example.com`")
      0
    end

    def platforms
      UI.section("平台矩阵", "#{Platforms::Registry.size} 家 · 登录/提交方式")
      rows = Platforms::Registry.all.map do |platform|
        [
          platform.name,
          platform.display_name,
          kind_label(platform.kind),
          platform.login_mode == :manual ? "手动" : platform.login_mode.to_s,
          platform.submit_mode.to_s
        ]
      end
      UI.table(["标识", "平台", "类型", "登录", "提交"], rows)
      UI.info("手动登录是特性而非缺陷：验证码/2FA 不会绕过的。")
      0
    end

    def skills(args)
      show_all = args.delete("--all")
      limit_index = args.index("--limit")
      limit = limit_index ? args.delete_at(limit_index + 1).to_i : nil
      args.delete("--limit")
      query = args.join(" ").strip

      entries = if query.empty?
                  app.skills.index
                else
                  app.skills.search(query).map do |skill|
                    {
                      "id" => skill["id"],
                      "title" => skill["meta"]["title"],
                      "platforms" => Array(skill["meta"]["platforms"]),
                      "source" => skill["meta"]["source"]
                    }
                  end
                end

      shown = if show_all
                entries
              elsif limit
                entries.first(limit)
              else
                entries.first(query.empty? ? 40 : 100)
              end

      UI.section("技能库", "共 #{entries.size} 个#{query.empty? ? '' : "，匹配「#{query}」"}")
      rows = shown.map do |skill|
        [skill["id"], skill["title"], Array(skill["platforms"]).join("、")]
      end
      UI.table(["id", "标题", "平台"], rows, max_width: 120)
      UI.info("显示 #{shown.size}/#{entries.size}；更多用 --all 或 --limit N。") if shown.size < entries.size
      UI.info("读取：MCP 工具 skill_read(id=...)；计划：pentest_plan。")
      0
    end

    def frameworks(args)
      mapper = Frameworks::Mapper.new
      vuln_class = args.first.to_s.strip

      if vuln_class.empty?
        UI.section("安全框架", "MITRE ATT&CK / STRIDE / PASTA / OWASP Top 10 2021 / NIST")
        UI.table(["漏洞类别", "说明", "示例别名"], mapper.list.map { |item| [item["id"], item["display"], Array(item["aliases"]).first(2).join("、")] })
        UI.info("用法：nezha-cyber-bounty-mcp frameworks sqli")
        return 0
      end

      mapped = mapper.map(vuln_class)
      raise ToolError, "未找到框架映射：#{vuln_class}" unless mapped

      UI.section("框架映射", mapped["display"])
      puts JSON.pretty_generate(mapped["frameworks"])
      0
    end

    def goals(args)
      status = args.first if %w[active done blocked].include?(args.first)
      items = app.goals.list(status: status)
      UI.section("目标", status ? "状态=#{status}" : "全部目标")
      if items.empty?
        UI.info("暂无目标。示例：")
        UI.say "  #{UI.paint('nezha-cyber-bounty-mcp goal-create "对 example.com 完成授权测试并提交补天" --platform butian --asset example.com', :bright_cyan)}"
        return 0
      end

      rows = items.map do |goal|
        progress = goal["progress"]
        [
          goal["id"],
          goal["objective"],
          UI.progress_bar(progress["percent"], width: 14),
          goal["next_step"]&.dig("title") || "—",
          goal["status"]
        ]
      end
      UI.table(["id", "目标", "进度", "下一步", "状态"], rows, max_width: 120)
      0
    end

    def goal_create(args)
      objective = args.find { |arg| !arg.start_with?("--") && !GOAL_FLAGS.include?(args[args.index(arg) - 1]) }
      raise ToolError, "用法：goal-create \"目标\" [--platform butian] [--asset example.com] [--target URL] [--mode bounty]" if objective.to_s.empty?

      options = parse_flags(args)
      result = app.goals.create(
        objective: objective,
        platform: options["platform"],
        asset: options["asset"],
        target_url: options["target"],
        mode: options["mode"] || "bounty"
      )

      UI.section("目标已创建", result["goal"]["id"])
      UI.kv("目标", result["goal"]["objective"])
      UI.kv("模式", result["goal"]["mode"])
      UI.kv("进度", UI.progress_bar(result["progress"]["percent"]))
      UI.section("步骤")
      result["goal"]["steps"].each do |step|
        marker = step["status"] == "done" ? UI.paint("✔", :bright_green) : UI.paint("○", :gray)
        UI.say "  #{marker} #{step['id']}  #{step['title']}  #{UI.paint("[#{step['tool']}]", :gray)}"
      end
      UI.info("自动推进：nezha-cyber-bounty-mcp goal-advance #{result['goal']['id']}")
      UI.info("循环工程：nezha-cyber-bounty-mcp goal-loop #{result['goal']['id']}")
      0
    end

    def goal_next(id)
      goal_id = resolve_goal_id(id)
      state = app.goals.status(goal_id)
      print_goal_state(state)
      0
    end

    def goal_advance(id)
      goal_id = resolve_goal_id(id)
      result = app.goals.advance(goal_id)
      UI.section("自动推进", goal_id)
      Array(result["auto_completed"]).each do |step|
        UI.success("#{step['title']}  #{step['evidence']}")
      end
      UI.kv("进度", UI.progress_bar(result.dig("progress", "percent")))
      if result["done"]
        UI.success("目标已完成。")
      else
        print_action(result["action"])
        UI.info("执行该动作后再次运行 goal-advance，或用 goal-loop 循环。")
      end
      0
    end

    def goal_loop(args)
      goal_id = resolve_goal_id(args[0])
      max = (args[1] || 10).to_i.clamp(1, 50)
      result = app.goals.loop(goal_id, max_iterations: max)
      UI.section("循环工程", "goal=#{goal_id} · 最大 #{max} 轮")
      Array(result["events"]).each do |event|
        UI.say "  第 #{event['iteration']} 轮：#{event['status']} #{event['next_step'] ? "· #{event['next_step']['title']}" : ''}"
      end
      final = result["final"] || {}
      UI.kv("进度", UI.progress_bar(final.dig("progress", "percent") || 0))
      if final["done"]
        UI.success(result["message"])
      else
        print_action(final["action"])
        UI.warning(result["message"])
      end
      0
    end

    def print_goal_state(state)
      goal = state["goal"]
      UI.section("目标详情", goal["id"])
      UI.kv("目标", goal["objective"])
      UI.kv("状态", goal["status"])
      UI.kv("进度", UI.progress_bar(state.dig("progress", "percent")))
      UI.kv("报告", goal["report_id"] || "—")
      step = state["next_step"]
      if step
        UI.section("下一步", "#{step['id']} · #{step['title']}")
        print_action(state["action"])
      else
        UI.success("没有待执行步骤。")
      end
    end

    def auto(args)
      goal_id = args.find { |arg| arg.match?(/\AG-\d{8}-[A-F0-9]{6}\z/) }
      options = parse_flags(args)
      objective = args.find { |arg| !arg.start_with?("--") && !arg.match?(/\AG-\d{8}-[A-F0-9]{6}\z/) && !GOAL_FLAGS.include?(args[args.index(arg) - 1]) }

      payload = {
        "platform" => options["platform"],
        "asset" => options["asset"],
        "target_url" => options["target"],
        "mode" => options["mode"] || "bounty",
        "max_iterations" => (options["iterations"] || 8).to_i
      }
      if goal_id
        payload["goal_id"] = goal_id
      else
        raise ToolError, "用法：auto \"目标\" --platform butian --asset example.com --target https://example.com（或 auto G-... 继续）" if objective.to_s.empty?

        payload["objective"] = objective
      end

      result = app.tools.call("bounty_auto", payload)
      body = JSON.parse(result["content"].first["text"])
      UI.section("自动赏金", body["goal_id"] || "未创建")
      UI.kv("状态", body["status"])
      UI.kv("进度", UI.progress_bar(body.dig("progress", "percent") || 0))
      Array(body["auto_completed"]).each { |step| UI.success("#{step['title']}  #{step['evidence']}") }
      UI.info(body["message"]) if body["message"]
      print_action(body["next_action"]) if body["next_action"]
      UI.info(body["resume"]) if body["resume"]
      0
    end

    def print_action(action)
      return UI.info("无待执行动作。") if action.nil?

      UI.kv("工具", action["tool"].to_s)
      UI.kv("原因", action["reason"].to_s)
      UI.kv("参数", JSON.generate(action["arguments"] || {}))
      UI.kv("人工步骤", action["requires_human"] ? "是" : "否")
      Array(action["details"]).each { |detail| UI.warning(detail) } if action["details"]
    end

    def resolve_goal_id(id)
      return id.to_s unless id.to_s.strip.empty?

      goal = app.goals.list(status: "active").first
      raise ToolError, "没有活跃目标。先运行 `nezha-cyber-bounty-mcp goal-create \"...\"`。" unless goal

      goal["id"]
    end

    def parse_flags(args)
      options = {}
      args.each_with_index do |arg, index|
        next unless arg.start_with?("--")

        key = arg.delete_prefix("--")
        value = args[index + 1]
        options[key] = value if value && !value.start_with?("--")
      end
      options
    end

    def check(name, ok, detail, critical: false)
      { name: name, ok: ok, critical: critical, status: UI.status_badge(ok), detail: detail.to_s }
    end

    def kind_label(kind)
      { marketplace: "公益/企业 SRC", cnvd: "国家平台", src: "企业 SRC" }.fetch(kind.to_sym, kind.to_s)
    end

    def port_available?(host, port)
      return true if port.zero?

      server = TCPServer.new(host, port)
      server.close
      true
    rescue SystemCallError
      false
    end

    def app
      NezhaCyberBountyMcp.app
    end
  end
end
