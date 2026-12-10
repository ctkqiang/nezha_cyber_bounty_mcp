# frozen_string_literal: true

require "test_helper"

class TestNezhaCyberBountyMcp < Minitest::Test
  include TestHelpers

  def test_that_it_has_a_version_number
    refute_nil ::NezhaCyberBountyMcp::VERSION
  end

  def test_builds_app_without_touching_real_home
    with_app do |app, dir|
      assert_instance_of NezhaCyberBountyMcp::App, app
      assert_equal File.expand_path(dir), app.config.home
      assert app.tools.names.include?("scope_status")
    end
  end

  def test_platform_registry_covers_requested_platforms
    with_app do |_app, _dir|
      names = NezhaCyberBountyMcp::Platforms::Registry.names.map(&:to_s)
      %w[butian cnvd tencent xiaomi kuaishou ctrip bilibili xiaohongshu pinduoduo honor dji lixiang webank futunn eastmoney beike 58 sina wps yonyou].each do |platform|
        assert_includes names, platform
      end
      assert_operator NezhaCyberBountyMcp::Platforms::Registry.size, :>=, 33
      assert_includes NezhaCyberBountyMcp::Platforms::Registry.all.map(&:kind), :src
    end
  end
end
