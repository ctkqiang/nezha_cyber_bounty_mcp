# frozen_string_literal: true

require "test_helper"

class TestCli < Minitest::Test
  include TestHelpers

  def capture
    previous = $stdout
    io = StringIO.new
    $stdout = io
    yield
    io.string
  ensure
    $stdout = previous
  end

  def with_cli_home
    Dir.mktmpdir("nezha-cli-test") do |dir|
      previous_home = ENV["NEZHA_HOME"]
      previous_port = ENV["NEZHA_BRIDGE_PORT"]
      previous_offensive = ENV["NEZHA_FULL_OFFENSIVE"]
      ENV["NEZHA_HOME"] = dir
      ENV["NEZHA_BRIDGE_PORT"] = "0"
      ENV["NEZHA_FULL_OFFENSIVE"] = "0"
      NezhaCyberBountyMcp.reset_app!
      yield dir
    ensure
      NezhaCyberBountyMcp.reset_app!
      ENV["NEZHA_HOME"] = previous_home
      ENV["NEZHA_BRIDGE_PORT"] = previous_port
      if previous_offensive.nil?
        ENV.delete("NEZHA_FULL_OFFENSIVE")
      else
        ENV["NEZHA_FULL_OFFENSIVE"] = previous_offensive
      end
    end
  end

  def test_ui_display_width_and_progress
    assert_equal 4, NezhaCyberBountyMcp::CLI::UI.display_width("中文")
    assert_equal 2, NezhaCyberBountyMcp::CLI::UI.display_width("ab")
    bar = NezhaCyberBountyMcp::CLI::UI.progress_bar(50, width: 10)
    assert_includes bar, "50%"
    assert_includes bar, "█" * 5
  end

  def test_help_contains_commands_and_no_color_is_plain
    ENV["NO_COLOR"] = "1"
    output = capture { NezhaCyberBountyMcp::CLI.run(["help"]) }
    assert_includes output, "哪吒网络安全渗透MCP"
    assert_includes output, "goal-create"
    assert_includes output, "goal-loop"
    assert_includes output, "MCP stdio"
    refute_includes output, "\e["
  ensure
    ENV.delete("NO_COLOR")
  end

  def test_version_and_platforms
    with_cli_home do
      output = capture { NezhaCyberBountyMcp::CLI.run(["version"]) }
      assert_includes output, NezhaCyberBountyMcp::VERSION
      assert_includes output, "技能"
      assert_includes output, "平台"

      platforms = capture { NezhaCyberBountyMcp::CLI.run(["platforms"]) }
      assert_includes platforms, "补天"
      assert_includes platforms, "腾讯"
    end
  end

  def test_doctor_reports_checks
    with_cli_home do
      output = capture { NezhaCyberBountyMcp::CLI.run(["doctor"]) }
      assert_includes output, "环境诊断"
      assert_includes output, "Ruby >= 3.2"
      assert_includes output, "技能库"
      assert_includes output, "浏览器扩展"
      refute_includes output, "内部错误"
    end
  end

  def test_goal_create_advance_and_loop
    with_cli_home do
      created = capture do
        NezhaCyberBountyMcp::CLI.run(
          ["goal-create", "对 example.com 完成授权测试", "--platform", "butian",
           "--asset", "example.com", "--target", "https://example.com"]
        )
      end
      goal_id = created[/G-\d{8}-[A-F0-9]{6}/]
      refute_nil goal_id

      advanced = capture { NezhaCyberBountyMcp::CLI.run(["goal-advance", goal_id]) }
      assert_includes advanced, "scope_set"

      looped = capture { NezhaCyberBountyMcp::CLI.run(["goal-loop", goal_id, "3"]) }
      assert_includes looped, "循环工程"
      assert_includes looped, goal_id

      goals = capture { NezhaCyberBountyMcp::CLI.run(["goals", "active"]) }
      assert_includes goals, goal_id
    end
  end

  def test_auto_command_blocks_without_scope
    with_cli_home do
      output = capture do
        NezhaCyberBountyMcp::CLI.run(
          ["auto", "对 example.com 做授权测试", "--platform", "butian",
           "--asset", "example.com", "--target", "https://example.com"]
        )
      end
      assert_includes output, "自动赏金"
      assert_includes output, "blocked"
      assert_includes output, "scope_set"
    end
  end

  def test_frameworks_command
    with_cli_home do
      catalog = capture { NezhaCyberBountyMcp::CLI.run(["frameworks"]) }
      assert_includes catalog, "安全框架"
      assert_includes catalog, "sqli"

      mapped = capture { NezhaCyberBountyMcp::CLI.run(["frameworks", "sqli"]) }
      assert_includes mapped, "T1190"
      assert_includes mapped, "A03"
    end
  end
end
