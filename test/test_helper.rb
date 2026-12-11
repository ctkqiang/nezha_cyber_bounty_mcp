# frozen_string_literal: true

$LOAD_PATH.unshift File.expand_path("../lib", __dir__)
require "nezha_cyber_bounty_mcp"

require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "json"
require "net/http"
require "stringio"

module TestHelpers
  # 在临时目录里构建一个完整 App，避免污染真实 ~/.nezha-cyber-bounty-mcp。
  # offensive: true 时按 full-offensive 模式运行（默认关闭，覆盖原有普通模式测试）。
  def with_app(port: 0, offensive: false)
    Dir.mktmpdir("nezha-test") do |dir|
      previous_port = ENV["NEZHA_BRIDGE_PORT"]
      previous_passphrase = ENV["NEZHA_VAULT_PASSPHRASE"]
      previous_copy = ENV["NEZHA_COPY_CONFIG"]
      previous_offensive = ENV["NEZHA_FULL_OFFENSIVE"]
      ENV["NEZHA_BRIDGE_PORT"] = port.to_s
      ENV.delete("NEZHA_VAULT_PASSPHRASE")
      ENV["NEZHA_COPY_CONFIG"] = "off"
      ENV["NEZHA_FULL_OFFENSIVE"] = offensive ? "1" : "0"
      config = NezhaCyberBountyMcp::Config.new(home: dir)
      app = NezhaCyberBountyMcp::App.new(config: config)
      yield app, dir
    ensure
      app&.bridge&.stop
      ENV["NEZHA_BRIDGE_PORT"] = previous_port
      ENV["NEZHA_VAULT_PASSPHRASE"] = previous_passphrase if previous_passphrase
      ENV["NEZHA_COPY_CONFIG"] = previous_copy
      if previous_offensive.nil?
        ENV.delete("NEZHA_FULL_OFFENSIVE")
      else
        ENV["NEZHA_FULL_OFFENSIVE"] = previous_offensive
      end
    end
  end

  def authorize_scope!(app, domains: ["example.com"], exclusions: [], expires_at: nil)
    app.scope.authorize!(
      statement: "我确认已获得目标所有者的书面授权，测试范围仅限 #{domains.join('、')}",
      domains: domains,
      exclusions: exclusions,
      expires_at: expires_at
    )
  end

  def valid_report_input(overrides = {})
    {
      "platform" => "butian",
      "asset" => "example.com 订单服务",
      "target_url" => "https://api.example.com/orders/1001",
      "title" => "example.com 订单接口存在 IDOR 可读取他人订单",
      "vuln_class" => "IDOR",
      "severity" => "中危",
      "cvss_vector" => "CVSS:3.1/AV:N/AC:L/PR:L/UI:N/S:U/C:H/I:N/A:N",
      "summary" => "订单详情接口仅校验登录态，未校验订单归属，攻击者可枚举订单号读取他人订单信息。",
      "steps" => "1. 登录测试账号 A，访问 https://api.example.com/orders/1001 获取自己的订单。\n" \
                 "2. 将订单号替换为账号 B 的 1002，重放 GET 请求。\n" \
                 "3. 响应 200 并返回账号 B 的订单号、手机号与收货地址。",
      "impact" => "可读取任意用户的订单详情与手机号、地址等个人信息，涉及全量订单数据。",
      "evidence" => "Burp 请求/响应记录见附件截图，PII 已打码。",
      "remediation" => "服务端按订单归属做对象级鉴权，并增加租户隔离。"
    }.merge(overrides)
  end

  def create_valid_report(app)
    authorize_scope!(app)
    app.builder.build(valid_report_input)
  end
end
