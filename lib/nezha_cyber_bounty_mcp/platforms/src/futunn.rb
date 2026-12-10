# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    module Src
      # 富途安全应急响应中心（Futunn SRC）
      class Futunn < Base
        configure(
          name: :futunn,
          display_name: "富途安全应急响应中心（Futunn SRC）",
          kind: :src,
          homepage: "https://security.futunn.com/",
          submit_url: "https://security.futunn.com/",
          login_mode: :manual,
          submit_mode: :bridge,
          cookie_domains: [".futunn.com", "security.futunn.com"],
          login_note: "富途登录需要账号，请在浏览器手动登录后同步登录态。",
          submit_hint: "登录后进入「提交漏洞」，选择对应业务。",
          notes: ["证券/行情/交易系统需谨慎验证，禁止真实交易。", "禁止 DDoS/压力测试。"]
        )
      end
    end
  end
end
