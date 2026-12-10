# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    module Src
      # 小红书安全应急响应中心（XHSRC）
      class Xiaohongshu < Base
        configure(
          name: :xiaohongshu,
          display_name: "小红书安全应急响应中心（XHSRC）",
          kind: :src,
          homepage: "https://security.xiaohongshu.com/",
          submit_url: "https://security.xiaohongshu.com/",
          login_mode: :manual,
          submit_mode: :bridge,
          cookie_domains: [".xiaohongshu.com", "security.xiaohongshu.com"],
          login_note: "小红书登录需要账号，请在浏览器手动登录后同步登录态。",
          submit_hint: "登录后进入「提交漏洞」，按业务线选择项目。",
          notes: ["社区/电商/商业化资产需分开确认。", "禁止 DDoS/压力测试。"]
        )
      end
    end
  end
end
