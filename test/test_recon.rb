# frozen_string_literal: true

require "test_helper"
require "uri"

class FakeHttp
  attr_reader :calls

  def initialize(response)
    @response = response
    @calls = []
  end

  def get_json(url, headers: {})
    @calls << { method: :get, url: url, headers: headers }
    @response
  end

  def post_json(url, body:, headers: {})
    @calls << { method: :post, url: url, body: body, headers: headers }
    @response
  end
end

class TestRecon < Minitest::Test
  include TestHelpers

  def credentials(app)
    NezhaCyberBountyMcp::Recon::Credentials.new(vault: app.vault)
  end

  def test_fofa_search_encodes_query_and_maps_fields
    with_app do |app, _dir|
      credentials(app).set("fofa", { "email" => "user@example.com", "key" => "fofa-secret" })
      fake = FakeHttp.new({
                            "error" => false,
                            "size" => 1,
                            "results" => [%w[example.com 1.2.3.4 443 Example example.com]]
                          })
      service = NezhaCyberBountyMcp::Recon::Fofa.new(vault: app.vault, http: fake)
      result = service.search(query: 'domain="example.com"', size: 10, fields: "host,ip,port,title,domain")

      assert result["ok"]
      assert_equal 1, result["size"]
      assert_equal "example.com", result["results"].first["host"]
      call = fake.calls.first
      assert_equal :get, call[:method]
      query = URI.decode_www_form(URI(call[:url]).query).to_h
      assert_equal 'domain="example.com"', query["qbase64"].unpack1("m0")
      assert_equal "user@example.com", query["email"]
      assert_equal "10", query["size"]
    end
  end

  def test_fofa_api_error_is_readable
    with_app do |app, _dir|
      credentials(app).set("fofa", { "email" => "user@example.com", "key" => "fofa-secret" })
      fake = FakeHttp.new({ "error" => true, "errmsg" => "invalid query" })
      service = NezhaCyberBountyMcp::Recon::Fofa.new(vault: app.vault, http: fake)
      error = assert_raises(NezhaCyberBountyMcp::ToolError) { service.search(query: "bad") }
      assert_includes error.message, "FOFA API 错误"
    end
  end

  def test_censys_platform_uses_bearer_and_org_header
    with_app do |app, _dir|
      credentials(app).set("censys", {
                             "token" => "censys-pat",
                             "org_id" => "org-123",
                             "mode" => "platform"
                           })
      fake = FakeHttp.new({
                            "result" => {
                              "hits" => [{ "host" => "example.com" }],
                              "total_hits" => 1,
                              "next_page_token" => "next"
                            }
                          })
      service = NezhaCyberBountyMcp::Recon::Censys.new(vault: app.vault, http: fake)
      result = service.search(query: "host.services.port: 443", size: 25)

      assert_equal "platform", result["mode"]
      assert_equal 1, result["size"]
      assert_equal 1, result["total"]
      call = fake.calls.first
      assert_equal :post, call[:method]
      assert_includes call[:url], "organization_id=org-123"
      assert_equal "Bearer censys-pat", call[:headers]["Authorization"]
      assert_equal "org-123", call[:headers]["X-Organization-ID"]
      assert_equal 25, call[:body]["page_size"]
    end
  end

  def test_censys_legacy_uses_basic_auth
    with_app do |app, _dir|
      credentials(app).set("censys", {
                             "id" => "api-id",
                             "secret" => "api-secret",
                             "mode" => "legacy"
                           })
      fake = FakeHttp.new({ "result" => { "hits" => [{ "ip" => "1.2.3.4" }], "total" => 1 } })
      service = NezhaCyberBountyMcp::Recon::Censys.new(vault: app.vault, http: fake)
      result = service.search(query: "services.port: 443", size: 5, kind: "hosts")

      assert_equal "legacy", result["mode"]
      assert_equal 1, result["size"]
      call = fake.calls.first
      assert_equal :get, call[:method]
      assert_includes call[:url], "per_page=5"
      expected = "Basic #{['api-id:api-secret'].pack('m0')}"
      assert_equal expected, call[:headers]["Authorization"]
    end
  end

  def test_credentials_are_masked_and_clearable
    with_app do |app, _dir|
      status = credentials(app).set("fofa", { "email" => "user@example.com", "key" => "fofa-secret" })
      assert status["configured"]
      refute_equal "fofa-secret", status["key"]
      assert_includes status["key"], "*"

      assert credentials(app).clear("fofa")["deleted"]
      refute credentials(app).status["fofa"]["configured"]
    end
  end

  def test_tools_report_missing_credentials_without_leaking
    with_app do |app, _dir|
      authorize_scope!(app)
      result = app.tools.call("fofa_search", { "query" => 'domain="example.com"' })
      assert result["isError"]
      assert_includes result["content"].first["text"], "未配置 FOFA API"

      result = app.tools.call("censys_search", { "query" => "host.services.port: 443" })
      assert result["isError"]
      assert_includes result["content"].first["text"], "未配置 Censys API"
    end
  end

  def test_recon_tools_registered
    with_app do |app, _dir|
      %w[fofa_search censys_search recon_auth_set recon_auth_status recon_auth_clear].each do |name|
        assert app.tools.names.include?(name), "missing #{name}"
      end
    end
  end
end
