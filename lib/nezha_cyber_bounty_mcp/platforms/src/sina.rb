# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    module Src
      # 新浪安全应急响应中心（Sina SRC）
      class Sina < Base
        configure(
          name: :sina,
          display_name: "新浪安全应急响应中心（Sina SRC）",
          kind: :src,
          homepage: "https://security.sina.com.cn/",
          submit_url: "https://security.sina.com.cn/",
          login_mode: :manual,
          submit_mode: :bridge,
          cookie_domains: [".sina.com.cn", "security.sina.com.cn"],
          login_note: "新浪登录需要账号，请在浏览器手动登录后同步登录态。",
          submit_hint: "登录后进入「提交漏洞」，选择对应业务。",
          notes: ["门户/微博/金融关联资产需确认归属。", "禁止 DDoS/压力测试。"]
        )
      end
    end
  end
end
