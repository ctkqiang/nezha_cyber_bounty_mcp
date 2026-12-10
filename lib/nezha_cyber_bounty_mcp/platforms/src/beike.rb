# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    module Src
      # 贝壳安全应急响应中心（Beike SRC）
      class Beike < Base
        configure(
          name: :beike,
          display_name: "贝壳安全应急响应中心（Beike SRC）",
          kind: :src,
          homepage: "https://security.ke.com/",
          submit_url: "https://security.ke.com/",
          login_mode: :manual,
          submit_mode: :bridge,
          cookie_domains: [".ke.com", "security.ke.com"],
          login_note: "贝壳登录需要账号，请在浏览器手动登录后同步登录态。",
          submit_hint: "登录后进入「提交漏洞」，选择对应业务。",
          notes: ["房产/家装/租赁业务需分开确认。", "禁止 DDoS/压力测试。"]
        )
      end
    end
  end
end
