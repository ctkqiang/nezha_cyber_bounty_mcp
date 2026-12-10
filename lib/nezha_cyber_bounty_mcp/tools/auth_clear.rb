# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class AuthClear < Base
      tool(
        name: "auth_clear",
        description: "清除某个平台保存的凭证和/或登录态。提交完成后建议清除登录态。",
        input_schema: Schema.object(
          {
            "platform" => Schema.string("平台标识"),
            "target" => Schema.string("清除范围", enum: %w[session credentials all], default: "all")
          },
          required: %w[platform]
        )
      )

      def perform(args)
        platform = find_platform!(args)
        target = args.fetch("target", "all")
        keys = case target
               when "session" then ["session:#{platform.name}"]
               when "credentials" then ["credentials:#{platform.name}"]
               else ["session:#{platform.name}", "credentials:#{platform.name}"]
               end

        deleted = keys.select { |key| app.vault.exist?(key) }
        deleted.each { |key| app.vault.delete(key) }
        {
          "ok" => true,
          "platform" => platform.name,
          "deleted" => deleted,
          "note" => deleted.empty? ? "没有可清除的数据。" : "已清除加密存储中的对应记录。"
        }
      end
    end
  end
end
