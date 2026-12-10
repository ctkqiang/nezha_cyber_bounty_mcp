# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    module Src
      # 58同城安全应急响应中心（58 SRC）
      class FiftyEight < Base
        configure(
          name: :"58",
          display_name: "58同城安全应急响应中心（58 SRC）",
          kind: :src,
          homepage: "https://security.58.com/",
          submit_url: "https://security.58.com/",
          login_mode: :manual,
          submit_mode: :bridge,
          cookie_domains: [".58.com", "security.58.com"],
          login_note: "58 登录需要账号，请在浏览器手动登录后同步登录态。",
          submit_hint: "登录后进入「提交漏洞」，选择对应业务。",
          notes: ["招聘/房产/本地服务资产归属不同。", "禁止 DDoS/压力测试。"]
        )
      end
    end
  end
end
