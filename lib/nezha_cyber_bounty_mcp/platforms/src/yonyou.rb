# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    module Src
      # 用友安全应急响应中心（Yonyou SRC）
      class Yonyou < Base
        configure(
          name: :yonyou,
          display_name: "用友安全应急响应中心（Yonyou SRC）",
          kind: :src,
          homepage: "https://security.yonyou.com/",
          submit_url: "https://security.yonyou.com/",
          login_mode: :manual,
          submit_mode: :bridge,
          cookie_domains: [".yonyou.com", "security.yonyou.com"],
          login_note: "用友登录需要账号，请在浏览器手动登录后同步登录态。",
          submit_hint: "登录后进入「提交漏洞」，选择对应产品线。",
          notes: ["ERP/云服务/行业产品资产需分开确认。", "禁止 DDoS/压力测试。"]
        )
      end
    end
  end
end
