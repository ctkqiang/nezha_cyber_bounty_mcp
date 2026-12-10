# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    module Src
      # 哔哩哔哩安全应急响应中心（BILISRC）
      class Bilibili < Base
        configure(
          name: :bilibili,
          display_name: "哔哩哔哩安全应急响应中心（BILISRC）",
          kind: :src,
          homepage: "https://security.bilibili.com/",
          submit_url: "https://security.bilibili.com/",
          login_mode: :manual,
          submit_mode: :bridge,
          cookie_domains: [".bilibili.com", "security.bilibili.com"],
          login_note: "B 站登录需要账号，请在浏览器手动登录后同步登录态。",
          submit_hint: "登录后进入「提交漏洞」，选择对应业务线。",
          notes: ["主站/直播/游戏/漫画资产归属不同。", "禁止 DDoS/压力测试。"]
        )
      end
    end
  end
end
