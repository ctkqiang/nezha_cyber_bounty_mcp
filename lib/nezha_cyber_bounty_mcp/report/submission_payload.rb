# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Report
    # 生成提交包：既供内置浏览器扩展填表，也供外部浏览器 MCP 消费。
    class SubmissionPayload
      def initialize(platform:, report:)
        @platform = platform
        @report = report
      end

      def build(auto_submit: false)
        {
          "kind" => "nezha_report_fill",
          "report_id" => @report["id"],
          "platform" => @platform.name,
          "platform_display" => @platform.display_name,
          "submit_url" => @platform.submit_url,
          "homepage" => @platform.homepage,
          "auto_submit" => auto_submit,
          "field_labels" => @platform.form_fields,
          "values" => {
            "title" => @report["title"],
            "asset" => @report["asset"],
            "vuln_class" => @report["vuln_class"],
            "severity" => @report["severity"],
            "summary" => @report["summary"],
            "steps" => @report["steps"],
            "impact" => @report["impact"],
            "remediation" => @report["remediation"],
            "evidence" => @report["evidence"]
          },
          "instructions" => [
            "在已登录 #{@platform.display_name} 的浏览器标签页中打开 #{@platform.submit_url}。",
            "按「#{@platform.submit_hint}」进入提交表单。",
            "扩展会用中文标签匹配表单字段并填充，请人工复核后再提交。",
            "提交成功后扩展会把回执同步到 MCP；若未自动回传，可在提交后调用 submit_status 手工确认。",
            "禁止在复现步骤中出现 DDoS/流量工具命令。"
          ],
          "guardrail" => Guards::BanList::GUARDRAIL_TEXT
        }
      end
    end
  end
end
