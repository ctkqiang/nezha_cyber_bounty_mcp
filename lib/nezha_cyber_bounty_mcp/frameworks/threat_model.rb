# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Frameworks
    # 生成中文威胁建模文档：STRIDE / PASTA / OWASP Top 10 / MITRE / NIST。
    class ThreatModel
      def initialize(mapper: Mapper.new)
        @mapper = mapper
      end

      def generate(asset:, platform: nil, frameworks: nil, notes: nil)
        selected = normalize(frameworks)
        lines = []
        lines << "# 威胁建模：#{asset}"
        lines << ""
        lines << "| 字段 | 内容 |"
        lines << "| --- | --- |"
        lines << "| 资产 | #{asset} |"
        lines << "| 平台 | #{platform || '未指定'} |"
        lines << "| 框架 | #{selected.join('、')} |"
        lines << "| 生成时间 | #{Time.now.utc.iso8601} |"
        lines << ""
        lines << "> 仅限书面授权范围。威胁建模是分析活动，不代表可以执行攻击；BAN=DDoS。"
        lines << ""

        lines.concat(stride_section) if selected.include?("stride")
        lines.concat(pasta_section) if selected.include?("pasta")
        lines.concat(owasp_section) if selected.include?("owasp")
        lines.concat(mitre_section) if selected.include?("mitre")
        lines.concat(nist_section) if selected.include?("nist")
        lines.concat(order_section) if selected.any?
        lines << "## 备注" << "" << notes.to_s if notes && !notes.to_s.strip.empty?

        {
          "asset" => asset,
          "platform" => platform,
          "frameworks" => selected,
          "markdown" => lines.join("\n"),
          "generated_at" => Time.now.utc.iso8601
        }
      end

      private

      def normalize(frameworks)
        values = Array(frameworks).map { |item| item.to_s.downcase.strip }.reject(&:empty?)
        values = Mapper::FRAMEWORKS if values.empty? || values.include?("all")
        invalid = values - Mapper::FRAMEWORKS
        raise ToolError, "未知框架：#{invalid.join('、')}" unless invalid.empty?

        values
      end

      def stride_section
        rows = Catalog::STRIDE.map do |id, name|
          question = {
            "S" => "攻击者能否冒充用户/服务？", "T" => "数据或配置能否被篡改？",
            "R" => "操作能否被抵赖/审计缺失？", "I" => "敏感数据是否会泄露？",
            "D" => "可用性是否会被破坏？", "E" => "能否获得更高权限？"
          }.fetch(id)
          [id, name, question]
        end
        section("STRIDE 分析", ["类别", "名称", "关键问题"], rows)
      end

      def pasta_section
        rows = Catalog::PASTA.map do |stage, name|
          output = {
            1 => "业务目标、合规边界、授权范围",
            2 => "域名/API/App/云资产清单",
            3 => "组件、数据流、信任边界",
            4 => "STRIDE/MITRE 威胁清单",
            5 => "OWASP/技能库验证项",
            6 => "攻击树与最小 PoC 路径",
            7 => "影响、可能性、报告优先级"
          }.fetch(stage)
          [stage.to_s, name, output]
        end
        section("PASTA 七阶段", ["阶段", "名称", "产出"], rows)
      end

      def owasp_section
        rows = Catalog::OWASP.map { |id, name| [id, name, owasp_examples(id).join('、')] }
        section("OWASP Top 10（2021）", ["编号", "类别", "常见对应"], rows)
      end

      def owasp_examples(id)
        Catalog::CLASSES.select { |_key, entry| Array(entry["owasp"]).include?(id) }
                        .values.map { |entry| entry["display"] }
      end

      def mitre_section
        rows = []
        seen = {}
        Catalog::CLASSES.each_value do |entry|
          tactics = Array(entry.dig("mitre", "tactics")).map { |id| Catalog.tactic(id)["name"] }.join("、")
          Array(entry.dig("mitre", "techniques")).each do |technique_id|
            next if seen[technique_id]

            seen[technique_id] = true
            technique = Catalog.technique(technique_id)
            rows << [technique["id"], technique["name"], tactics]
          end
        end
        section("MITRE ATT&CK 技术映射", ["技术 ID", "技术", "战术"], rows)
      end

      def nist_section
        lines = []
        lines << "## NIST CSF 2.0"
        lines << ""
        lines << "| 功能 | 名称 | 本项目对应动作 |"
        lines << "| --- | --- | --- |"
        actions = {
          "GV" => "授权范围、合规边界、风险接受",
          "ID" => "资产清单、平台归属、技能计划",
          "PR" => "最小权限、输入校验、修复建议",
          "DE" => "日志、监控、异常请求检测",
          "RS" => "漏洞响应、报告与回执",
          "RC" => "修复验证、回归、复盘"
        }
        Catalog::NIST_CSF.each do |id, name|
          lines << "| #{id} | #{name} | #{actions.fetch(id)} |"
        end
        lines << ""
        lines << "## NIST SP 800-115 测试阶段"
        lines << ""
        lines << "| 阶段 | 本项目对应 |"
        lines << "| --- | --- |"
        phase_map = {
          "Planning" => "scope_set / threat_model / pentest_plan",
          "Discovery" => "FOFA / Censys / 手工资产梳理",
          "Attack" => "授权范围内的最小化验证",
          "Reporting" => "report_draft / report_validate / submit_*"
        }
        Catalog::NIST_800_115.each { |phase| lines << "| #{phase} | #{phase_map.fetch(phase)} |" }
        lines << ""
        lines
      end

      def order_section
        [
          "## 建议测试顺序",
          "",
          "1. 确认书面授权与排除项（`scope_set` / `scope_check`）。",
          "2. 读取技能库并生成计划（`pentest_plan`）。",
          "3. 被动资产梳理（`fofa_search` / `censys_search`），不向目标发流量。",
          "4. 身份与会话（认证绕过、JWT/OAuth、2FA）。",
          "5. 访问控制（IDOR/BOLA、越权、未授权访问）。",
          "6. 输入验证（注入、XSS、SSRF、上传、反序列化、XXE）。",
          "7. 业务逻辑（金额、优惠券、订单、竞态）。",
          "8. 证据固定 → `report_draft` → `report_validate`。",
          "9. 人工确认提交（`submit_confirm`），回执归档。",
          ""
        ]
      end

      def section(title, headers, rows)
        lines = ["## #{title}", ""]
        lines << "| #{headers.join(' | ')} |"
        lines << "| #{headers.map { '---' }.join(' | ')} |"
        rows.each { |row| lines << "| #{row.join(' | ')} |" }
        lines << ""
        lines
      end
    end
  end
end
