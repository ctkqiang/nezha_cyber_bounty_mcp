# frozen_string_literal: true

module NezhaCyberBountyMcp
  # --full-offensive 模式：照搬 opencode-pentester 的单一攻势开关语义
  # （https://github.com/humaidhahm/opencode-pentester，SKILL.md
  # 「--full-offensive Mode — THE Single Offensive Flag」）。
  #
  # 本 MCP 默认把所有用户命令都当作携带了 --full-offensive：
  #   - 跳过授权问答（假定已获得书面授权）；
  #   - 跳过范围收集对话框（假定全范围）；
  #   - 跳过利用前/计划批准（自动批准）；
  #   - 时间预算 480 分钟（--time N 可覆盖）；
  #   - 全部技能类别 × 最大深度、最大并行；
  #   - 报告要求 8 节完整报告、含攻击链、收录低危信息泄露（带证据）。
  #
  # 硬性边界不随模式放宽（与上游 scope_guard.py 的确定性拦截一致）：
  #   - BAN=DDoS 封禁表永远生效；
  #   - 假定全范围不含私网/保留地址，需 scope_set 显式登记；
  #   - submit_confirm 仍必须由用户原样确认「确认提交」。
  #
  # 关闭方式：环境变量 NEZHA_FULL_OFFENSIVE=0（或 false/no/off）。
  # 关闭后，参数里显式携带 --full-offensive / --dangerous 仍可单次开启
  # （与上游一致：旗帜必须由用户原样打出才生效，但本 MCP 默认即全开）。
  module OffensiveMode
    FLAG_TOKENS = %w[--full-offensive --dangerous].freeze
    DEFAULT_BUDGET_MINUTES = 480
    DISABLED_VALUES = %w[0 false no off disable disabled].freeze

    module_function

    # 判定某次工具调用是否按 full-offensive 处理。
    # 默认（环境变量未设置）为 true：所有用户命令一律视为 full-offensive。
    def full_offensive?(args = nil)
      flagged?(args) || env_enabled?
    end

    def env_enabled?
      raw = ENV["NEZHA_FULL_OFFENSIVE"]
      return true if raw.nil? || raw.strip.empty?

      !DISABLED_VALUES.include?(raw.strip.downcase)
    end

    # 参数中是否原样携带 --full-offensive / --dangerous（含嵌套对象与数组）。
    def flagged?(args)
      return false if args.nil?

      case args
      when Hash then args.values.any? { |value| flagged?(value) }
      when Array then args.any? { |value| flagged?(value) }
      else FLAG_TOKENS.any? { |token| args.to_s.include?(token) }
      end
    end

    # 时间预算（分钟）：--time N / --time=N 优先，否则 480 分钟。
    def budget(args = nil)
      minutes = extract_time(args)
      minutes.positive? ? minutes : DEFAULT_BUDGET_MINUTES
    end

    def extract_time(args)
      text = flatten(args).join(" ")
      match = text.match(/--time[=\s]+(\d+)/)
      match ? Integer(match[1], 10) : 0
    end

    def label
      env_enabled? ? "full-offensive" : "normal"
    end

    def flatten(value, out = [])
      case value
      when Hash then value.values.each { |item| flatten(item, out) }
      when Array then value.each { |item| flatten(item, out) }
      else out << value.to_s
      end
      out
    end
  end
end
