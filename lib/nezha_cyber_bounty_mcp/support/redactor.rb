# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Support
    # 统一脱敏工具：任何可能进入日志、工具输出的敏感字段都先经过这里。
    module Redactor
      SECRET_KEY = /(pass(word|wd)?|secret|token|authorization|cookie|session|csrf|api[_-]?key|private[_-]?key)/i

      module_function

      # 保留首尾若干字符，中间用星号代替。
      def mask(value, keep: 2)
        text = value.to_s
        return "***" if text.empty?
        return "*" * text.length if text.length <= keep * 2

        "#{text[0, keep]}#{'*' * (text.length - keep * 2)}#{text[-keep, keep]}"
      end

      # 深度脱敏：命中敏感键名的值会被遮盖。
      def redact(value)
        case value
        when Hash
          value.each_with_object({}) do |(key, item), result|
            result[key] = if key.to_s.match?(SECRET_KEY)
                            "[REDACTED]"
                          else
                            redact(item)
                          end
          end
        when Array
          value.map { |item| redact(item) }
        when String
          scrub_string(value)
        else
          value
        end
      end

      # 清理自由文本中的 Cookie / 口令 / Bearer 令牌。
      def scrub_string(text)
        text
          .gsub(/(cookie\s*:\s*)([^\n]+)/i) { "#{Regexp.last_match(1)}[已脱敏]" }
          .gsub(/(authorization\s*:\s*)([^\n]+)/i) { "#{Regexp.last_match(1)}[已脱敏]" }
          .gsub(/(bearer\s+)([A-Za-z0-9._\-]+)/i) { "#{Regexp.last_match(1)}[已脱敏]" }
          .gsub(/((?:password|passwd|pwd|token|secret)\s*[=:]\s*)([^\s&,;]+)/i) do
            "#{Regexp.last_match(1)}[已脱敏]"
          end
      end

      # 从 Cookie 头中解析出名称列表，便于展示而不泄露值。
      def cookie_names_from_header(header)
        header.to_s.split(";").filter_map do |pair|
          name = pair.split("=", 2).first&.strip
          name unless name.nil? || name.empty?
        end
      end
    end
  end
end
