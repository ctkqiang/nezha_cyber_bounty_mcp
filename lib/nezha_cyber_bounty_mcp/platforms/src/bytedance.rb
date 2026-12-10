# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    module Src
      # 字节跳动安全响应中心（ByteSRC）。
      class Bytedance < Base
        configure(
          name: :bytedance,
          display_name: "字节跳动安全响应中心（ByteSRC）",
          kind: :src,
          homepage: "https://security.bytedance.com/",
          submit_url: "https://security.bytedance.com/",
          login_mode: :manual,
          submit_mode: :bridge,
          cookie_domains: [".bytedance.com", "security.bytedance.com", ".douyin.com", ".feishu.cn"],
          login_note: "ByteSRC 登录使用字节账号，请在浏览器手动登录后同步登录态。",
          submit_hint: "登录 ByteSRC 后进入「提交漏洞」，选择对应业务。",
          notes: ["抖音/飞书/火山引擎等资产分属不同项目。", "禁止 DDoS/压力测试。"]
        )
      end
    end
  end
end
