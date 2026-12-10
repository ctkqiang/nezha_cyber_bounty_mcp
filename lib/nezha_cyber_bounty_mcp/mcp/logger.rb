# frozen_string_literal: true

module NezhaCyberBountyMcp
  module MCP
    # 彩色结构化日志（输出到 stderr，绝不污染 stdout 的 JSON-RPC 协议流）。
    #
    # 形如：
    #   22:28:25.239 pid:87928 [opencode      ] INIT     客户端="opencode 2.5.1" 协议=2025-11-25 分帧=ndjson 能力=[roots]
    #   22:28:25.239 pid:87928 [opencode      ] NOTIFY   方法=notifications/initialized
    #   22:28:25.239 pid:87928 [opencode      ] RPC <-   id=2 方法=tools/list 27 个工具（scope=cn）（17.2 KB）[0.1ms]
    #
    # 颜色策略：NEZHA_LOG_COLOR=auto|always|never（默认 auto：仅 TTY 上色），
    # 同时尊重 NO_COLOR。所有日志会以无 ANSI 的明文追加到 mcp.log。
    class Logger
      RESET = "\e[0m"
      COLOR_CODES = {
        gray: 90, red: 91, green: 92, yellow: 93,
        blue: 94, magenta: 95, cyan: 96, white: 97
      }.freeze
      CLIENT_COLORS = %i[green yellow blue magenta cyan white].freeze
      LEVELS = {
        start: ["START", :green, true],
        stop: ["STOP", :yellow, false],
        init: ["INIT", :cyan, true],
        notify: ["NOTIFY", :blue, false],
        request: ["RPC <-", :green, false],
        response: ["RPC ->", :cyan, false],
        error: ["RPC ERR", :red, true],
        tool: ["TOOL", :magenta, false]
      }.freeze
      LEVEL_WIDTH = 8
      CLIENT_WIDTH = 14

      attr_reader :io, :log_path

      def initialize(io: $stderr, color: nil, log_path: nil)
        @io = io
        @log_path = log_path
        @color_mode = (color || ENV.fetch("NEZHA_LOG_COLOR", "auto")).to_s
        @mutex = Mutex.new
        @client = "stdio"
        @client_color = :gray
      end

      def attach_client(name)
        normalized = name.to_s.strip
        @client = normalized.empty? ? "stdio" : normalized
        @client_color = @client == "stdio" ? :gray : CLIENT_COLORS[@client.each_byte.sum % CLIENT_COLORS.size]
      end

      def start(version:, platforms:, skills:, tools:, transport: "stdio")
        write_line(
          :start,
          "nezha-cyber-bounty-mcp v#{version} 传输=#{transport} 平台=#{platforms} 技能=#{skills} 工具=#{tools} 语言=zh"
        )
      end

      def init(client:, version:, protocol:, capabilities: [])
        attach_client(client)
        display = [client, version].compact.map(&:to_s).reject(&:empty?).join(" ")
        display = "stdio" if display.empty?
        caps = Array(capabilities)
        write_line(
          :init,
          "客户端=\"#{display}\" 协议=#{protocol} 分帧=ndjson 能力=[#{caps.join(',')}]"
        )
      end

      def notify(method:)
        write_line(:notify, "方法=#{method}")
      end

      def rpc(id:, method:, detail: nil, bytes: nil, latency_ms: nil)
        parts = ["id=#{id.nil? ? '-' : id}", "方法=#{method}"]
        parts << detail.to_s unless detail.to_s.empty?
        parts << "(#{format_bytes(bytes)})" unless bytes.nil?
        parts << "[#{format_latency(latency_ms)}]" unless latency_ms.nil?
        write_line(:request, parts.join(" "))
      end

      def tool(id:, tool:, ok:, bytes: nil, latency_ms: nil)
        name = tool.to_s.empty? ? "unknown" : tool.to_s
        parts = ["id=#{id.nil? ? '-' : id}", "工具=#{name}", "结果=#{ok ? '成功' : '失败'}"]
        parts << "(#{format_bytes(bytes)})" unless bytes.nil?
        parts << "[#{format_latency(latency_ms)}]" unless latency_ms.nil?
        write_line(:tool, parts.join(" "))
      end

      def error(method:, id:, code:, message:, latency_ms: nil)
        parts = ["id=#{id.nil? ? '-' : id}"]
        parts << "方法=#{method}" unless method.to_s.empty?
        parts << "code=#{code}"
        parts << sanitize(message)
        parts << "[#{format_latency(latency_ms)}]" unless latency_ms.nil?
        write_line(:error, parts.join(" "))
      end

      def stop(reason:, uptime:, rpcs:, tools:, notifs:, errors:)
        write_line(
          :stop,
          "原因=#{reason} 运行时长=#{format_uptime(uptime)} 请求=#{rpcs} 工具调用=#{tools} 通知=#{notifs} 错误=#{errors}"
        )
      end

      private

      def write_line(level, message)
        tag, color, bold = LEVELS.fetch(level)
        time = Time.now.strftime("%H:%M:%S.%L")
        client_label = pad_client
        plain = "#{time} pid:#{Process.pid} [#{client_label}] #{tag.ljust(LEVEL_WIDTH)} #{sanitize(message)}"

        colored = [
          paint(time, :gray),
          paint("pid:#{Process.pid}", :gray),
          paint("[#{client_label}]", @client_color),
          paint(tag.ljust(LEVEL_WIDTH), color, bold: bold),
          sanitize(message)
        ].join(" ")

        @mutex.synchronize do
          begin
            @io.puts(colored)
            @io.flush if @io.respond_to?(:flush)
          rescue IOError, SystemCallError
            nil
          end
          append_plain(plain)
        end
      end

      def append_plain(line)
        return if @log_path.nil? || @log_path.to_s.empty?

        File.open(@log_path, "a", 0o600) { |file| file.puts(line) }
      rescue SystemCallError, IOError
        nil
      end

      def paint(text, color, bold: false)
        return text unless colors?

        code = COLOR_CODES.fetch(color, 37)
        "\e[#{bold ? '1;' : ''}#{code}m#{text}#{RESET}"
      end

      def colors?
        return false if ENV["NO_COLOR"] && !ENV["NO_COLOR"].empty?

        case @color_mode
        when "always", "1", "true", "yes", "on" then true
        when "never", "0", "false", "no", "off" then false
        else @io.respond_to?(:tty?) && @io.tty?
        end
      end

      def pad_client
        name = @client.to_s
        return name.ljust(CLIENT_WIDTH) if name.length <= CLIENT_WIDTH

        "#{name[0, CLIENT_WIDTH - 1]}…"
      end

      def sanitize(message)
        Support::Redactor.scrub_string(message.to_s).gsub(/[\r\n]+/, " ").strip
      end

      def format_bytes(bytes)
        value = bytes.to_i
        return "#{value} B" if value < 1024

        "#{(value / 1024.0).round(1)} KB"
      end

      def format_latency(milliseconds)
        "#{milliseconds.to_f.round(1)}ms"
      end

      def format_uptime(seconds)
        "#{seconds.to_f.round(1)}s"
      end
    end
  end
end
