# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class BridgeStop < Base
      tool(
        name: "bridge_stop",
        description: "停止本地浏览器桥接服务。已加密保存的登录态与报告不受影响。",
        input_schema: Schema.object({})
      )

      def perform(_args)
        was_running = app.bridge.running?
        app.bridge.stop
        {
          "ok" => true,
          "was_running" => was_running,
          "running" => app.bridge.running?,
          "note" => was_running ? "桥接已停止。浏览器扩展将无法领取新命令。" : "桥接本来就没有运行。"
        }
      end
    end
  end
end
