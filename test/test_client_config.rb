# frozen_string_literal: true

require "test_helper"

class TestClientConfig < Minitest::Test
  include TestHelpers

  def test_builds_claude_and_opencode_configs
    with_app do |app, _dir|
      config = NezhaCyberBountyMcp::MCP::ClientConfig.new(config: app.config, log_level: "trace")

      claude = JSON.parse(config.claude_json)
      entry = claude["mcpServers"]["nezha-cyber-bounty"]
      assert_equal "mcp", entry["args"].last
      assert_equal app.config.exe_path, entry["args"].first
      assert_equal app.config.home, entry["env"]["NEZHA_HOME"]
      assert_equal "trace", entry["env"]["NEZHA_LOG_LEVEL"]
      refute_includes config.claude_json, "password"
      refute_includes config.claude_json, "cookie"

      opencode = JSON.parse(config.opencode_json)
      local = opencode["mcp"]["nezha-cyber-bounty"]
      assert_equal "local", local["type"]
      assert_equal "mcp", local["command"].last
      assert local["enabled"]
    end
  end

  def test_logger_configuration_has_copyable_markers
    io = StringIO.new
    logger = NezhaCyberBountyMcp::MCP::Logger.new(io: io, color: :never)
    logger.level = "error"
    logger.configuration(title: "MCP 客户端配置", json: "{\n  \"mcpServers\": {}\n}")
    output = io.string
    assert_includes output, "BEGIN NEZHA MCP CONFIG"
    assert_includes output, "\"mcpServers\""
    assert_includes output, "END NEZHA MCP CONFIG"
    assert_includes output, "CONFIG"
  end

  def test_start_prints_client_config_to_stderr
    with_app do |app, _dir|
      input = StringIO.new
      input.puts JSON.generate({
                                 "jsonrpc" => "2.0",
                                 "id" => 1,
                                 "method" => "initialize",
                                 "params" => {
                                   "protocolVersion" => "2025-11-25",
                                   "capabilities" => {},
                                   "clientInfo" => { "name" => "test", "version" => "1" }
                                 }
                               })
      input.rewind
      output = StringIO.new
      error = StringIO.new
      server = NezhaCyberBountyMcp::MCP::Server.new(app: app, input: input, output: output, error: error)
      server.start

      log = error.string
      assert_includes log, "BEGIN NEZHA MCP CONFIG"
      assert_includes log, "mcpServers"
      assert_includes log, app.config.exe_path
      assert_includes log, "OpenCode 配置"
      output.string.each_line { |line| assert JSON.parse(line).key?("jsonrpc") }
    end
  end

  def test_print_config_can_be_disabled
    previous = ENV["NEZHA_PRINT_CONFIG"]
    ENV["NEZHA_PRINT_CONFIG"] = "0"
    with_app do |app, _dir|
      input = StringIO.new
      input.puts JSON.generate({ "jsonrpc" => "2.0", "id" => 1, "method" => "ping" })
      input.rewind
      error = StringIO.new
      server = NezhaCyberBountyMcp::MCP::Server.new(app: app, input: input, output: StringIO.new, error: error)
      server.start
      refute_includes error.string, "BEGIN NEZHA MCP CONFIG"
    end
  ensure
    ENV["NEZHA_PRINT_CONFIG"] = previous
  end
end
