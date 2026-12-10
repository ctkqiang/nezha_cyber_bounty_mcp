# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    module Src
      # 网易安全应急响应中心（NSRC）。
      class Netease < Base
        configure(
          name: :netease,
          display_name: "网易安全应急响应中心（NSRC）",
          kind: :src,
          homepage: "https://security.163.com/",
          submit_url: "https://security.163.com/",
          login_mode: :manual,
          submit_mode: :bridge,
          cookie_domains: [".163.com", ".netease.com", "security.163.com"],
          login_note: "NSRC 登录使用网易账号，请在浏览器手动登录后同步登录态。",
          submit_hint: "登录 NSRC 后进入「提交漏洞」，选择对应业务。",
          notes: ["游戏/邮箱/云音乐等业务归属不同。", "禁止 DDoS/压力测试。"]
        )
      end
    end
  end
end
