# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    module Src
      # 百度安全应急响应中心（BSRC）。
      class Baidu < Base
        configure(
          name: :baidu,
          display_name: "百度安全应急响应中心（BSRC）",
          kind: :src,
          homepage: "https://bsrc.baidu.com/",
          submit_url: "https://bsrc.baidu.com/",
          login_mode: :manual,
          submit_mode: :bridge,
          cookie_domains: [".baidu.com", "bsrc.baidu.com"],
          login_note: "BSRC 登录使用百度账号，请在浏览器手动登录后同步登录态。",
          submit_hint: "登录 BSRC 后进入「提交漏洞」，选择对应业务。",
          notes: ["百度系业务注意区分搜索/智能云/自动驾驶等资产。", "禁止 DDoS/压力测试。"]
        )
      end
    end
  end
end
