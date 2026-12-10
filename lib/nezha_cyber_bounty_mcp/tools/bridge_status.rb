# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class BridgeStatus < Base
      tool(
        name: "bridge_status",
        description: "查看浏览器桥接状态、端点、待处理命令与最近命令记录（不展示完整 token）。",
        input_schema: Schema.object({})
      )

      def perform(_args)
        snapshot = app.bridge.snapshot
        {
          "ok" => true,
          "running" => snapshot["running"],
          "endpoint" => snapshot["endpoint"],
          "token_masked" => Support::Redactor.mask(app.bridge.token),
          "token_file" => snapshot["token_file"],
          "pending_commands" => snapshot["pending_commands"],
          "recent_commands" => snapshot["commands"].map do |command|
            {
              "id" => command["id"],
              "type" => command["type"],
              "status" => command["status"],
              "created_at" => command["created_at"],
              "completed_at" => command["completed_at"]
            }
          end
        }
      end
    end
  end
end
