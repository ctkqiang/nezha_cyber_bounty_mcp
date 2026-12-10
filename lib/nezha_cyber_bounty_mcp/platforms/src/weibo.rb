# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    module Src
      # 微博安全应急响应中心（WSRC）
      class Weibo < Base
        configure(
          name: :weibo,
          display_name: "微博安全应急响应中心（WSRC）",
          kind: :src,
          homepage: "https://security.weibo.com/",
          submit_url: "https://security.weibo.com/",
          login_mode: :manual,
          submit_mode: :bridge,
          cookie_domains: [".weibo.com", ".sina.com.cn", "security.weibo.com"],
          login_note: "微博登录需要微博账号，请在浏览器手动登录后同步登录态。",
          submit_hint: "登录后进入「提交漏洞」，选择对应业务。",
          notes: ["微博与新浪关联资产需确认归属。", "禁止 DDoS/压力测试。"]
        )
      end
    end
  end
end
