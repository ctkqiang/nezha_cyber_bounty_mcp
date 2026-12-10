# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class AuthImportSession < Base
      tool(
        name: "auth_import_session",
        description: "导入用户手动登录后获得的 Cookie 登录态并加密保存。推荐通过浏览器扩展自动同步；也可粘贴 Cookie 头。工具绝不返回 Cookie 值。",
        input_schema: Schema.object(
          {
            "platform" => Schema.string("平台标识"),
            "cookies" => Schema.array(
              "Cookie 数组，元素为 {name, value, domain?} 或 \"name=value\" 字符串",
              items: { "type" => ["object", "string"] }
            ),
            "cookie_header" => Schema.string("可选：原始 Cookie 请求头，例如 a=1; b=2"),
            "csrf" => Schema.string("可选：表单 CSRF token（若平台需要）"),
            "user_agent" => Schema.string("可选：登录时浏览器 UA"),
            "source_url" => Schema.string("可选：登录后页面 URL")
          },
          required: %w[platform]
        )
      )

      def perform(args)
        platform = find_platform!(args)
        cookies = normalize_cookies(args["cookies"], args["cookie_header"])
        raise ToolError, "Cookie 为空。请先在浏览器手动登录，再用扩展同步或粘贴 Cookie 头。" if cookies.empty?

        record = {
          "type" => "session",
          "platform" => platform.name,
          "cookies" => cookies,
          "cookie_header" => args["cookie_header"].to_s,
          "csrf" => args["csrf"].to_s,
          "user_agent" => args["user_agent"].to_s,
          "source_url" => args["source_url"].to_s,
          "imported_at" => clock,
          "source" => "manual_import"
        }
        app.vault.store("session:#{platform.name}", record)
        {
          "ok" => true,
          "platform" => platform.name,
          "cookie_count" => cookies.size,
          "cookie_names" => cookies.map { |cookie| cookie["name"] },
          "imported_at" => record["imported_at"],
          "stored" => true,
          "note" => "登录态已加密保存。提交时优先使用浏览器扩展在你已登录的浏览器中填表。"
        }
      end

      private

      def normalize_cookies(raw_cookies, cookie_header)
        cookies = Array(raw_cookies).filter_map do |item|
          case item
          when Hash
            name = item["name"] || item[:name]
            next if name.nil? || name.to_s.empty?

            {
              "name" => name.to_s,
              "value" => (item["value"] || item[:value]).to_s,
              "domain" => (item["domain"] || item[:domain]).to_s,
              "path" => (item["path"] || item[:path] || "/").to_s,
              "secure" => !!(item["secure"] || item[:secure]),
              "httpOnly" => !!(item["httpOnly"] || item[:httpOnly])
            }
          when String
            name, value = item.split("=", 2)
            next if name.nil? || name.strip.empty?

            { "name" => name.strip, "value" => value.to_s.strip, "domain" => "", "path" => "/" }
          end
        end

        header = cookie_header.to_s
        unless header.empty?
          header.split(";").each do |pair|
            name, value = pair.split("=", 2)
            next if name.nil? || name.strip.empty?

            cookies << { "name" => name.strip, "value" => value.to_s.strip, "domain" => "", "path" => "/" }
          end
        end

        cookies.uniq { |cookie| cookie["name"] }
      end
    end
  end
end
