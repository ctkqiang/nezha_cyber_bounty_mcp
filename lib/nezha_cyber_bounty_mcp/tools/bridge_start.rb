# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    class BridgeStart < Base
      tool(
        name: "bridge_start",
        description: "启动本地浏览器桥接服务（仅监听 127.0.0.1），供 Chrome/Edge 扩展或浏览器 MCP 领取填表、同步登录态、回传提交回执等命令。",
        input_schema: Schema.object({})
      )

      def perform(_args)
        already_running = app.bridge.running?
        app.bridge.start unless already_running
        {
          "ok" => true,
          "already_running" => already_running,
          "endpoint" => app.bridge.endpoint,
          "token" => app.bridge.token,
          "token_file" => app.config.bridge_token_path,
          "extension_setup" => [
            "1. 打开 chrome://extensions，启用「开发者模式」，选择「加载已解压的扩展程序」，指向本项目的 extension/ 目录。",
            "2. 点击扩展图标，填入 Endpoint（#{app.bridge.endpoint}）与 Token。",
            "3. 在浏览器手动登录补天/CNVD/SRC，点击「同步登录态」；之后 MCP 的 submit_prepare / submit_confirm 会把表单填充任务推送到扩展。",
            "4. 如果你使用其它浏览器自动化 MCP（如 Chrome DevTools MCP），可以直接消费 submit_prepare 返回的 browser_payload，自行执行填表。"
          ],
          "security" => "桥接仅绑定回环地址，所有接口除 /health 外都要求 Bearer Token；token 以 0600 权限保存在本地。"
        }
      end
    end
  end
end
