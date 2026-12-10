# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    module Src
      # 理想汽车安全应急响应中心（Li Auto SRC）
      class LiAuto < Base
        configure(
          name: :lixiang,
          display_name: "理想汽车安全应急响应中心（Li Auto SRC）",
          kind: :src,
          homepage: "https://security.lixiang.com/",
          submit_url: "https://security.lixiang.com/",
          login_mode: :manual,
          submit_mode: :bridge,
          cookie_domains: [".lixiang.com", "security.lixiang.com"],
          login_note: "理想汽车登录需要账号，请在浏览器手动登录后同步登录态。",
          submit_hint: "登录后进入「提交漏洞」，选择对应业务。",
          notes: ["车机/App/云服务资产需分开确认。", "禁止 DDoS/压力测试。"]
        )
      end
    end
  end
end
