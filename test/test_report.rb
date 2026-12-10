# frozen_string_literal: true

require "test_helper"

class TestReport < Minitest::Test
  include TestHelpers

  def test_builds_report_with_cvss_and_fingerprint
    with_app do |app, _dir|
      report = create_valid_report(app)
      assert_match(/\ARPT-\d{8}-[A-F0-9]{6}\z/, report["id"])
      assert_equal "butian", report["platform"]
      assert_in_delta 6.5, report["cvss_score"], 0.001
      assert_equal "中危", report["severity"]
      assert_equal 16, report["fingerprint"].length
      assert_equal "drafted", report["status"]
      assert app.reports.exist?(report["id"])
    end
  end

  def test_validator_passes_valid_report
    with_app do |app, _dir|
      report = create_valid_report(app)
      result = app.validator.validate(report)
      assert result["passed"], result["gates"].inspect
      assert_equal 0, result["failed_count"]
    end
  end

  def test_validator_fails_fuzzy_title_and_short_steps
    with_app do |app, _dir|
      authorize_scope!(app)
      report = app.builder.build(
        valid_report_input(
          "title" => "疑似存在越权",
          "steps" => "随便试试",
          "impact" => "暂无",
          "evidence" => "TODO"
        )
      )
      result = app.validator.validate(report)
      refute result["passed"]
      failed_ids = result["gates"].select { |gate| gate["level"] == "fail" }.map { |gate| gate["id"] }
      %w[title steps impact evidence].each { |id| assert_includes failed_ids, id }
    end
  end

  def test_validator_blocks_flood_tool_steps
    with_app do |app, _dir|
      authorize_scope!(app)
      report = app.builder.build(
        valid_report_input(
          "vuln_class" => "拒绝服务",
          "steps" => "1. 访问 https://api.example.com 确认可达。\n2. 执行 hping3 --flood 目标。\n3. 服务不可用。"
        )
      )
      result = app.validator.validate(report)
      refute result["passed"]
      compliance = result["gates"].find { |gate| gate["id"] == "compliance" }
      assert_equal "fail", compliance["level"]
    end
  end

  def test_dedupe_detects_duplicate_fingerprint
    with_app do |app, _dir|
      first = create_valid_report(app)
      second = app.builder.build(valid_report_input)
      assert_equal first["fingerprint"], second["fingerprint"]
      check = app.dedupe.check(second["fingerprint"], exclude_id: second["id"])
      assert check["duplicate"]
      assert_equal [first["id"]], check["matches"].map { |item| item["id"] }
    end
  end

  def test_store_updates_and_lists
    with_app do |app, _dir|
      report = create_valid_report(app)
      app.reports.update(report["id"], { "status" => "validated" })
      listed = app.reports.list("platform" => "butian")
      assert_equal 1, listed.size
      assert_equal "validated", listed.first["status"]
    end
  end

  def test_markdown_and_email_rendering
    with_app do |app, _dir|
      report = create_valid_report(app)
      markdown = NezhaCyberBountyMcp::Report::Rendering.render(report)
      assert_includes markdown, "## 复现步骤"
      assert_includes markdown, report["id"]

      email = NezhaCyberBountyMcp::Report::Rendering.email(report.merge("platform" => "cnvd"))
      assert_includes email, "Subject:"
      assert_includes email, "cnvd@cnvd.org.cn"
    end
  end

  def test_missing_report_raises
    with_app do |app, _dir|
      assert_raises(NezhaCyberBountyMcp::ValidationError) { app.reports.load("RPT-20260101-FFFFFF") }
    end
  end
end
