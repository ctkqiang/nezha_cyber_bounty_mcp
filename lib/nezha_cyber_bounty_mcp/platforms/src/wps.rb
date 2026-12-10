# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    module Src
      # 金山办公安全应急响应中心（WPS SRC）
      class Wps < Base
        configure(
          name: :wps,
          display_name: "金山办公安全应急响应中心（WPS SRC）",
          kind: :src,
          homepage: "https://security.wps.cn/",
          submit_url: "https://security.wps.cn/",
          login_mode: :manual,
          submit_mode: :bridge,
          cookie_domains: [".wps.cn", ".wps.com", "security.wps.cn"],
          login_note: "WPS 登录需要账号，请在浏览器手动登录后同步登录态。",
          submit_hint: "登录后进入「提交漏洞」，选择对应产品线。",
          notes: ["客户端/云文档/企业服务需分开确认。", "禁止 DDoS/压力测试。"]
        )
      end
    end
  end
end
