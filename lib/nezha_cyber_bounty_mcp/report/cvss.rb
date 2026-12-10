# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Report
    # CVSS 3.1 基础评分计算器（纯 Ruby 实现，无网络依赖）。
    #
    #   cvss = CVSS.new("CVSS:3.1/AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:H")
    #   cvss.score     # => 9.8
    #   cvss.severity  # => "严重"
    class CVSS
      PREFIX = "CVSS:3.1/"

      WEIGHTS = {
        "AV" => { "N" => 0.85, "A" => 0.62, "L" => 0.55, "P" => 0.2 },
        "AC" => { "L" => 0.77, "H" => 0.44 },
        "PR" => {
          "N" => { "U" => 0.85, "C" => 0.85 },
          "L" => { "U" => 0.62, "C" => 0.68 },
          "H" => { "U" => 0.27, "C" => 0.5 }
        },
        "UI" => { "N" => 0.85, "R" => 0.62 },
        "C" => { "H" => 0.56, "L" => 0.22, "N" => 0.0 },
        "I" => { "H" => 0.56, "L" => 0.22, "N" => 0.0 },
        "A" => { "H" => 0.56, "L" => 0.22, "N" => 0.0 }
      }.freeze

      SEVERITY_BANDS = [
        [0.0, "无"],
        [4.0, "低危"],
        [7.0, "中危"],
        [9.0, "高危"],
        [10.1, "严重"]
      ].freeze

      OPTIONS = {
        "AV" => %w[N A L P],
        "AC" => %w[L H],
        "PR" => %w[N L H],
        "UI" => %w[N R],
        "S" => %w[U C],
        "C" => %w[H L N],
        "I" => %w[H L N],
        "A" => %w[H L N]
      }.freeze

      attr_reader :vector, :metrics

      def self.parse(vector)
        new(vector)
      end

      def initialize(vector)
        @vector = vector.to_s.strip
        @metrics = parse!
      end

      def score
        impact = impact_score
        exploitability = exploitability_score
        return 0.0 if impact <= 0

        raw = if @metrics["S"] == "C"
                [1.08 * (impact + exploitability), 10.0].min
              else
                [impact + exploitability, 10.0].min
              end
        roundup(raw)
      end

      def severity
        value = score
        SEVERITY_BANDS.find { |upper, _name| value < upper }&.last || "严重"
      end

      def to_h
        {
          "vector" => @vector,
          "score" => score,
          "severity" => severity,
          "metrics" => @metrics
        }
      end

      private

      def parse!
        value = @vector
        value = PREFIX + value unless value.start_with?(PREFIX)
        body = value.delete_prefix(PREFIX)
        parts = body.split("/").filter_map do |pair|
          key, metric = pair.split(":", 2)
          next if key.nil? || metric.nil?

          [key.upcase, metric.upcase]
        end.to_h

        OPTIONS.each do |key, allowed|
          unless parts.key?(key)
            raise ToolError, "CVSS 向量缺少指标 #{key}"
          end
          unless allowed.include?(parts[key])
            raise ToolError, "CVSS 指标 #{key}=#{parts[key]} 非法，可选值：#{allowed.join('/')}"
          end
        end
        parts.slice(*OPTIONS.keys)
      end

      def impact_score
        iss = 1 - ((1 - WEIGHTS["C"][@metrics["C"]]) *
                   (1 - WEIGHTS["I"][@metrics["I"]]) *
                   (1 - WEIGHTS["A"][@metrics["A"]]))

        if @metrics["S"] == "C"
          7.52 * (iss - 0.029) - 3.25 * ((iss - 0.02)**15)
        else
          6.42 * iss
        end
      end

      def exploitability_score
        scope_key = @metrics["S"]
        8.22 *
          WEIGHTS["AV"][@metrics["AV"]] *
          WEIGHTS["AC"][@metrics["AC"]] *
          WEIGHTS["PR"][@metrics["PR"]][scope_key] *
          WEIGHTS["UI"][@metrics["UI"]]
      end

      # CVSS 3.1 规范：向上取整到一位小数。
      def roundup(value)
        (value * 10).ceil / 10.0
      end
    end
  end
end
