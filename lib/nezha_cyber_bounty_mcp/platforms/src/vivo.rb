# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    module Src
      # vivo 安全应急响应中心（vSRC）。
      class Vivo < Base
        configure(
          name: :vivo,
          display_name: "vivo 安全应急响应中心（vSRC）",
          kind: :src,
          homepage: "https://security.vivo.com.cn/",
          submit_url: "https://security.vivo.com.cn/",
          login_mode: :manual,
          submit_mode: :bridge,
          cookie_domains: [".vivo.com.cn", ".vivo.com", "security.vivo.com.cn"],
          login_note: "vSRC 登录使用 vivo 账号，请在浏览器手动登录后同步登录态。",
          submit_hint: "登录 vSRC 后进入「提交漏洞」，选择对应业务。",
          notes: ["终端/互联网服务资产需分开确认。", "禁止 DDoS/压力测试。"]
        )
      end
    end
  end
end
