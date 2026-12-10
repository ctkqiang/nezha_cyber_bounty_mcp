# frozen_string_literal: true

require "test_helper"

class TestBrowserBridge < Minitest::Test
  include TestHelpers

  def http_get(endpoint, path, token: nil, wait: nil)
    uri = URI("#{endpoint}#{path}")
    uri.query = URI.encode_www_form("wait" => wait) if wait
    request = Net::HTTP::Get.new(uri)
    request["Authorization"] = "Bearer #{token}" if token
    Net::HTTP.start(uri.host, uri.port, read_timeout: 10) { |http| http.request(request) }
  end

  def http_post(endpoint, path, body, token: nil)
    uri = URI("#{endpoint}#{path}")
    request = Net::HTTP::Post.new(uri)
    request["Content-Type"] = "application/json"
    request["Authorization"] = "Bearer #{token}" if token
    request.body = JSON.generate(body)
    Net::HTTP.start(uri.host, uri.port, read_timeout: 10) { |http| http.request(request) }
  end

  def test_health_and_auth
    with_app do |app, _dir|
      app.bridge.start
      endpoint = app.bridge.endpoint

      health = http_get(endpoint, "/health")
      assert_equal "200", health.code
      assert JSON.parse(health.body)["ok"]

      unauthorized = http_post(endpoint, "/command", {})
      assert_equal "401", unauthorized.code

      authorized = http_get(endpoint, "/command", token: app.bridge.token, wait: 0.1)
      assert_equal "204", authorized.code
    ensure
      app.bridge.stop
    end
  end

  def test_session_sync_stores_cookies_encrypted
    with_app do |app, dir|
      app.bridge.start
      response = http_post(
        app.bridge.endpoint,
        "/session",
        {
          "platform" => "butian",
          "cookies" => [
            { "name" => "PHPSESSID", "value" => "cookie-secret", "domain" => ".butian.net", "httpOnly" => true }
          ],
          "user_agent" => "Mozilla/5.0 test"
        },
        token: app.bridge.token
      )
      assert_equal "200", response.code
      body = JSON.parse(response.body)
      assert_equal 1, body["cookie_count"]

      record = app.vault.fetch("session:butian")
      assert_equal "cookie-secret", record["cookies"].first["value"]
      refute_includes File.read(File.join(dir, "vault.json")), "cookie-secret"
    ensure
      app.bridge.stop
    end
  end

  def test_command_push_poll_and_complete
    with_app do |app, _dir|
      app.bridge.start
      command = app.bridge.push_command(type: "open_tab", payload: { "url" => "https://www.butian.net/" })

      polled = http_get(app.bridge.endpoint, "/command", token: app.bridge.token, wait: 1)
      assert_equal "200", polled.code
      body = JSON.parse(polled.body)
      assert_equal command.id, body["id"]
      assert_equal "open_tab", body["type"]

      completed = http_post(
        app.bridge.endpoint,
        "/command_result",
        { "id" => command.id, "ok" => true, "detail" => "已打开" },
        token: app.bridge.token
      )
      assert_equal "200", completed.code
      assert_equal :done, app.bridge.queue.find(command.id).status
    ensure
      app.bridge.stop
    end
  end

  def test_submission_proof_marks_report_submitted
    with_app do |app, _dir|
      authorize_scope!(app)
      report = app.builder.build(valid_report_input)
      app.bridge.start

      response = http_post(
        app.bridge.endpoint,
        "/submission_proof",
        { "report_id" => report["id"], "platform" => "butian", "url" => "https://www.butian.net/detail", "receipt" => "补天已受理" },
        token: app.bridge.token
      )
      assert_equal "200", response.code

      stored = app.reports.load(report["id"])
      assert_equal "submitted", stored["status"]
      assert_equal "补天已受理", stored["submission"]["receipt"]
    ensure
      app.bridge.stop
    end
  end

  def test_unknown_route_returns_404
    with_app do |app, _dir|
      app.bridge.start
      response = http_get(app.bridge.endpoint, "/nope")
      assert_equal "404", response.code
    ensure
      app.bridge.stop
    end
  end
end
