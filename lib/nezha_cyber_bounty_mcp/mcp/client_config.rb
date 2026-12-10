# frozen_string_literal: true

require "json"
require "rbconfig"

module NezhaCyberBountyMcp
  module MCP
    # 生成可直接粘贴到 MCP 客户端的配置片段。
    # 只包含本机路径、运行目录与日志级别，不包含任何凭证。
    class ClientConfig
      SERVER_KEY = "nezha-cyber-bounty"

      def initialize(config:, log_level: "trace")
        @config = config
        @log_level = log_level
      end

      def command
        RbConfig.ruby
      end

      def executable
        @config.exe_path
      end

      def arguments
        [executable, "mcp"]
      end

      def env
        {
          "NEZHA_HOME" => @config.home,
          "NEZHA_LOG_LEVEL" => @log_level
        }
      end

      def server_entry
        {
          "command" => command,
          "args" => arguments,
          "env" => env
        }
      end

      def claude_config
        { "mcpServers" => { SERVER_KEY => server_entry } }
      end

      def opencode_config
        {
          "mcp" => {
            SERVER_KEY => {
              "type" => "local",
              "command" => [command, *arguments],
              "enabled" => true
            }
          }
        }
      end

      def claude_json
        JSON.pretty_generate(claude_config)
      end

      def opencode_json
        JSON.pretty_generate(opencode_config)
      end

      # 单行 JSON，适合日志与剪贴板。
      def claude_one_line
        JSON.generate(claude_config)
      end

      def opencode_one_line
        JSON.generate(opencode_config)
      end

      def to_h
        {
          "command" => command,
          "args" => arguments,
          "env" => env,
          "claude" => claude_config,
          "opencode" => opencode_config
        }
      end
    end
  end
end
