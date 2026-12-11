# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Tools
    ALL = []

    # 工具 Schema 构造助手，统一 JSON Schema 风格。
    module Schema
      module_function

      def object(properties, required: [])
        {
          "type" => "object",
          "properties" => properties,
          "required" => required,
          "additionalProperties" => false
        }
      end

      def string(description, enum: nil, default: nil)
        schema = { "type" => "string", "description" => description }
        schema["enum"] = enum if enum
        schema["default"] = default unless default.nil?
        schema
      end

      def boolean(description, default: nil)
        schema = { "type" => "boolean", "description" => description }
        schema["default"] = default unless default.nil?
        schema
      end

      def integer(description, minimum: nil, maximum: nil, default: nil)
        schema = { "type" => "integer", "description" => description }
        schema["minimum"] = minimum unless minimum.nil?
        schema["maximum"] = maximum unless maximum.nil?
        schema["default"] = default unless default.nil?
        schema
      end

      def array(description, items: { "type" => "string" }, default: nil)
        schema = { "type" => "array", "description" => description, "items" => items }
        schema["default"] = default unless default.nil?
        schema
      end
    end

    # 业务工具基类（统一继承 Registry::Tool 的守卫与输出逻辑）。
    class Base < Registry::Tool
      GUARDRAIL = Guards::BanList::GUARDRAIL_TEXT

      private

      def clock
        Time.now.utc.iso8601
      end

      # 本次调用是否按 --full-offensive 处理（默认全开，见 OffensiveMode）。
      def full_offensive?(args = nil)
        OffensiveMode.full_offensive?(args)
      end

      def assert_scope!(target = nil, full_offensive: nil)
        scope_target = target.to_s.strip.empty? ? nil : target
        app.scope.assert_authorized!(scope_target, full_offensive: full_offensive)
      end
    end
  end
end
