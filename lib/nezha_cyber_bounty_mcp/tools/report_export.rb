# frozen_string_literal: true

require "fileutils"

module NezhaCyberBountyMcp
  module Tools
    class ReportExport < Base
      tool(
        name: "report_export",
        description: "将报告导出为 Markdown 或 email 草稿（.eml）到本地 exports 目录，供 CNVD 邮件通道或人工归档。不会自动发送邮件。",
        input_schema: Schema.object(
          {
            "report_id" => Schema.string("报告编号"),
            "format" => Schema.string("导出格式", enum: %w[markdown email], default: "markdown")
          },
          required: %w[report_id]
        )
      )

      def perform(args)
        report_id = require_arg!(args, "report_id")
        format = args.fetch("format", "markdown")
        report = app.reports.load(report_id)
        platform = Platforms::Registry.find!(report["platform"])

        content, extension = case format
                             when "email"
                               [Report::Rendering.email(report), "eml"]
                             else
                               [Report::Rendering.render(report), "md"]
                             end

        if format == "email" && !platform.supports_email
          raise ToolError, "#{platform.display_name} 未配置邮件提交，请改用 markdown 或平台表单。"
        end

        FileUtils.mkdir_p(app.config.exports_dir, mode: 0o700)
        path = File.join(app.config.exports_dir, "#{report_id}.#{extension}")
        File.write(path, content)
        File.chmod(0o600, path)
        {
          "ok" => true,
          "report_id" => report_id,
          "format" => format,
          "path" => path,
          "bytes" => content.bytesize,
          "note" => format == "email" ? "已生成 .eml 草稿，请人工核对收件人与内容后再发送。" : "已导出 Markdown。"
        }
      end
    end
  end
end
