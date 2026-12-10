# frozen_string_literal: true

require "test_helper"

class TestScopeGuard < Minitest::Test
  include TestHelpers

  def test_requires_authorization_phrase
    with_app do |app, _dir|
      assert_raises(NezhaCyberBountyMcp::ScopeError) do
        app.scope.authorize!(statement: "我随便测试一下", domains: ["example.com"])
      end
      refute app.scope.authorized?
    end
  end

  def test_authorizes_and_matches_subdomains
    with_app do |app, _dir|
      authorize_scope!(app, domains: ["example.com", "*.foo.cn"])
      assert app.scope.authorized?
      assert app.scope.in_scope?("https://api.example.com/orders")
      assert app.scope.in_scope?("example.com")
      assert app.scope.in_scope?("a.foo.cn")
      refute app.scope.in_scope?("example.com.evil.com")
      refute app.scope.in_scope?("evil.com")
    end
  end

  def test_exclusions_override
    with_app do |app, _dir|
      authorize_scope!(app, domains: ["example.com"], exclusions: ["admin.example.com"])
      refute app.scope.in_scope?("admin.example.com")
      assert app.scope.in_scope?("api.example.com")
      assert_raises(NezhaCyberBountyMcp::ScopeError) { app.scope.assert_authorized!("admin.example.com") }
    end
  end

  def test_expired_scope_is_not_authorized
    with_app do |app, _dir|
      authorize_scope!(app, expires_at: "2020-01-01T00:00:00Z")
      refute app.scope.authorized?
      assert_raises(NezhaCyberBountyMcp::ScopeError) { app.scope.assert_authorized! }
    end
  end

  def test_ip_scope
    with_app do |app, _dir|
      authorize_scope!(app, domains: ["10.0.0.5"])
      assert app.scope.in_scope?("http://10.0.0.5:8080/admin")
      refute app.scope.in_scope?("http://10.0.0.6/")
    end
  end
end
