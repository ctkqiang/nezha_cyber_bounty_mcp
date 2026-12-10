# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Registry
    # 工具注册表：启动时实例化所有已注册工具，校验名称唯一性。
    class ToolRegistry
      def initialize(app)
        @app = app
        @tools = Tools::ALL.map { |klass| klass.new(app) }
        duplicates = @tools.map(&:name).compact.tally.select { |_name, count| count > 1 }.keys
        raise ConfigurationError, "工具名称重复：#{duplicates.join('、')}" if duplicates.any?
        missing = @tools.select { |tool| tool.name.nil? || tool.input_schema.nil? }
        raise ConfigurationError, "存在未正确注册的工具：#{missing.map(&:class).join('、')}" if missing.any?

        @map = @tools.to_h { |tool| [tool.name, tool] }
      end

      def list
        @tools.sort_by(&:name).map do |tool|
          {
            "name" => tool.name,
            "description" => tool.description,
            "inputSchema" => tool.input_schema
          }
        end
      end

      def call(name, arguments)
        tool = @map[name]
        return error("未知工具：#{name}") unless tool

        tool.call(arguments)
      end

      def names
        @map.keys.sort
      end

      def find(name)
        @map[name]
      end

      private

      def error(message)
        {
          "content" => [{ "type" => "text", "text" => "错误：#{message}" }],
          "isError" => true
        }
      end
    end
  end
end
