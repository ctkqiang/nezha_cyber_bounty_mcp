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

  def test_loads_nested_imported_skills_with_unique_ids_and_attribution
    Dir.mktmpdir do |dir|
      nested = File.join(dir, "awesome", "bug-hunting", "xss-test.md")
      FileUtils.mkdir_p(File.dirname(nested))
      File.write(nested, <<~MARKDOWN)
        ---
        name: xss-test
        title: XSS 测试
        description: 用于验证嵌套技能加载的描述
        platforms: [all]
        severity_hint: 按实际影响评估
        tags: [xss, test]
        source: https://example.com/SKILL.md
        license: Apache-2.0
        author: Test Author
        ---

        # XSS 测试

        正文内容。
      MARKDOWN

      loader = NezhaCyberBountyMcp::Skills::Loader.new(dir: dir)
      skill = loader.find("awesome/bug-hunting/xss-test")
      refute_nil skill
      assert_equal "awesome/bug-hunting/xss-test", skill["id"]
      assert_equal "用于验证嵌套技能加载的描述", skill["meta"]["description"]
      assert_equal "Apache-2.0", skill["meta"]["license"]
      assert_equal "Test Author", skill["meta"]["author"]
      assert_equal "https://example.com/SKILL.md", skill["meta"]["source"]
    end
  end

  def test_playbook_sources_can_limit_imported_matches
    with_app do |app, _dir|
      sources = app.skills.playbook_sources(%w[sqli xss idor], limit: 2)
      assert_operator sources.size, :<=, 3 # general + 至多 2 个匹配
      assert_equal "general", sources.first["id"]
    end
  end
end
