# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class SkillRead < Base
      tool(
        name: "skill_read",
        description: "读取指定技能的完整中文内容（测试思路、高危信号、报告要点、平台规范）。测试或写报告前应先读对应技能。",
        input_schema: Schema.object(
          { "id" => Schema.string("技能 id（文件名，不含 .md），例如 sqli、ssrf、report-writing") },
          required: %w[id]
        )
      )

      def perform(args)
        id = require_arg!(args, "id")
        skill = app.skills.fetch!(id)
        meta = skill["meta"]
        <<~MARKDOWN
          # 技能：#{meta['title']}

          - id：#{skill['id']}
          - 适用平台：#{Array(meta['platforms']).join('、')}
          - 严重性参考：#{meta['severity_hint']}
          - 标签：#{Array(meta['tags']).join('、')}
          - 来源文件：#{skill['path']}
          #{meta['source'] ? "- 原始来源：#{meta['source']}" : ''}
          #{meta['license'] ? "- 许可证：#{meta['license']}" : ''}
          #{meta['author'] ? "- 作者：#{meta['author']}" : ''}

          ---

          #{skill['body']}

          ---

          > #{GUARDRAIL}
        MARKDOWN
      end
    end
  end
end
