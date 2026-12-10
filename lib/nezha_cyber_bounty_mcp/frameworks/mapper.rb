# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Frameworks
    # 把漏洞类别映射到 MITRE / STRIDE / PASTA / OWASP / NIST。
    class Mapper
      FRAMEWORKS = %w[mitre stride pasta owasp nist].freeze

      def map(vuln_class, frameworks: nil)
        entry = Catalog.find(vuln_class)
        return nil unless entry

        selected = normalize_frameworks(frameworks)
        mapped = {
          "vuln_class" => vuln_class.to_s,
          "display" => entry["display"],
          "frameworks" => {}
        }

        if selected.include?("mitre")
          mapped["frameworks"]["mitre"] = {
            "tactics" => Array(entry["mitre"]["tactics"]).map { |id| Catalog.tactic(id) },
            "techniques" => Array(entry["mitre"]["techniques"]).map { |id| Catalog.technique(id) }
          }
        end

        if selected.include?("stride")
          mapped["frameworks"]["stride"] = Array(entry["stride"]).map do |id|
            { "id" => id, "name" => Catalog::STRIDE.fetch(id, id) }
          end
        end

        if selected.include?("pasta")
          mapped["frameworks"]["pasta"] = Array(entry["pasta"]).map do |stage|
            { "stage" => stage, "name" => Catalog::PASTA.fetch(stage, "阶段 #{stage}") }
          end
        end

        if selected.include?("owasp")
          mapped["frameworks"]["owasp"] = {
            "edition" => "2021",
            "items" => Array(entry["owasp"]).map do |id|
              { "id" => id, "name" => Catalog::OWASP.fetch(id, "N/A（该框架不直接覆盖）") }
            end
          }
        end

        if selected.include?("nist")
          mapped["frameworks"]["nist"] = {
            "csf" => Array(entry["nist_csf"]).map do |id|
              { "id" => id, "name" => Catalog::NIST_CSF.fetch(id, id) }
            end,
            "sp_800_115" => Array(entry["nist_800_115"])
          }
        end

        mapped
      end

      def list
        Catalog.list
      end

      private

      def normalize_frameworks(frameworks)
        values = Array(frameworks).map { |item| item.to_s.downcase.strip }.reject(&:empty?)
        values = FRAMEWORKS if values.empty? || values.include?("all")
        invalid = values - FRAMEWORKS
        raise ToolError, "未知框架：#{invalid.join('、')}，可选：#{FRAMEWORKS.join('/')}" unless invalid.empty?

        values
      end
    end
  end
end
