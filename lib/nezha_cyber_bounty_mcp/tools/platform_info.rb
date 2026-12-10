# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class PlatformInfo < Base
      tool(
        name: "platform_info",
        description: "查看某个平台的完整信息：登录方式、提交入口、表单字段、注意事项与是否支持邮件提交。",
        input_schema: Schema.object(
          {
            "platform" => Schema.string("平台标识，例如 butian、cnvd、tencent、xiaomi、kuaishou、alibaba、bytedance 等")
          },
          required: %w[platform]
        )
      )

      def perform(args)
        platform = find_platform!(args)
        platform.to_h.merge("ok" => true, "guardrail" => GUARDRAIL)
      end
    end
  end
end
