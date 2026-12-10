# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    module Src
      # 阿里巴巴安全响应中心（ASRC）。
      class Alibaba < Base
        configure(
          name: :alibaba,
          display_name: "阿里巴巴安全响应中心（ASRC）",
          kind: :src,
          homepage: "https://security.alibaba.com/",
          submit_url: "https://security.alibaba.com/",
          login_mode: :manual,
          submit_mode: :bridge,
          cookie_domains: [".alibaba.com", "security.alibaba.com", ".alipay.com", ".taobao.com"],
          login_note: "ASRC 登录使用阿里账号，请在浏览器手动登录后同步登录态。",
          submit_hint: "登录 ASRC 后进入「提交漏洞」，选择对应业务。",
          notes: ["阿里系业务线复杂，注意资产归属（淘宝/支付宝/阿里云等）。", "禁止 DDoS/压力测试。"]
        )
      end
    end
  end
end
