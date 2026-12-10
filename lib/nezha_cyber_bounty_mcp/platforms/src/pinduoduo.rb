# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    module Src
      # 拼多多安全应急响应中心（PDD SRC）
      class Pinduoduo < Base
        configure(
          name: :pinduoduo,
          display_name: "拼多多安全应急响应中心（PDD SRC）",
          kind: :src,
          homepage: "https://security.pinduoduo.com/",
          submit_url: "https://security.pinduoduo.com/",
          login_mode: :manual,
          submit_mode: :bridge,
          cookie_domains: [".pinduoduo.com", "security.pinduoduo.com"],
          login_note: "拼多多登录需要账号，请在浏览器手动登录后同步登录态。",
          submit_hint: "登录后进入「提交漏洞」，选择对应业务。",
          notes: ["电商/多多买菜/跨境业务归属不同。", "禁止 DDoS/压力测试。"]
        )
      end
    end
  end
end
