# frozen_string_literal: true

require "test_helper"

class TestMcpServer < Minitest::Test
  include TestHelpers

  def server_for(app)
    @log_io = StringIO.new
    NezhaCyberBountyMcp::MCP::Server.new(app: app, input: StringIO.new, output: StringIO.new, error: @log_io)
  end

  def test_initialize_negotiates_protocol
    with_app do |app, _dir|
      server = server_for(app)
      response = server.handle_line(JSON.generate({
                                                    "jsonrpc" => "2.0",
                                                    "id" => 1,
                                                    "method" => "initialize",
                                                    "params" => { "protocolVersion" => "2025-03-26", "capabilities" => {} }
                                                  }))
      assert_equal "2025-03-26", response["result"]["protocolVersion"]
      assert_equal "nezha-cyber-bounty-mcp", response["result"]["serverInfo"]["name"]
      assert response["result"]["capabilities"].key?("tools")
      assert_includes response["result"]["instructions"], "BAN=DDoS"
    end
  end

  def test_initialize_supports_latest_protocol_version
    with_app do |app, _dir|
      server = server_for(app)
      response = server.handle_message({
                                        "jsonrpc" => "2.0",
                                        "id" => 14,
                                        "method" => "initialize",
                                        "params" => {
                                          "protocolVersion" => "2025-11-25",
                                          "capabilities" => { "roots" => {} },
                                          "clientInfo" => { "name" => "opencode", "version" => "2.5.1" }
                                        }
                                      })
      assert_equal "2025-11-25", response["result"]["protocolVersion"]
    end
  end

  def test_tools_list_and_call
    with_app do |app, _dir|
      server = server_for(app)
      list = server.handle_message({ "jsonrpc" => "2.0", "id" => 2, "method" => "tools/list" })
      tools = list["result"]["tools"]
      assert_operator tools.size, :>=, 27

      call = server.handle_message({
                                     "jsonrpc" => "2.0",
                                     "id" => 3,
                                     "method" => "tools/call",
                                     "params" => { "name" => "skills_list", "arguments" => {} }
                                   })
      body = JSON.parse(call["result"]["content"].first["text"])
      assert_operator body["count"], :>=, 13
      refute call["result"]["isError"]
    end
  end

  def test_unknown_tool_returns_is_error_not_crash
    with_app do |app, _dir|
      server = server_for(app)
      response = server.handle_message({
                                         "jsonrpc" => "2.0",
                                         "id" => 4,
                                         "method" => "tools/call",
                                         "params" => { "name" => "nope", "arguments" => {} }
                                       })
      assert response["result"]["isError"]
      assert_includes response["result"]["content"].first["text"], "未知工具"
    end
  end

  def test_resources_list_and_read
    with_app do |app, _dir|
      server = server_for(app)
      list = server.handle_message({ "jsonrpc" => "2.0", "id" => 5, "method" => "resources/list" })
      uris = list["result"]["resources"].map { |resource| resource["uri"] }
      assert_includes uris, "nezha://skills"
      assert_includes uris, "nezha://platforms"
      assert_includes uris, "nezha://skills/sqli"

      read = server.handle_message({
                                     "jsonrpc" => "2.0",
                                     "id" => 6,
                                     "method" => "resources/read",
                                     "params" => { "uri" => "nezha://skills/sqli" }
                                   })
      assert_includes read["result"]["contents"].first["text"], "SQL 注入"

      missing = server.handle_message({
                                        "jsonrpc" => "2.0",
                                        "id" => 7,
                                        "method" => "resources/read",
                                        "params" => { "uri" => "nezha://nope" }
                                      })
      assert_equal(-32_602, missing["error"]["code"])
    end
  end

  def test_resource_templates_list_is_supported
    with_app do |app, _dir|
      server = server_for(app)
      response = server.handle_message({ "jsonrpc" => "2.0", "id" => 12, "method" => "resources/templates/list" })
      templates = response["result"]["resourceTemplates"]
      assert_equal "nezha://skills/{id}", templates.first["uriTemplate"]
      assert_includes templates.map { |template| template["uriTemplate"] }, "nezha://reports/{id}"
      assert_includes templates.map { |template| template["uriTemplate"] }, "nezha://goals/{id}"

      report = create_valid_report(app)
      read = server.handle_message({
                                     "jsonrpc" => "2.0",
                                     "id" => 13,
                                     "method" => "resources/read",
                                     "params" => { "uri" => "nezha://reports/#{report['id']}" }
                                   })
      assert_includes read["result"]["contents"].first["text"], report["title"]
    end
  end

  def test_start_writes_chinese_structured_logs_and_keeps_stdout_clean
    with_app do |app, _dir|
      input = StringIO.new
      input.puts JSON.generate({
                                 "jsonrpc" => "2.0",
                                 "id" => 1,
                                 "method" => "initialize",
                                 "params" => {
                                   "protocolVersion" => "2025-06-18",
                                   "capabilities" => { "roots" => { "listChanged" => true } },
                                   "clientInfo" => { "name" => "opencode", "version" => "2.5.1" }
                                 }
                               })
      input.puts JSON.generate({ "jsonrpc" => "2.0", "method" => "notifications/initialized" })
      input.puts JSON.generate({ "jsonrpc" => "2.0", "id" => 2, "method" => "tools/list" })
      input.puts JSON.generate({
                                 "jsonrpc" => "2.0",
                                 "id" => 3,
                                 "method" => "tools/call",
                                 "params" => { "name" => "skills_list", "arguments" => {} }
                               })
      input.rewind

      output = StringIO.new
      log_io = StringIO.new
      server = NezhaCyberBountyMcp::MCP::Server.new(app: app, input: input, output: output, error: log_io)
      server.start

      log = log_io.string
      assert_includes log, "START"
      assert_includes log, "nezha-cyber-bounty-mcp v#{NezhaCyberBountyMcp::VERSION}"
      assert_includes log, "传输=stdio"
      assert_includes log, "客户端=\"opencode 2.5.1\""
      assert_includes log, "协议=2025-06-18"
      assert_includes log, "方法=notifications/initialized"
      assert_includes log, "id=2 方法=tools/list"
      assert_includes log, "工具=skills_list"
      assert_includes log, "结果=成功"
      assert_includes log, "原因=eof"
      refute_includes log, "\e[", "StringIO 非 TTY，默认不应有 ANSI 颜色"

      output.string.each_line do |line|
        assert JSON.parse(line).key?("jsonrpc"), "stdout 必须是纯 JSON-RPC"
      end
    end
  end

  def test_prompts_list_and_get
    with_app do |app, _dir|
      server = server_for(app)
      list = server.handle_message({ "jsonrpc" => "2.0", "id" => 8, "method" => "prompts/list" })
      names = list["result"]["prompts"].map { |prompt| prompt["name"] }
      assert_equal %w[pre_submit_check plan_pentest draft_report engineering_loop auto_bounty], names

      get = server.handle_message({
                                    "jsonrpc" => "2.0",
                                    "id" => 9,
                                    "method" => "prompts/get",
                                    "params" => { "name" => "plan_pentest", "arguments" => { "asset" => "api.example.com" } }
                                  })
      text = get["result"]["messages"].first["content"]["text"]
      assert_includes text, "pentest_plan"
      assert_includes text, app.skills.dir
    end
  end

  def test_ping_notifications_and_parse_errors
    with_app do |app, _dir|
      server = server_for(app)
      assert_equal({}, server.handle_message({ "jsonrpc" => "2.0", "id" => 10, "method" => "ping" })["result"])
      assert_nil server.handle_message({ "jsonrpc" => "2.0", "method" => "notifications/initialized" })

      parse_error = server.handle_line("{not json")
      assert_equal(-32_700, parse_error["error"]["code"])

      unknown = server.handle_message({ "jsonrpc" => "2.0", "id" => 11, "method" => "nope/nope" })
      assert_equal(-32_601, unknown["error"]["code"])
    end
  end
end
