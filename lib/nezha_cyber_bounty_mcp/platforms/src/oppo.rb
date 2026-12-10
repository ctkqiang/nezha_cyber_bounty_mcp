# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    module Src
      # OPPO 安全应急响应中心（OSRC）。
      class Oppo < Base
        configure(
          name: :oppo,
          display_name: "OPPO 安全应急响应中心（OSRC）",
          kind: :src,
          homepage: "https://security.oppo.com/",
          submit_url: "https://security.oppo.com/",
          login_mode: :manual,
          submit_mode: :bridge,
          cookie_domains: [".oppo.com", "security.oppo.com"],
          login_note: "OSRC 登录使用 OPPO 账号，请在浏览器手动登录后同步登录态。",
          submit_hint: "登录 OSRC 后进入「提交漏洞」，选择对应业务。",
          notes: ["终端/互联网服务资产需分开确认。", "禁止 DDoS/压力测试。"]
        )
      end
    end
  end
end
