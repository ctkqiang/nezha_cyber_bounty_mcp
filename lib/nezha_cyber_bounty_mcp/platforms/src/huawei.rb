# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    module Src
      # 华为安全奖励计划（Huawei SRC）。
      class Huawei < Base
        configure(
          name: :huawei,
          display_name: "华为安全奖励计划（Huawei SRC）",
          kind: :src,
          homepage: "https://bugbounty.huawei.com/",
          submit_url: "https://bugbounty.huawei.com/",
          login_mode: :manual,
          submit_mode: :bridge,
          cookie_domains: [".huawei.com", "bugbounty.huawei.com"],
          login_note: "华为账号登录通常带验证码，请在浏览器手动登录后同步登录态。",
          submit_hint: "登录后进入「提交漏洞」，选择对应产品线。",
          notes: ["终端/IoT/云产品线规则不同，注意选择正确项目。", "禁止 DDoS/压力测试。"]
        )
      end
    end
  end
end
