# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    module Src
      # 大疆安全应急响应中心（DJI SRC）
      class Dji < Base
        configure(
          name: :dji,
          display_name: "大疆安全应急响应中心（DJI SRC）",
          kind: :src,
          homepage: "https://security.dji.com/",
          submit_url: "https://security.dji.com/",
          login_mode: :manual,
          submit_mode: :bridge,
          cookie_domains: [".dji.com", "security.dji.com"],
          login_note: "大疆登录需要账号，请在浏览器手动登录后同步登录态。",
          submit_hint: "登录后进入「提交漏洞」，选择对应业务。",
          notes: ["无人机/云平台/行业应用资产归属不同。", "禁止 DDoS/压力测试。"]
        )
      end
    end
  end
end
