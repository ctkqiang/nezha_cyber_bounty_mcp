# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    module Src
      # 小米安全中心（MiSRC）。
      class Xiaomi < Base
        configure(
          name: :xiaomi,
          display_name: "小米安全中心（MiSRC）",
          kind: :src,
          homepage: "https://sec.xiaomi.com/",
          submit_url: "https://sec.xiaomi.com/",
          login_mode: :manual,
          submit_mode: :bridge,
          cookie_domains: [".xiaomi.com", "sec.xiaomi.com"],
          login_note: "MiSRC 登录需要小米账号，请在浏览器手动登录后同步登录态。",
          submit_hint: "登录 MiSRC 后进入「提交漏洞」，选择对应业务项目。",
          notes: ["小米业务覆盖 IoT/手机/云，注意区分资产归属。", "禁止 DDoS/压力测试。"]
        )
      end
    end
  end
end
