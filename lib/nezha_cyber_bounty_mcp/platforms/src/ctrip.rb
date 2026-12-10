# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    module Src
      # 携程安全应急响应中心（Ctrip SRC）
      class Ctrip < Base
        configure(
          name: :ctrip,
          display_name: "携程安全应急响应中心（Ctrip SRC）",
          kind: :src,
          homepage: "https://sec.ctrip.com/",
          submit_url: "https://sec.ctrip.com/",
          login_mode: :manual,
          submit_mode: :bridge,
          cookie_domains: [".ctrip.com", "sec.ctrip.com"],
          login_note: "携程登录需要携程账号，请在浏览器手动登录后同步登录态。",
          submit_hint: "登录后进入「提交漏洞」，按业务线选择项目。",
          notes: ["OTA/酒店/机票业务归属不同，提交前确认。", "禁止 DDoS/压力测试。"]
        )
      end
    end
  end
end
