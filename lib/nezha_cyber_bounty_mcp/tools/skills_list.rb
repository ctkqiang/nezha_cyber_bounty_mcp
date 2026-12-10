# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class SkillsList < Base
      tool(
        name: "skills_list",
        description: "列出 lib/nezha_cyber_bounty_mcp/skills/ 下的全部技能文件（漏洞方法论、报告规范、总则），返回 id、标题、适用平台与标签。",
        input_schema: Schema.object({})
      )

      def perform(_args)
        skills = app.skills.index
        {
          "ok" => true,
          "skills_dir" => app.skills.dir,
          "count" => skills.size,
          "skills" => skills
        }
      end
    end
  end
end
