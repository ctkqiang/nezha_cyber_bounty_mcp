# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    module Src
      # 京东安全应急响应中心（JSRC）。
      class Jd < Base
        configure(
          name: :jd,
          display_name: "京东安全应急响应中心（JSRC）",
          kind: :src,
          homepage: "https://jsrc.jd.com/",
          submit_url: "https://jsrc.jd.com/",
          login_mode: :manual,
          submit_mode: :bridge,
          cookie_domains: [".jd.com", "jsrc.jd.com"],
          login_note: "JSRC 登录使用京东账号，请在浏览器手动登录后同步登录态。",
          submit_hint: "登录 JSRC 后进入「提交漏洞」，选择对应业务。",
          notes: ["京东物流/金融/零售业务归属不同，提交前确认。", "禁止 DDoS/压力测试。"]
        )
      end
    end
  end
end
