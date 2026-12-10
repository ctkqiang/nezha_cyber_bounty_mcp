# frozen_string_literal: true

require "test_helper"

class TestTools < Minitest::Test
  include TestHelpers

  EXPECTED_TOOLS = %w[
    scope_status scope_set scope_check platform_list platform_info
    auth_status auth_login auth_import_session auth_clear
    bridge_start bridge_status bridge_stop guard_check
    skills_list skill_read skill_search pentest_plan
    report_draft report_validate report_preview report_export report_list
    dedupe_check cvss_calc submit_prepare submit_confirm submit_status
    goal_create goal_list goal_status goal_next goal_advance goal_loop
    goal_complete goal_block
    fofa_search censys_search recon_auth_set recon_auth_status recon_auth_clear
    bounty_auto framework_map threat_model report_enrich
  ].freeze

  def call(app, name, arguments = {})
    result = app.tools.call(name, arguments)
    [result, parse(result)]
  end

  def parse(result)
    JSON.parse(result["content"].first["text"])
  rescue JSON::ParserError
    nil
  end

  def test_registry_exposes_all_decoupled_tools
    with_app do |app, _dir|
      tools = app.tools.list
      names = tools.map { |tool| tool["name"] }
      EXPECTED_TOOLS.each { |expected| assert_includes names, expected }
      assert_equal names.uniq.size, names.size
      tools.each do |tool|
        assert_equal "object", tool["inputSchema"]["type"]
        refute_empty tool["description"]
      end
    end
  end

  def test_scope_tools_require_authorization_phrase
    with_app do |app, _dir|
      failed, = call(app, "scope_set", {
                       "statement" => "随便测测",
                       "domains" => ["example.com"]
                     })
      assert failed["isError"]

      ok, body = call(app, "scope_set", {
                        "statement" => "我确认已获得目标所有者的书面授权",
                        "domains" => ["example.com"],
                        "exclusions" => ["admin.example.com"]
                      })
      refute ok["isError"]
      assert body["ok"]

      status, status_body = call(app, "scope_status")
      refute status["isError"]
      assert status_body["authorized"]

      checked, checked_body = call(app, "scope_check", { "target" => "api.example.com" })
      refute checked["isError"]
      assert checked_body["in_scope"]

      _, denied_body = call(app, "scope_check", { "target" => "evil.com" })
      refute denied_body["in_scope"]
    end
  end

  def test_platform_and_guard_tools
    with_app do |app, _dir|
      _, list = call(app, "platform_list")
      assert_operator list["count"], :>=, 33

      _, info = call(app, "platform_info", { "platform" => "butian" })
      assert_equal "补天漏洞响应平台", info["display_name"]
      assert info["manual_login_required"]

      _, guard = call(app, "guard_check", { "input" => "对登录接口做 DDoS 压测" })
      assert guard["banned"]

      _, guard_types = call(app, "guard_check", { "test_types" => %w[ddos slowloris] })
      assert guard_types["banned"]
      refute_empty guard_types["results"]

      _, cvss = call(app, "cvss_calc", { "vector" => "CVSS:3.1/AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:H" })
      assert_in_delta 9.8, cvss["score"], 0.001
    end
  end

  def test_skills_and_pentest_plan_read_skill_folder
    with_app do |app, _dir|
      _, skills = call(app, "skills_list")
      assert_operator skills["count"], :>=, 13
      assert_equal app.skills.dir, skills["skills_dir"]

      text, = call(app, "skill_read", { "id" => "report-writing" })
      assert_includes text["content"].first["text"], "报告写作规范"

      failed, = call(app, "pentest_plan", { "asset" => "api.example.com" })
      assert failed["isError"]
      assert_includes failed["content"].first["text"], "授权"

      authorize_scope!(app)
      planning, = call(app, "pentest_plan", {
                         "asset" => "api.example.com",
                         "target_url" => "https://api.example.com",
                         "platform" => "butian",
                         "bug_classes" => %w[sqli idor]
                       })
      refute planning["isError"]
      text = planning["content"].first["text"]
      assert_includes text, "已读取"
      assert_includes text, "SQL 注入"
      assert_includes text, "BAN"
    end
  end

  def test_pentest_plan_rejects_ddos_test_types
    with_app do |app, _dir|
      authorize_scope!(app)
      result, = call(app, "pentest_plan", {
                       "asset" => "api.example.com",
                       "test_types" => ["ddos"]
                     })
      assert result["isError"]
      assert_includes result["content"].first["text"], "禁止"
    end
  end

  def test_auth_login_stores_encrypted_and_never_returns_password
    with_app do |app, dir|
      result, body = call(app, "auth_login", {
                            "platform" => "butian",
                            "username" => "13800000000",
                            "password" => "very-secret-password",
                            "store" => true
                          })
      refute result["isError"]
      assert body["stored"]
      refute_includes result.to_s, "very-secret-password"
      refute_includes File.read(File.join(dir, "vault.json")), "very-secret-password"

      _, status = call(app, "auth_status", { "platform" => "butian" })
      platform = status["platforms"].first
      assert platform["has_credentials"]
      refute_includes status.to_s, "very-secret-password"

      cleared, clear_body = call(app, "auth_clear", { "platform" => "butian", "target" => "all" })
      refute cleared["isError"]
      refute_empty clear_body["deleted"]
    end
  end

  def test_full_report_and_submit_flow_without_bridge
    with_app do |app, _dir|
      authorize_scope!(app)
      _, draft_body = call(app, "report_draft", valid_report_input)
      report_id = draft_body["report"]["id"]

      _, validation = call(app, "report_validate", { "report_id" => report_id })
      assert validation["validation"]["passed"]

      preview, = call(app, "report_preview", { "report_id" => report_id })
      assert_includes preview["content"].first["text"], "## 漏洞影响"

      _, prepared = call(app, "submit_prepare", { "report_id" => report_id })
      assert prepared["browser_payload"]["field_labels"].key?("title")
      assert_equal "butian", prepared["browser_payload"]["platform"]
      refute prepared["bridge_running"]

      failed, = call(app, "submit_confirm", {
                       "report_id" => report_id,
                       "confirm" => "确认提交"
                     })
      assert failed["isError"]
      assert_includes failed["content"].first["text"], "桥接未运行"

      _, export = call(app, "report_export", { "report_id" => report_id, "format" => "markdown" })
      assert File.exist?(export["path"])
    end
  end

  def test_submit_confirm_requires_exact_phrase
    with_app do |app, _dir|
      authorize_scope!(app)
      _, draft_body = call(app, "report_draft", valid_report_input)
      result, = call(app, "submit_confirm", {
                       "report_id" => draft_body["report"]["id"],
                       "confirm" => "确认"
                     })
      assert result["isError"]
      assert_includes result["content"].first["text"], "确认提交"
    end
  end

  def test_dedupe_check_by_report_and_fields
    with_app do |app, _dir|
      authorize_scope!(app)
      _, first = call(app, "report_draft", valid_report_input)
      _, check = call(app, "dedupe_check", { "report_id" => first["report"]["id"] })
      refute check["duplicate"]

      _, second = call(app, "report_draft", valid_report_input)
      _, check2 = call(app, "dedupe_check", { "report_id" => second["report"]["id"] })
      assert check2["duplicate"]
    end
  end

  def test_bridge_lifecycle_and_status
    with_app do |app, _dir|
      _, started = call(app, "bridge_start")
      assert started["ok"]
      assert started["token"]
      assert app.bridge.running?

      _, status = call(app, "bridge_status")
      assert status["running"]
      assert_includes status["token_masked"], "*"

      stopped, stop_body = call(app, "bridge_stop")
      refute stopped["isError"]
      assert stop_body["was_running"]
      refute app.bridge.running?
    end
  end
end
