# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class PlatformList < Base
      tool(
        name: "platform_list",
        description: "列出内置支持的中国漏洞平台：补天、CNVD、腾讯/小米/快手等企业 SRC，以及各平台的登录与提交方式。",
        input_schema: Schema.object(
          {
            "kind" => Schema.string("按类型过滤", enum: %w[marketplace cnvd src], default: nil)
          }
        )
      )

      def perform(args)
        kind = args["kind"]
        platforms = if kind
                      Platforms::Registry.all.select { |platform| platform.kind.to_s == kind }
                    else
                      Platforms::Registry.all
                    end
        {
          "ok" => true,
          "count" => platforms.size,
          "platforms" => platforms.map do |platform|
            {
              "name" => platform.name,
              "display_name" => platform.display_name,
              "kind" => platform.kind.to_s,
              "homepage" => platform.homepage,
              "login_mode" => platform.login_mode.to_s,
              "submit_mode" => platform.submit_mode.to_s
            }
          end,
          "guardrail" => GUARDRAIL
        }
      end
    end
  end
end
