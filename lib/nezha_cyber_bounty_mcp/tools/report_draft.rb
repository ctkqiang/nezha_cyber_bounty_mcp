# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class ReportDraft < Base
      tool(
        name: "report_draft",
        description: "创建中文漏洞报告草稿（自动计算 CVSS、关联技能、生成去重指纹并加密无关地落库）。创建后必须调用 report_validate。",
        input_schema: Schema.object(
          {
            "platform" => Schema.string("提交平台：butian/cnvd/tencent/xiaomi/kuaishou 等"),
            "asset" => Schema.string("受影响资产或业务名称"),
            "title" => Schema.string("漏洞标题（资产 + 漏洞类型 + 影响，禁止“疑似”等模糊表述）"),
            "vuln_class" => Schema.string("漏洞类型，例如 SQL 注入、IDOR、SSRF、越权访问、业务逻辑"),
            "summary" => Schema.string("漏洞概述（3-5 句，说明成因与触发点）"),
            "steps" => Schema.string("复现步骤（编号步骤 + 请求/响应细节）"),
            "impact" => Schema.string("漏洞影响（可达到的具体后果）"),
            "target_url" => Schema.string("目标 URL/域名，用于授权范围核对与去重"),
            "severity" => Schema.string("人工定级", enum: %w[低危 中危 高危 严重]),
            "cvss_vector" => Schema.string("CVSS 3.1 向量（可选，例如 CVSS:3.1/AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:H）"),
            "remediation" => Schema.string("修复建议（可留空，默认给出通用建议）"),
            "evidence" => Schema.string("证据说明（请求记录、截图、日志；禁止 TODO）"),
            "parameter" => Schema.string("可选：涉及的参数名，用于去重指纹"),
            "goal_id" => Schema.string("可选：关联目标编号，创建后自动挂到该目标"),
            "frameworks" => Schema.array("可选：要包含的安全框架", items: { "type" => "string" }, default: %w[mitre stride pasta owasp nist])
          },
          required: %w[platform asset title vuln_class summary steps impact]
        )
      )

      def perform(args)
        report = app.builder.build(args)
        app.goals.attach_report(args["goal_id"], report["id"]) if args["goal_id"]
        {
          "ok" => true,
          "report" => report,
          "preview_markdown" => Report::Rendering.render(report),
          "next_step" => "调用 report_validate（参数 report_id=#{report['id']}）进行七道门校验。",
          "guardrail" => GUARDRAIL
        }
      end
    end
  end
end
