# frozen_string_literal: true

require "test_helper"

class TestLogger < Minitest::Test
  include TestHelpers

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
end
