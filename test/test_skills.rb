# frozen_string_literal: true

require "test_helper"

class TestSkills < Minitest::Test
  include TestHelpers

  def test_loads_all_skill_files
    with_app do |app, _dir|
      index = app.skills.index
      assert_operator index.size, :>=, 13
      ids = index.map { |skill| skill["id"] }
      %w[general sqli xss ssrf idor report-writing].each do |id|
        assert_includes ids, id
      end
      index.each do |skill|
        refute_empty skill["title"]
        refute_nil skill["platforms"]
      end
    end
  end

  def test_find_and_search
    with_app do |app, _dir|
      sqli = app.skills.find("sqli")
      assert_equal "SQL 注入（SQLi）", sqli["meta"]["title"]
      assert_includes sqli["body"], "SQL 注入"

      results = app.skills.search("SSRF")
      assert(results.any? { |skill| skill["id"] == "ssrf" })
    end
  end

  def test_missing_skill_raises_readable_error
    with_app do |app, _dir|
      error = assert_raises(NezhaCyberBountyMcp::ToolError) { app.skills.fetch!("nope") }
      assert_includes error.message, "技能不存在"
    end
  end

  def test_playbook_sources_include_general_and_matches
    with_app do |app, _dir|
      sources = app.skills.playbook_sources(%w[sqli])
      ids = sources.map { |skill| skill["id"] }
      assert_includes ids, "general"
      assert_includes ids, "sqli"
    end
  end
end
