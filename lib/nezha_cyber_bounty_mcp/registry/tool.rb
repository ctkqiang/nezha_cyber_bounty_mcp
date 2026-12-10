# frozen_string_literal: true

require "json"

module NezhaCyberBountyMcp
  module Registry
    # 工具基类：
    #   - 通过类级 DSL tool 注册名称、中文描述与 JSON Schema；
    #   - 统一入口做封禁动作检查（BAN=DDoS）；
    #   - 统一输出 MCP content 结构，异常转成中文可读错误。
    class Tool
      class << self
        attr_reader :tool_name, :tool_description, :tool_input_schema

        def tool(name:, description:, input_schema:)
          @tool_name = name
          @tool_description = description
          @tool_input_schema = input_schema
          Tools::ALL << self unless Tools::ALL.include?(self)
        end
      end

      attr_reader :app

      def initialize(app)
        @app = app
      end

      def name = self.class.tool_name
      def description = self.class.tool_description
      def input_schema = self.class.tool_input_schema

      def call(arguments)
        args = arguments.nil? ? {} : arguments
        raise ToolError, "参数必须是对象" unless args.is_a?(Hash)

        enforce_ban_list!(args)
        format(perform(args), false)
      rescue BannedActionError, ScopeError, PlatformError, ValidationError,
             ToolError, VaultError, BridgeError, ConfigurationError => e
        format("错误：#{e.message}", true)
      rescue StandardError => e
        log_failure(e)
        format("内部错误：#{e.class}: #{e.message}", true)
      end

      def perform(_args)
        raise NotImplementedError, "#{self.class} 未实现 perform"
      end

      private

      # 默认对动作型参数做封禁检查；分类型工具可覆盖。
      def enforce_ban_list!(args)
        Guards::BanList.check_arguments!(args)
      end

      def format(result, is_error)
        text = result.is_a?(String) ? result : JSON.pretty_generate(result)
        {
          "content" => [{ "type" => "text", "text" => text }],
          "isError" => is_error
        }
      end

      def require_arg!(args, key)
        value = args[key]
        raise ToolError, "缺少必填参数：#{key}" if value.nil? || value.to_s.strip.empty?

        value
      end

      def find_platform!(args, key = "platform")
        Platforms::Registry.find!(args[key])
      end

      def log_failure(error)
        config = @app&.config
        return unless config

        line = "[#{Time.now.utc.iso8601}] #{self.class}: #{error.class}: #{error.message}\n"
        File.open(config.log_path, "a", 0o600) do |file|
          file.write(Support::Redactor.scrub_string(line))
        end
      rescue SystemCallError
        nil
      end
    end
  end
end
