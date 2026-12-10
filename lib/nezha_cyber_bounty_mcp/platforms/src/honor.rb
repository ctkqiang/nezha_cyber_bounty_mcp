# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    module Src
      # 荣耀安全应急响应中心（HONOR SRC）
      class Honor < Base
        configure(
          name: :honor,
          display_name: "荣耀安全应急响应中心（HONOR SRC）",
          kind: :src,
          homepage: "https://security.honor.com/",
          submit_url: "https://security.honor.com/",
          login_mode: :manual,
          submit_mode: :bridge,
          cookie_domains: [".honor.com", "security.honor.com"],
          login_note: "荣耀登录需要账号，请在浏览器手动登录后同步登录态。",
          submit_hint: "登录后进入「提交漏洞」，选择对应产品线。",
          notes: ["终端/IoT/云服务资产需分开确认。", "禁止 DDoS/压力测试。"]
        )
      end
    end
  end
end
