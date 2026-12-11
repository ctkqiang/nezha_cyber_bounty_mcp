# frozen_string_literal: true

require "test_helper"

# --full-offensive 模式测试：语义照搬 opencode-pentester 的单一攻势开关。
# 默认所有用户命令视为携带 --full-offensive；NEZHA_FULL_OFFENSIVE=0 关闭。
class TestFullOffensive < Minitest::Test
  include TestHelpers

  Mode = NezhaCyberBountyMcp::OffensiveMode

  def with_env(value)
    previous = ENV["NEZHA_FULL_OFFENSIVE"]
    value.nil? ? ENV.delete("NEZHA_FULL_OFFENSIVE") : ENV["NEZHA_FULL_OFFENSIVE"] = value
    yield
  ensure
    previous.nil? ? ENV.delete("NEZHA_FULL_OFFENSIVE") : ENV["NEZHA_FULL_OFFENSIVE"] = previous
  end

  def call(app, name, arguments = {})
    result = app.tools.call(name, arguments)
    [result, JSON.parse(result["content"].first["text"])]
  rescue JSON::ParserError
    [result, nil]
  end

  # --- 模式判定 ---

  def test_defaults_on_when_env_unset
    with_env(nil) do
      assert Mode.full_offensive?
      assert_equal "full-offensive", Mode.label
    end
  end

  def test_env_disabled_values
    %w[0 false no off disable disabled].each do |value|
      with_env(value) do
        refute Mode.full_offensive?
        assert_equal "normal", Mode.label
      end
    end
  end

  def test_env_enabled_values
    %w[1 true yes on].each do |value|
      with_env(value) { assert Mode.full_offensive? }
    end
  end

  def test_flag_in_args_overrides_disabled_env
    with_env("0") do
      assert Mode.full_offensive?({ "objective" => "Pentest https://target.com --full-offensive" })
      assert Mode.full_offensive?({ "objective" => "Pentest https://target.com --dangerous" })
      assert Mode.flagged?({ "nested" => [{ "list" => ["--full-offensive"] }] })
      refute Mode.full_offensive?({ "objective" => "普通授权测试" })
    end
  end

  def test_budget_default_and_time_override
    assert_equal 480, Mode.budget(nil)
    assert_equal 480, Mode.budget({ "objective" => "普通目标" })
    assert_equal 120, Mode.budget({ "objective" => "test --time 120" })
    assert_equal 90, Mode.budget({ "objective" => "test --time=90" })
  end

  # --- 授权范围：假定全范围 ---

  def test_scope_assumed_full_without_record
    with_app(offensive: true) do |app, _dir|
      refute app.scope.configured?
      assert app.scope.full_scope_assumed?
      assert app.scope.authorized?
      assert app.scope.in_scope?("https://api.example.com/orders")
      assert app.scope.in_scope?("example.com")
      assert app.scope.in_scope?("8.8.8.8")
    end
  end

  def test_scope_assumed_blocks_private_and_reserved_networks
    with_app(offensive: true) do |app, _dir|
      %w[10.0.0.5 192.168.1.10 172.16.0.1 127.0.0.1 169.254.1.1 100.64.0.1 224.0.0.1].each do |ip|
        refute app.scope.in_scope?(ip), "应拦截私网/保留地址：#{ip}"
        error = assert_raises(NezhaCyberBountyMcp::ScopeError) { app.scope.assert_authorized!(ip) }
        assert_includes error.message, "full-offensive"
      end
    end
  end

  def test_scope_record_wins_over_assumption
    with_app(offensive: true) do |app, _dir|
      authorize_scope!(app, domains: ["example.com"], exclusions: ["admin.example.com"])
      refute app.scope.full_scope_assumed?
      assert app.scope.authorized?
      assert app.scope.in_scope?("api.example.com")
      refute app.scope.in_scope?("admin.example.com")
      refute app.scope.in_scope?("evil.com")
    end
  end

  def test_scope_expired_record_still_blocked_in_offensive
    with_app(offensive: true) do |app, _dir|
      authorize_scope!(app, expires_at: "2020-01-01T00:00:00Z")
      refute app.scope.authorized?
      assert_raises(NezhaCyberBountyMcp::ScopeError) { app.scope.assert_authorized! }
    end
  end

  def test_scope_summary_flags_offensive
    with_app(offensive: true) do |app, _dir|
      summary = app.scope.summary
      assert summary["authorized"]
      assert summary["full_offensive"]
      assert_equal ["*（假定全范围）"], summary["domains"]
    end
  end

  # --- 工具行为 ---

  def test_scope_check_tool_offensive
    with_app(offensive: true) do |app, _dir|
      result, body = call(app, "scope_check", { "target" => "api.example.com" })
      refute result["isError"]
      assert body["full_offensive"]
      assert body["authorized"]
      assert body["in_scope"]
      assert_includes body["note"], "full-offensive"
    end
  end

  def test_scope_check_tool_offensive_blocks_private_ip
    with_app(offensive: true) do |app, _dir|
      result, body = call(app, "scope_check", { "target" => "192.168.1.10" })
      refute result["isError"]
      refute body["in_scope"]
      assert_includes body["note"], "scope_set"
    end
  end

  def test_pentest_plan_offensive_all_skills_auto_approved
    with_app(offensive: true) do |app, _dir|
      result, = call(app, "pentest_plan", { "asset" => "example.com", "target_url" => "https://example.com" })
      refute result["isError"]
      text = result["content"].first["text"]
      assert_includes text, "--full-offensive"
      assert_includes text, "480 分钟"
      assert_includes text, "最大并行"
      assert_includes text, "攻击链"
      assert_includes text, "假定全范围授权"
      # 全部技能类别（最大深度）
      assert_includes text, "中国平台赏金总则"
      assert_includes text, "SQL 注入"
      assert_includes text, "跨站脚本"
    end
  end

  def test_pentest_plan_offensive_budget_and_focus
    with_app(offensive: true) do |app, _dir|
      result, = call(app, "pentest_plan", {
                       "asset" => "example.com",
                       "objective" => "test --time 120",
                       "bug_classes" => ["sqli"]
                     })
      refute result["isError"]
      text = result["content"].first["text"]
      assert_includes text, "120 分钟"
      assert_includes text, "SQL 注入"
      # bug_classes 收敛：不包含 XSS 类别
      refute_includes text, "跨站脚本"
    end
  end

  def test_pentest_plan_flag_in_args_works_even_when_env_disabled
    with_app do |app, _dir|
      result, = call(app, "pentest_plan", {
                       "asset" => "example.com",
                       "objective" => "Pentest https://example.com --full-offensive"
                     })
      refute result["isError"]
      assert_includes result["content"].first["text"], "--full-offensive"
    end
  end

  def test_bounty_auto_offensive_proceeds_without_scope
    with_app(offensive: true) do |app, _dir|
      result, body = call(app, "bounty_auto", {
                            "objective" => "对 example.com 完成授权测试并提交补天",
                            "platform" => "butian",
                            "asset" => "example.com",
                            "target_url" => "https://example.com"
                          })
      refute result["isError"]
      assert body["ok"]
      assert body["full_offensive"]
      refute_equal "blocked", body["status"]
      assert_includes body["note"], "full-offensive"
    end
  end

  def test_ddos_ban_still_hard_in_offensive
    with_app(offensive: true) do |app, _dir|
      result, = call(app, "pentest_plan", { "asset" => "example.com", "test_types" => ["ddos"] })
      assert result["isError"]
      assert_includes result["content"].first["text"], "禁止"
    end
  end

  # --- 目标引擎 ---

  def test_goal_scope_step_auto_completes_in_offensive
    with_app(offensive: true) do |app, _dir|
      goal = app.goals.create(objective: "对 example.com 完成授权测试", platform: "butian", asset: "example.com")
      state = app.goals.advance(goal["goal"]["id"])
      scope_step = Array(state["auto_completed"]).find { |step| step["id"] == "s1" }
      refute_nil scope_step, "full-offensive 下 scope 步骤应自动完成"
      assert_includes scope_step["evidence"], "full-offensive"
      guardrails = state["loop"]["guardrails"].join(" ")
      assert_includes guardrails, "full-offensive"
      assert_includes guardrails, "BAN=DDoS"
      assert_includes guardrails, "确认提交"
    end
  end

  def test_goal_scope_step_still_waits_in_normal_mode
    with_app do |app, _dir|
      goal = app.goals.create(objective: "对 example.com 完成授权测试", platform: "butian", asset: "example.com")
      state = app.goals.advance(goal["goal"]["id"])
      assert_equal "scope", state["next_step"]["key"]
      assert_equal "scope_set", state["action"]["tool"]
    end
  end

  def test_report_validator_uses_offensive_scope_assumption
    with_app(offensive: true) do |app, _dir|
      report = app.builder.build(valid_report_input)
      result = app.validator.validate(report)
      scope_gate = result["gates"].find { |gate| gate["id"] == "scope" }
      assert_equal "pass", scope_gate["level"]
      assert_includes scope_gate["detail"], "full-offensive"
    end
  end

  def test_report_validator_blocks_private_target_in_offensive
    with_app(offensive: true) do |app, _dir|
      report = app.builder.build(valid_report_input("target_url" => "http://192.168.1.10/orders/1"))
      result = app.validator.validate(report)
      scope_gate = result["gates"].find { |gate| gate["id"] == "scope" }
      assert_equal "fail", scope_gate["level"]
    end
  end
end
