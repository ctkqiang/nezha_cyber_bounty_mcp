# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    # 国家信息安全漏洞共享平台（CNVD）。
    class Cnvd < Base
      configure(
        name: :cnvd,
        display_name: "国家信息安全漏洞共享平台（CNVD）",
        kind: :cnvd,
        homepage: "https://www.cnvd.org.cn/",
        submit_url: "https://www.cnvd.org.cn/",
        login_mode: :manual,
        submit_mode: :bridge,
        supports_email: true,
        cookie_domains: [".cnvd.org.cn", "www.cnvd.org.cn"],
        login_note: "CNVD 需注册并登录后提交，登录态请手动完成后由扩展同步。",
        submit_hint: "登录 CNVD 后进入「漏洞上报」页面按表单提交；也可用 report_export(format=email) 生成 .eml 邮件草稿，走官方邮件通道。",
        form_fields: {
          "title" => "漏洞名称",
          "asset" => "受影响系统/厂商",
          "vuln_class" => "漏洞类型",
          "severity" => "危害级别",
          "summary" => "漏洞描述",
          "steps" => "漏洞复现步骤",
          "impact" => "影响范围与危害",
          "remediation" => "修复建议",
          "evidence" => "证明与参考链接"
        },
        notes: [
          "CNVD 要求报告可独立复现，扫描器原始输出不能直接作为报告。",
          "需要写明受影响版本、网络暴露面与前置条件。",
          "仅提交授权范围内发现的漏洞；禁止 DDoS/压力测试类验证。"
        ]
      )
    end
  end
end
