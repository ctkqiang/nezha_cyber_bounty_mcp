# frozen_string_literal: true

require "test_helper"

class TestFrameworks < Minitest::Test
  include TestHelpers

  def test_maps_sqli_across_all_frameworks
    mapped = NezhaCyberBountyMcp::Frameworks::Mapper.new.map("SQL 注入")
    refute_nil mapped
    assert_equal "SQL 注入", mapped["display"]
    assert_equal "T1190", mapped["frameworks"]["mitre"]["techniques"].first["id"]
    assert_includes mapped["frameworks"]["stride"].map { |item| item["id"] }, "T"
    assert_includes mapped["frameworks"]["stride"].map { |item| item["id"] }, "I"
    assert_equal "A03", mapped["frameworks"]["owasp"]["items"].first["id"]
    assert_equal "PR", mapped["frameworks"]["nist"]["csf"].first["id"]
    assert_includes mapped["frameworks"]["pasta"].map { |item| item["stage"] }, 4
  end

  def test_alias_and_filter
    mapper = NezhaCyberBountyMcp::Frameworks::Mapper.new
    assert_equal "越权访问与 IDOR", mapper.map("IDOR")["display"]
    assert_equal "跨站脚本（XSS）", mapper.map("跨站脚本")["display"]
    only = mapper.map("ssrf", frameworks: ["owasp"])
    assert_equal ["owasp"], only["frameworks"].keys
    assert_equal "A10", only["frameworks"]["owasp"]["items"].first["id"]
    assert_nil mapper.map("不存在的漏洞类型")
  end

  def test_threat_model_tool_requires_scope_and_generates_chinese_model
    with_app do |app, _dir|
      blocked = app.tools.call("threat_model", { "asset" => "example.com" })
      assert blocked["isError"]

      authorize_scope!(app)
      result = app.tools.call("threat_model", { "asset" => "example.com", "platform" => "butian" })
      refute result["isError"]
      body = JSON.parse(result["content"].first["text"])
      assert body["ok"]
      assert_includes body["markdown"], "# 威胁建模：example.com"
      assert_includes body["markdown"], "STRIDE 分析"
      assert_includes body["markdown"], "PASTA 七阶段"
      assert_includes body["markdown"], "OWASP Top 10（2021）"
      assert_includes body["markdown"], "MITRE ATT&CK"
      assert_includes body["markdown"], "NIST CSF 2.0"
      assert_includes body["markdown"], "SP 800-115"
    end
  end

  def test_framework_map_tool
    with_app do |app, _dir|
      catalog = app.tools.call("framework_map", {})
      body = JSON.parse(catalog["content"].first["text"])
      assert_operator body["classes"].size, :>=, 15

      mapped = app.tools.call("framework_map", { "vuln_class" => "ssrf", "framework" => "owasp" })
      payload = JSON.parse(mapped["content"].first["text"])
      assert_equal "A10", payload["frameworks"]["owasp"]["items"].first["id"]
    end
  end

  def test_report_draft_auto_enriches_and_preview_renders_frameworks
    with_app do |app, _dir|
      authorize_scope!(app)
      report = app.builder.build(valid_report_input("vuln_class" => "IDOR"))
      assert report["frameworks"].key?("mitre")
      assert report["frameworks"].key?("owasp")

      preview = NezhaCyberBountyMcp::Report::Rendering.render(report)
      assert_includes preview, "## 安全框架映射"
      assert_includes preview, "OWASP Top 10 2021"
      assert_includes preview, "NIST CSF 2.0"

      app.reports.update(report["id"], { "frameworks" => nil })
      result = app.tools.call("report_enrich", { "report_id" => report["id"] })
      refute result["isError"]
      updated = app.reports.load(report["id"])
      assert updated["frameworks"].key?("stride")
    end
  end

  def test_framework_tools_registered
    with_app do |app, _dir|
      %w[framework_map threat_model report_enrich].each do |name|
        assert app.tools.names.include?(name), "missing #{name}"
      end
    end
  end
end
