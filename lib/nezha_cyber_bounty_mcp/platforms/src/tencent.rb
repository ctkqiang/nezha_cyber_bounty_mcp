# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    module Src
      # 腾讯安全应急响应中心（TSRC）。
      class Tencent < Base
        configure(
          name: :tencent,
          display_name: "腾讯安全应急响应中心（TSRC）",
          kind: :src,
          homepage: "https://security.tencent.com/",
          submit_url: "https://security.tencent.com/",
          login_mode: :manual,
          submit_mode: :bridge,
          cookie_domains: [".tencent.com", "security.tencent.com"],
          login_note: "TSRC 登录需要账号并可能触发 2FA，请在浏览器手动登录后同步登录态。",
          submit_hint: "登录 TSRC 后进入「提交漏洞」，按业务归属选择对应项目。",
          notes: ["腾讯各业务线有独立评分规则，提交前确认资产归属。", "禁止 DDoS/压力测试。"]
        )
      end
    end
  end
end
