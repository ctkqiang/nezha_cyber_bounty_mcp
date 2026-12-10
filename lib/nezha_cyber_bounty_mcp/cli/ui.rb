# frozen_string_literal: true

module NezhaCyberBountyMcp
  module CLI
    # 终端 UI：颜色、横幅、表格、进度条、键值信息。
    # 尊重 NO_COLOR / NEZHA_COLOR；非 TTY 默认输出纯文本。
    module UI
      COLORS = {
        red: 31, green: 32, yellow: 33, blue: 34, magenta: 35, cyan: 36,
        white: 37, gray: 90, bright_red: 91, bright_green: 92,
        bright_yellow: 93, bright_blue: 94, bright_magenta: 95,
        bright_cyan: 96, bright_white: 97
      }.freeze

      BANNER = [
        "  ███╗   ██╗███████╗███████╗██╗  ██╗ █████╗ ",
        "  ████╗  ██║██╔════╝╚══███╔╝██║  ██║██╔══██╗",
        "  ██╔██╗ ██║█████╗    ███╔╝ ███████║███████║",
        "  ██║╚██╗██║██╔══╝   ███╔╝  ██╔══██║██╔══██║",
        "  ██║ ╚████║███████╗███████╗██║  ██║██║  ██║",
        "  ╚═╝  ╚═══╝╚══════╝╚══════╝╚═╝  ╚═╝╚═╝  ╚═╝"
      ].freeze

      module_function

      def colors?
        return false if ENV["NO_COLOR"] && !ENV["NO_COLOR"].empty?

        case ENV.fetch("NEZHA_COLOR", "auto")
        when "always", "1", "true", "yes", "on" then true
        when "never", "0", "false", "no", "off" then false
        else $stdout.respond_to?(:tty?) && $stdout.tty?
        end
      end

      def paint(text, color = nil, bold: false)
        return text unless colors? && (color || bold)

        code = color ? COLORS.fetch(color, 37) : nil
        sequence = [bold ? "1" : nil, code].compact.join(";")
        "\e[#{sequence}m#{text}\e[0m"
      end

      def banner(version:)
        puts ""
        BANNER.each_with_index do |line, index|
          puts paint(line, index.even? ? :bright_red : :bright_white, bold: true)
        end
        puts paint("  哪吒网络安全渗透MCP · 中国平台 · 补天 / CNVD / 16 家 SRC · BAN=DDoS", :bright_cyan)
        puts paint("  v#{version} · Ruby #{RUBY_VERSION} · #{RUBY_PLATFORM}", :gray)
        puts ""
      end

      def section(title, subtitle = nil)
        puts ""
        puts "#{paint('▌', :bright_red, bold: true)} #{paint(title, :bright_white, bold: true)}"
        puts paint("  #{subtitle}", :gray) if subtitle
      end

      def kv(key, value, key_width: 14)
        puts "  #{paint(pad_display(key, key_width), :gray)} #{value}"
      end

      def say(message = "")
        puts message
      end

      def info(message)
        puts "  #{paint('ℹ', :bright_blue)} #{message}"
      end

      def success(message)
        puts "  #{paint('✔', :bright_green, bold: true)} #{message}"
      end

      def warning(message)
        puts "  #{paint('▲', :bright_yellow, bold: true)} #{message}"
      end

      def failure(message)
        puts "  #{paint('✘', :bright_red, bold: true)} #{message}"
      end

      def divider
        puts paint("  #{'─' * 66}", :gray)
      end

      def table(headers, rows, max_width: 110)
        return if headers.empty?

        normalized_rows = rows.map { |row| row.map(&:to_s) }
        widths = headers.each_index.map do |index|
          ([display_width(headers[index].to_s)] + normalized_rows.map { |row| display_width(row[index].to_s) }).max
        end
        clamp_widths!(widths, max_width)

        puts "  #{headers.each_with_index.map { |header, index| paint(pad_display(header.to_s, widths[index]), :bright_white, bold: true) }.join('  ')}"
        puts "  #{widths.map { |width| paint('─' * width, :gray) }.join('  ')}"
        normalized_rows.each do |row|
          cells = row.each_with_index.map { |cell, index| pad_display(truncate_display(cell, widths[index]), widths[index]) }
          puts "  #{cells.join('  ')}"
        end
      end

      def progress_bar(percent, width: 22)
        percent = percent.to_i.clamp(0, 100)
        filled = ((percent / 100.0) * width).round
        bar = "#{'█' * filled}#{'░' * (width - filled)}"
        color = if percent >= 100
                  :bright_green
                elsif percent >= 50
                  :bright_cyan
                else
                  :bright_yellow
                end
        "#{paint(bar, color)} #{paint("#{percent}%", :bright_white, bold: true)}"
      end

      def status_badge(ok, text = nil)
        label = text || (ok ? "正常" : "异常")
        paint(label, ok ? :bright_green : :bright_red, bold: true)
      end

      # 中英文混排宽度：CJK/Emoji 记 2 列，其余记 1 列。
      def display_width(text)
        strip_ansi(text.to_s).each_char.sum { |char| char_width(char) }
      end

      def pad_display(text, width)
        value = text.to_s
        padding = width - display_width(value)
        padding.positive? ? "#{value}#{' ' * padding}" : value
      end

      def truncate_display(text, width)
        return text if display_width(text) <= width

        result = +""
        text.each_char do |char|
          break if display_width("#{result}#{char}…") > width

          result << char
        end
        "#{result}…"
      end

      def strip_ansi(text)
        text.gsub(/\e\[[0-9;]*m/, "")
      end

      def char_width(char)
        code = char.ord
        return 2 if code >= 0x1100 && (
          code <= 0x115f || (0x2e80..0xa4cf).cover?(code) ||
          (0xa960..0xa97f).cover?(code) || (0xac00..0xd7a3).cover?(code) ||
          (0xf900..0xfaff).cover?(code) || (0xfe10..0xfe19).cover?(code) ||
          (0xfe30..0xfe6f).cover?(code) || (0xff00..0xff60).cover?(code) ||
          (0xffe0..0xffe6).cover?(code) || (0x1f300..0x1faff).cover?(code) ||
          (0x20000..0x3fffd).cover?(code)
        )

        1
      end

      def clamp_widths!(widths, max_width)
        total = widths.sum + (widths.size - 1) * 2
        return if total <= max_width

        excess = total - max_width
        loop do
          index = widths.each_index.max_by { |i| widths[i] }
          break if excess <= 0 || widths[index] <= 6

          widths[index] -= 1
          excess -= 1
        end
      end
    end
  end
end
