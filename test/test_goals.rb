# frozen_string_literal: true

require "test_helper"

class TestGoals < Minitest::Test
  include TestHelpers

  def create_recon_goal(app)
    app.goals.create(
      objective: "对 example.com 做授权侦察",
      asset: "example.com",
      target_url: "https://example.com",
      mode: "recon"
    )
  end

  def test_create_persists_and_decomposes
    with_app do |app, dir|
      result = create_recon_goal(app)
      goal = result["goal"]
      assert_match(/\AG-\d{8}-[A-F0-9]{6}\z/, goal["id"])
      assert_equal 3, goal["steps"].size
      assert_equal "active", goal["status"]
      assert_equal 0, result["progress"]["done"]
      assert File.exist?(File.join(dir, "goals.json"))
      assert_equal 1, app.goals.list.size
    end
  end

  def test_advance_waits_for_scope_then_auto_completes_plan
    with_app do |app, _dir|
      goal_id = create_recon_goal(app)["goal"]["id"]

      state = app.goals.advance(goal_id)
      assert_equal "waiting", state["status"]
      assert_equal "scope", state["next_step"]["key"]
      assert_equal "scope_set", state["action"]["tool"]
      refute state["action"]["requires_human"]

      authorize_scope!(app)
      state = app.goals.advance(goal_id)
      assert_equal "waiting", state["status"]
      assert_equal "recon", state["next_step"]["key"]
      completed_ids = state["auto_completed"].map { |item| item["id"] }
      assert_includes completed_ids, "s1"
      assert_includes completed_ids, "s2"
      assert_includes state["auto_completed"].find { |item| item["id"] == "s2" }["evidence"], "已读取技能目录"
    end
  end

  def test_complete_all_steps_marks_goal_done
    with_app do |app, _dir|
      goal = create_recon_goal(app)["goal"]
      goal["steps"].each do |step|
        app.goals.complete(goal["id"], step["id"], evidence: "测试证据 #{step['id']}")
      end
      state = app.goals.status(goal["id"])
      assert state["done"]
      assert_equal 100, state["progress"]["percent"]
      assert_equal "done", state["goal"]["status"]
    end
  end

  def test_loop_stops_at_human_step
    with_app do |app, _dir|
      authorize_scope!(app)
      goal_id = app.goals.create(
        objective: "example.com 订单接口报告",
        platform: "butian",
        asset: "example.com 订单服务",
        mode: "report"
      )["goal"]["id"]

      result = app.goals.loop(goal_id, max_iterations: 5)
      assert_equal "waiting", result["final"]["status"]
      refute result["final"]["done"]
      assert result["should_continue"]
      assert_equal "draft", result["final"]["next_step"]["key"]
      assert_equal "report_draft", result["final"]["action"]["tool"]
    end
  end

  def test_report_is_auto_attached_and_validated
    with_app do |app, _dir|
      authorize_scope!(app)
      report = app.builder.build(valid_report_input)
      goal = app.goals.create(
        objective: "example.com 订单接口报告",
        platform: "butian",
        asset: "example.com 订单服务",
        mode: "report"
      )["goal"]
      app.goals.attach_report(goal["id"], report["id"])
      app.reports.update(report["id"], { "status" => "prepared" })

      state = app.goals.advance(goal["id"])
      assert_equal "waiting", state["status"]
      assert_equal "submit", state["next_step"]["key"]
      completed_ids = state["auto_completed"].map { |item| item["id"] }
      assert_includes completed_ids, "s2"
      assert_includes completed_ids, "s3"
      assert_includes completed_ids, "s4"
      assert state["action"]["requires_human"]
    end
  end

  def test_block_stops_goal
    with_app do |app, _dir|
      goal = create_recon_goal(app)["goal"]
      state = app.goals.block(goal["id"], "s1", reason: "授权未到位")
      assert_equal "blocked", state["goal"]["status"]
      blocked = app.goals.advance(goal["id"])
      assert_equal "blocked", blocked["status"]
      refute blocked["done"]
    end
  end

  def test_bounty_auto_blocks_without_scope
    with_app do |app, _dir|
      result = app.tools.call("bounty_auto", { "objective" => "对 example.com 做授权测试", "asset" => "example.com" })
      body = JSON.parse(result["content"].first["text"])
      assert_equal "blocked", body["status"]
      assert_equal "scope_set", body["next_action"]["tool"]
      assert_includes body["message"], "书面授权"
    end
  end

  def test_bounty_auto_creates_and_resumes_goal
    with_app do |app, _dir|
      authorize_scope!(app)
      result = app.tools.call("bounty_auto", {
                                "objective" => "对 example.com 做授权侦察",
                                "asset" => "example.com",
                                "mode" => "recon"
                              })
      body = JSON.parse(result["content"].first["text"])
      assert body["ok"]
      refute_nil body["goal_id"]
      assert_equal "waiting", body["status"]
      assert_includes body["auto_completed"].map { |step| step["id"] }, "s1"
      assert_includes body["auto_completed"].map { |step| step["id"] }, "s2"
      assert_equal "skill_read", body["next_action"]["tool"]

      resumed = app.tools.call("bounty_auto", { "goal_id" => body["goal_id"] })
      resumed_body = JSON.parse(resumed["content"].first["text"])
      assert_equal body["goal_id"], resumed_body["goal_id"]
      assert_equal "waiting", resumed_body["status"]
    end
  end
end
