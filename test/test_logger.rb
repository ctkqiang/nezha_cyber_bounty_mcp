# frozen_string_literal: true

require "test_helper"

class TestLogger < Minitest::Test
  include TestHelpers

  def server_for(app)
    @log_io = StringIO.new
    NezhaCyberBountyMcp::MCP::Server.new(app: app, input: StringIO.new, output: StringIO.new, error: @log_io)
  end

  def test_forced_color_contains_ansi_and_chinese_labels
    io = StringIO.new
    logger = NezhaCyberBountyMcp::MCP::Logger.new(io: io, color: :always)
    logger.init(client: "antigravity-client", version: "1.0.0", protocol: "2025-11-25", capabilities: %w[elicitation roots])

    output = io.string
    assert_includes output, "\e["
    assert_includes output, "INIT"
    assert_includes output, "客户端=\"antigravity-client 1.0.0\""
    assert_includes output, "协议=2025-11-25"
    assert_includes output, "分帧=ndjson"
    assert_includes output, "能力=[elicitation,roots]"
    assert_includes output, "antigravity-c…"
    assert_match(/\d{2}:\d{2}:\d{2}\.\d{3}/, output)
    assert_match(/pid:\d+/, output)
  end

  def test_never_color_is_plain_and_formats_bytes_and_latency
    io = StringIO.new
    logger = NezhaCyberBountyMcp::MCP::Logger.new(io: io, color: :never)
    logger.rpc(id: 2, method: "tools/list", detail: "27 个工具（scope=cn）", bytes: 17_612, latency_ms: 0.1)

    output = io.string
    refute_includes output, "\e["
    assert_includes output, "RPC <-"
    assert_includes output, "id=2 方法=tools/list 27 个工具（scope=cn）"
    assert_includes output, "17.2 KB"
    assert_includes output, "[0.1ms]"
  end

  def test_tool_error_and_stop_lines
    io = StringIO.new
    logger = NezhaCyberBountyMcp::MCP::Logger.new(io: io, color: :never)
    logger.tool(id: 5, tool: "report_validate", ok: false, bytes: 512, latency_ms: 2.4)
    logger.error(method: "resources/templates/list", id: 8, code: -32_601, message: "方法不存在", latency_ms: 0.0)
    logger.stop(reason: "eof", uptime: 0.4, rpcs: 5, tools: 1, notifs: 1, errors: 1)

    output = io.string
    assert_includes output, "工具=report_validate 结果=失败"
    assert_includes output, "RPC ERR  id=8 方法=resources/templates/list code=-32601 方法不存在"
    assert_includes output, "原因=eof 运行时长=0.4s 请求=5 工具调用=1 通知=1 错误=1"
  end

  def test_nocolor_environment_wins_even_with_always
    io = StringIO.new
    ENV["NO_COLOR"] = "1"
    logger = NezhaCyberBountyMcp::MCP::Logger.new(io: io, color: :always)
    logger.notify(method: "notifications/initialized")
    refute_includes io.string, "\e["
  ensure
    ENV.delete("NO_COLOR")
  end

  def test_plaintext_log_file_has_no_ansi
    Dir.mktmpdir do |dir|
      path = File.join(dir, "mcp.log")
      io = StringIO.new
      logger = NezhaCyberBountyMcp::MCP::Logger.new(io: io, color: :always, log_path: path)
      logger.rpc(id: 1, method: "ping", detail: "心跳正常", bytes: 2, latency_ms: 0.0)

      file = File.read(path)
      assert_includes file, "RPC <-"
      assert_includes file, "方法=ping"
      refute_includes file, "\e["
      assert_includes io.string, "\e["
    end
  end

  def test_client_tag_truncation_and_padding
    io = StringIO.new
    logger = NezhaCyberBountyMcp::MCP::Logger.new(io: io, color: :never)
    logger.attach_client("opencode")
    logger.notify(method: "notifications/initialized")
    assert_match(/\[opencode      \]/, io.string)

    io2 = StringIO.new
    logger2 = NezhaCyberBountyMcp::MCP::Logger.new(io: io2, color: :never)
    logger2.attach_client("very-long-client-name-here")
    logger2.notify(method: "notifications/initialized")
    assert_match(/\[very-long-cli…\]/, io2.string)
  end

  def test_default_level_is_trace_and_can_be_filtered
    io = StringIO.new
    logger = NezhaCyberBountyMcp::MCP::Logger.new(io: io, color: :never)
    assert_equal "trace", logger.level

    logger.tool(id: 1, tool: "scope_status", ok: true, fields: %w[arguments.target])
    assert_includes io.string, "TOOL"
    assert_includes io.string, "参数键=[arguments.target]"

    logger.level = "error"
    before = io.string
    logger.tool(id: 2, tool: "scope_status", ok: true)
    assert_equal before, io.string

    logger.error(method: "tools/call", id: 3, code: -32_600, message: "测试错误")
    assert_includes io.string, "RPC ERR"
  end

  def test_logging_set_level_changes_runtime_verbosity
    with_app do |app, _dir|
      server = server_for(app)
      response = server.handle_message({
                                        "jsonrpc" => "2.0",
                                        "id" => 20,
                                        "method" => "logging/setLevel",
                                        "params" => { "level" => "warning" }
                                      })
      assert_equal "warning", response["result"]["level"]
      assert_equal "warning", server.logger.level
    end
  end

  def test_argument_values_are_never_logged
    with_app do |app, _dir|
      server = server_for(app)
      server.handle_message({
                              "jsonrpc" => "2.0",
                              "id" => 21,
                              "method" => "tools/call",
                              "params" => {
                                "name" => "auth_login",
                                "arguments" => {
                                  "platform" => "butian",
                                  "username" => "13800000000",
                                  "password" => "secret-password-value",
                                  "store" => false
                                }
                              }
                            })
      log = @log_io.string
      assert_includes log, "请求体"
      assert_includes log, "响应体"
      assert_includes log, "[REDACTED]"
      refute_includes log, "secret-password-value"
    end
  end

  def test_payload_logging_can_be_disabled
    previous = ENV["NEZHA_LOG_PAYLOAD"]
    ENV["NEZHA_LOG_PAYLOAD"] = "off"
    with_app do |app, _dir|
      server = server_for(app)
      server.handle_message({
                              "jsonrpc" => "2.0",
                              "id" => 22,
                              "method" => "tools/call",
                              "params" => { "name" => "skills_list", "arguments" => {} }
                            })
      log = @log_io.string
      refute_includes log, "请求体"
      refute_includes log, "响应体"
      assert_includes log, "TOOL"
    end
  ensure
    ENV["NEZHA_LOG_PAYLOAD"] = previous
  end
end
