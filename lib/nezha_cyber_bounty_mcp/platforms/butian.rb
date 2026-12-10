# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    # 补天漏洞响应平台（公益 SRC / 企业 SRC 聚合）。
    class Butian < Base
      configure(
        name: :butian,
        display_name: "补天漏洞响应平台",
        kind: :marketplace,
        homepage: "https://www.butian.net/",
        submit_url: "https://www.butian.net/",
        login_mode: :manual,
        submit_mode: :bridge,
        cookie_domains: [".butian.net", "www.butian.net"],
        login_note: "补天登录通常带图形验证码与风控，必须在浏览器手动登录，再由扩展同步 Cookie（含 HttpOnly）。",
        submit_hint: "登录补天后点击顶部「提交漏洞」，先选择公益 SRC 或企业 SRC 项目，再按表单填写。",
        form_fields: {
          "title" => "漏洞名称",
          "asset" => "所属项目/域名",
          "vuln_class" => "漏洞类型",
          "severity" => "危害等级",
          "summary" => "漏洞简述",
          "steps" => "复现步骤",
          "impact" => "漏洞影响",
          "remediation" => "修复建议",
          "evidence" => "证明截图/请求记录"
        },
        notes: [
          "补天对重复漏洞敏感，提交前先在平台搜索同厂商历史漏洞。",
          "公益 SRC 仅接受授权范围内、可复现且影响明确的漏洞。",
          "禁止使用 DDoS、压力测试或任何破坏性验证手段。"
        ]
      )
    end
  end
end
