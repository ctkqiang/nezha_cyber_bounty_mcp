# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    module Src
      # 滴滴安全应急响应中心（DSRC）。
      class Didi < Base
        configure(
          name: :didi,
          display_name: "滴滴安全应急响应中心（DSRC）",
          kind: :src,
          homepage: "https://sec.didichuxing.com/",
          submit_url: "https://sec.didichuxing.com/",
          login_mode: :manual,
          submit_mode: :bridge,
          cookie_domains: [".didiglobal.com", ".didichuxing.com", "sec.didichuxing.com"],
          login_note: "DSRC 登录使用滴滴账号，请在浏览器手动登录后同步登录态。",
          submit_hint: "登录 DSRC 后进入「提交漏洞」，选择对应业务。",
          notes: ["出行/金融/国际化业务分属不同项目。", "禁止 DDoS/压力测试。"]
        )
      end
    end
  end
end
