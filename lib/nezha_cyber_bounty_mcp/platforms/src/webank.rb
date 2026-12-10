# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    module Src
      # 微众银行安全应急响应中心（WeBank SRC）
      class Webank < Base
        configure(
          name: :webank,
          display_name: "微众银行安全应急响应中心（WeBank SRC）",
          kind: :src,
          homepage: "https://security.webank.com/",
          submit_url: "https://security.webank.com/",
          login_mode: :manual,
          submit_mode: :bridge,
          cookie_domains: [".webank.com", "security.webank.com"],
          login_note: "微众银行登录需要账号，请在浏览器手动登录后同步登录态。",
          submit_hint: "登录后进入「提交漏洞」，选择对应业务。",
          notes: ["金融业务仅做非破坏性验证，禁止触碰真实资金。", "禁止 DDoS/压力测试。"]
        )
      end
    end
  end
end
