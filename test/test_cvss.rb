# frozen_string_literal: true

require "test_helper"

class TestCvss < Minitest::Test
  def test_rce_vector_scores_9_8
    cvss = NezhaCyberBountyMcp::Report::CVSS.new("CVSS:3.1/AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:H")
    assert_in_delta 9.8, cvss.score, 0.001
    assert_equal "严重", cvss.severity
  end

  def test_xss_vector_scores_6_1
    cvss = NezhaCyberBountyMcp::Report::CVSS.new("CVSS:3.1/AV:N/AC:L/PR:N/UI:R/S:C/C:L/I:L/A:N")
    assert_in_delta 6.1, cvss.score, 0.001
    assert_equal "中危", cvss.severity
  end

  def test_prefix_optional
    cvss = NezhaCyberBountyMcp::Report::CVSS.new("AV:N/AC:L/PR:L/UI:N/S:U/C:H/I:N/A:N")
    assert_in_delta 6.5, cvss.score, 0.001
  end

  def test_invalid_metric_raises
    assert_raises(NezhaCyberBountyMcp::ToolError) do
      NezhaCyberBountyMcp::Report::CVSS.new("CVSS:3.1/AV:X/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:H")
    end
  end

  def test_missing_metric_raises
    assert_raises(NezhaCyberBountyMcp::ToolError) do
      NezhaCyberBountyMcp::Report::CVSS.new("CVSS:3.1/AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H")
    end
  end
end
