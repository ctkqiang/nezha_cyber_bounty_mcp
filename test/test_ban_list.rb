# frozen_string_literal: true

require "test_helper"

class TestBanList < Minitest::Test
  def test_banned_test_types_raise
    %w[ddos http-flood syn-flood slowloris 压测 压力测试 拒绝服务攻击].each do |type|
      assert_raises(NezhaCyberBountyMcp::BannedActionError) do
        NezhaCyberBountyMcp::Guards::BanList.check_test_types!([type])
      end
    end
  end

  def test_allowed_test_types_pass
    assert NezhaCyberBountyMcp::Guards::BanList.check_test_types!(%w[sqli xss idor business-logic])
  end

  def test_check_arguments_blocks_action_fields
    assert_raises(NezhaCyberBountyMcp::BannedActionError) do
      NezhaCyberBountyMcp::Guards::BanList.check_arguments!({ "test_types" => ["ddos"] })
    end
    assert_raises(NezhaCyberBountyMcp::BannedActionError) do
      NezhaCyberBountyMcp::Guards::BanList.check_arguments!({ "action" => "对登录口做 http flood" })
    end
    assert NezhaCyberBountyMcp::Guards::BanList.check_arguments!({ "report_id" => "RPT-1" })
  end

  def test_classify_is_transparent
    positive = NezhaCyberBountyMcp::Guards::BanList.classify("对目标做 DDoS 压测")
    assert positive["banned"]
    refute_empty positive["matched_patterns"]

    negative = NezhaCyberBountyMcp::Guards::BanList.classify("SQL 注入验证")
    refute negative["banned"]
  end

  def test_flood_tool_detection
    assert NezhaCyberBountyMcp::Guards::BanList.flood_tools?("hping3 -S --flood target")
    assert NezhaCyberBountyMcp::Guards::BanList.flood_tools?("ab -n 100000 -c 500 https://target")
    refute NezhaCyberBountyMcp::Guards::BanList.flood_tools?("curl https://target/api?id=1")
  end
end
