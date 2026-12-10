# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class AuthLogin < Base
      tool(
        name: "auth_login",
        description: "保存用户提供的平台账号密码（AES-256-GCM 本地加密，可选不落盘）。注意：补天、CNVD 与各企业 SRC 均有验证码/风控/2FA，本工具不会自动登录，仍需浏览器手动登录后再同步登录态。",
        input_schema: Schema.object(
          {
            "platform" => Schema.string("平台标识，例如 butian、cnvd、tencent"),
            "username" => Schema.string("平台账号（手机号/邮箱/用户名）"),
            "password" => Schema.string("平台密码（仅本地加密保存，绝不外发）"),
            "store" => Schema.boolean("是否加密保存凭证（默认 true；false 则仅本回合使用说明，不落盘）", default: true)
          },
          required: %w[platform username password]
        )
      )

      def perform(args)
        platform = find_platform!(args)
        username = require_arg!(args, "username")
        password = require_arg!(args, "password")
        store = args.fetch("store", true)

        if store
          app.vault.store("credentials:#{platform.name}", {
                            "type" => "credentials",
                            "platform" => platform.name,
                            "username" => username,
                            "password" => password,
                            "stored_at" => clock,
                            "note" => "仅用于本地记录；不用于自动登录。"
                          })
        end

        {
          "ok" => true,
          "platform" => platform.name,
          "username" => Support::Redactor.mask(username),
          "stored" => store,
          "manual_login_required" => platform.manual_login_required?,
          "login_note" => platform.login_note,
          "next_steps" => [
            "1. 在浏览器打开 #{platform.homepage} 并手动完成登录（含验证码/2FA）。",
            "2. 调用 bridge_start 启动本地桥接，或在扩展配置好之后直接点「同步登录态」。",
            "3. 调用 auth_import_session 或由扩展自动同步 Cookie。",
            "注意：本 MCP 不实现、也不会尝试自动登录或绕过验证码。"
          ],
          "guardrail" => GUARDRAIL
        }
      end
    end
  end
end
