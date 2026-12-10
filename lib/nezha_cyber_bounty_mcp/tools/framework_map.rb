# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class FrameworkMap < Base
      tool(
        name: "framework_map",
        description: "把漏洞类型映射到 MITRE ATT&CK、STRIDE、PASTA、OWASP Top 10 2021、NIST CSF 2.0 / SP 800-115；不提供漏洞类别时返回目录。",
        input_schema: Schema.object(
          {
            "vuln_class" => Schema.string("漏洞类型，例如 sqli、xss、ssrf、idor、rce、business-logic"),
            "framework" => Schema.string("只看某个框架", enum: %w[all mitre stride pasta owasp nist], default: "all")
          }
        )
      )

      def perform(args)
        mapper = Frameworks::Mapper.new
        vuln_class = args["vuln_class"].to_s.strip
        if vuln_class.empty?
          return {
            "ok" => true,
            "frameworks" => Frameworks::Mapper::FRAMEWORKS,
            "classes" => mapper.list,
            "note" => "传入 vuln_class 获取映射。"
          }
        end

        framework = args.fetch("framework", "all")
        mapped = mapper.map(vuln_class, frameworks: [framework])
        raise ToolError, "未找到漏洞类型映射：#{vuln_class}" unless mapped

        mapped.merge("ok" => true, "note" => "框架映射用于威胁建模与报告补充，不替代人工判断。")
      end
    end
  end
end
