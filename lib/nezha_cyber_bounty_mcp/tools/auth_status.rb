# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class AuthStatus < Base
      tool(
        name: "auth_status",
        description: "查看各平台的登录状态：是否已保存凭证、是否已导入浏览器登录态（Cookie）、最近同步时间。不会返回任何敏感值。",
        input_schema: Schema.object(
          { "platform" => Schema.string("只看某个平台（可留空查看全部）") }
        )
      )

      def perform(args)
        target = args["platform"].to_s.strip
        platforms = target.empty? ? Platforms::Registry.all : [find_platform!(args)]
        keys = app.vault.keys
        bridge_running = app.bridge.running?

        rows = platforms.map do |platform|
          credentials = safe_fetch("credentials:#{platform.name}")
          session = safe_fetch("session:#{platform.name}")
          {
            "platform" => platform.name,
            "display_name" => platform.display_name,
            "manual_login_required" => platform.manual_login_required?,
            "login_mode" => platform.login_mode.to_s,
            "submit_mode" => platform.submit_mode.to_s,
            "has_credentials" => !credentials.nil?,
            "credentials_username" => credentials ? Support::Redactor.mask(credentials["username"]) : nil,
            "has_session" => !session.nil?,
            "cookie_count" => session ? Array(session["cookies"]).size : 0,
            "session_imported_at" => session&.fetch("imported_at", nil),
            "session_source" => session&.fetch("source", nil),
            "login_note" => platform.login_note
          }
        end

        {
          "ok" => true,
          "bridge_running" => bridge_running,
          "vault_keys" => keys.size,
          "platforms" => rows,
          "next_step" => if bridge_running
                           "浏览器扩展已可同步登录态：先在浏览器手动登录，再点扩展的「同步登录态」。"
                         else
                           "桥接未启动。先调用 bridge_start，再安装浏览器扩展并同步登录态。"
                         end
        }
      end

      private

      def safe_fetch(key)
        app.vault.fetch(key)
      rescue VaultError
        nil
      end
    end
  end
end
