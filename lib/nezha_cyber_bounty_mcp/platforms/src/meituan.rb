# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    module Src
      # 美团安全应急响应中心（MSRC）。
      class Meituan < Base
        configure(
          name: :meituan,
          display_name: "美团安全应急响应中心（MSRC）",
          kind: :src,
          homepage: "https://security.meituan.com/",
          submit_url: "https://security.meituan.com/",
          login_mode: :manual,
          submit_mode: :bridge,
          cookie_domains: [".meituan.com", "security.meituan.com", ".dianping.com"],
          login_note: "MSRC 登录使用美团账号，请在浏览器手动登录后同步登录态。",
          submit_hint: "登录 MSRC 后进入「提交漏洞」，选择对应业务。",
          notes: ["点评/外卖/单车等业务归属不同项目。", "禁止 DDoS/压力测试。"]
        )
      end
    end
  end
end
