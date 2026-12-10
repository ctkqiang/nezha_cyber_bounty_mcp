# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    module Src
      # 唯品会安全应急响应中心（VIP SRC）
      class Vip < Base
        configure(
          name: :vip,
          display_name: "唯品会安全应急响应中心（VIP SRC）",
          kind: :src,
          homepage: "https://sec.vip.com/",
          submit_url: "https://sec.vip.com/",
          login_mode: :manual,
          submit_mode: :bridge,
          cookie_domains: [".vip.com", "sec.vip.com"],
          login_note: "唯品会登录需要账号，请在浏览器手动登录后同步登录态。",
          submit_hint: "登录后进入「提交漏洞」，选择对应业务。",
          notes: ["电商/金融/物流资产需分开确认。", "禁止 DDoS/压力测试。"]
        )
      end
    end
  end
end
