# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    module Src
      # 东方财富安全应急响应中心（Eastmoney SRC）
      class Eastmoney < Base
        configure(
          name: :eastmoney,
          display_name: "东方财富安全应急响应中心（Eastmoney SRC）",
          kind: :src,
          homepage: "https://security.eastmoney.com/",
          submit_url: "https://security.eastmoney.com/",
          login_mode: :manual,
          submit_mode: :bridge,
          cookie_domains: [".eastmoney.com", "security.eastmoney.com"],
          login_note: "东方财富登录需要账号，请在浏览器手动登录后同步登录态。",
          submit_hint: "登录后进入「提交漏洞」，选择对应业务。",
          notes: ["证券/基金/资讯资产归属不同。", "禁止 DDoS/压力测试。"]
        )
      end
    end
  end
end
