# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    module Src
      # 360 安全应急响应中心（360 SRC）。
      class ThreeSixty < Base
        configure(
          name: :"360",
          display_name: "360 安全应急响应中心（360 SRC）",
          kind: :src,
          homepage: "https://src.360.cn/",
          submit_url: "https://src.360.cn/",
          login_mode: :manual,
          submit_mode: :bridge,
          cookie_domains: [".360.cn", "src.360.cn"],
          login_note: "360 SRC 登录使用 360 账号，请在浏览器手动登录后同步登录态。",
          submit_hint: "登录 360 SRC 后进入「提交漏洞」，选择对应业务。",
          notes: ["区分 360 企业安全与个人产品资产。", "禁止 DDoS/压力测试。"]
        )
      end
    end
  end
end
