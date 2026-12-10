# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    module Src
      # 快手安全应急响应中心（KSRC）。
      class Kuaishou < Base
        configure(
          name: :kuaishou,
          display_name: "快手安全应急响应中心（KSRC）",
          kind: :src,
          homepage: "https://security.kuaishou.com/",
          submit_url: "https://security.kuaishou.com/",
          login_mode: :manual,
          submit_mode: :bridge,
          cookie_domains: [".kuaishou.com", "security.kuaishou.com"],
          login_note: "KSRC 登录需要快手账号，请在浏览器手动登录后同步登录态。",
          submit_hint: "登录 KSRC 后进入「提交漏洞」，按业务线选择项目。",
          notes: ["注意区分快手主站、极速版与海外业务资产。", "禁止 DDoS/压力测试。"]
        )
      end
    end
  end
end
