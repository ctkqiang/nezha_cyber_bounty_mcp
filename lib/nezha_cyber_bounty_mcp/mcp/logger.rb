# frozen_string_literal: true

require "json"

module NezhaCyberBountyMcp
  module MCP
    # 彩色结构化日志（输出到 stderr，绝不污染 stdout 的 JSON-RPC 协议流）。
    #
    # 形如：
    #   22:28:25.239 pid:87928 [opencode      ] INIT     客户端="opencode 2.5.1" 协议=2025-11-25 分帧=ndjson 能力=[roots]
    #   22:28:25.239 pid:87928 [opencode      ] RPC <-   id=2 方法=tools/list 27 个工具（scope=cn）（17.2 KB）[0.1ms]
    #
    # 默认 verbosity = trace（最大），可用 NEZHA_LOG_LEVEL=debug/info/warning/error 降低；
    # MCP 客户端也可以通过 logging/setLevel 在运行时调整。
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
        trace: ["TRACE", :gray, false],
        start: ["START", :green, true],
        stop: ["STOP", :yellow, false],
        init: ["INIT", :cyan, true],
        notify: ["NOTIFY", :blue, false],
        config: ["CONFIG", :cyan, true],
        request: ["RPC <-", :green, false],
        response: ["RPC ->", :cyan, false],
        error: ["RPC ERR", :red, true],
        tool: ["TOOL", :magenta, false]
      }.freeze
      SEVERITY = {
        trace: "trace", start: "info", stop: "info", init: "info",
        notify: "debug", config: "info", request: "debug", response: "debug",
        tool: "debug", error: "error"
      }.freeze
      LOG_LEVELS = {
        "trace" => 0, "debug" => 1, "info" => 2, "notice" => 3,
        "warning" => 4, "warn" => 4, "error" => 5, "critical" => 5,
        "alert" => 5, "emergency" => 5
      }.freeze
      DEFAULT_LEVEL = "trace"
      LEVEL_WIDTH = 8
      CLIENT_WIDTH = 14

      attr_reader :io, :log_path, :level

      def initialize(io: $stderr, color: nil, log_path: nil, level: nil)
        @io = io
        @log_path = log_path
        @color_mode = (color || ENV.fetch("NEZHA_LOG_COLOR", "auto")).to_s
        @level = normalize_level(level || ENV.fetch("NEZHA_LOG_LEVEL", DEFAULT_LEVEL))
        @mutex = Mutex.new
        @client = "stdio"
        @client_color = :gray
      end

      def level=(value)
        @level = normalize_level(value)
      end

      def trace? = @level == "trace"
      def debug? = LOG_LEVELS.fetch(@level, 1) <= LOG_LEVELS["debug"]

      def attach_client(name)
        normalized = name.to_s.strip
        @client = normalized.empty? ? "stdio" : normalized
        @client_color = @client == "stdio" ? :gray : CLIENT_COLORS[@client.each_byte.sum % CLIENT_COLORS.size]
      end

      def start(version:, platforms:, skills:, tools:, transport: "stdio", home: nil, skills_dir: nil, vault_mode: nil, bridge: nil)
        extras = []
        extras << "数据目录=#{home}" if home
        extras << "技能目录=#{skills_dir}" if skills_dir
        extras << "保险库=#{vault_mode}" if vault_mode
        extras << "桥接=#{bridge}" if bridge
        message = "nezha-cyber-bounty-mcp v#{version} 传输=#{transport} 平台=#{platforms} 技能=#{skills} 工具=#{tools} 语言=zh"
        message = "#{message} #{extras.join(' ')}" unless extras.empty?
        write_line(:start, message)
      end

      def init(client:, version:, protocol:, capabilities: [], parent_pid: nil, env_hints: [])
        attach_client(client)
        display = [client, version].compact.map(&:to_s).reject(&:empty?).join(" ")
        display = "stdio" if display.empty?
        caps = Array(capabilities)
        extras = []
        extras << "父进程=#{parent_pid}" if parent_pid
        extras << "环境提示=[#{Array(env_hints).join(',')}]" unless Array(env_hints).empty?
        suffix = extras.empty? ? "" : " #{extras.join(' ')}"
        write_line(:init, "客户端=\"#{display}\" 协议=#{protocol} 分帧=ndjson 能力=[#{caps.join(',')}]#{suffix}")
      end

      def notify(method:)
        write_line(:notify, "方法=#{method}")
      end

      # 打印可复制的 MCP 客户端配置。JSON 行不加日志前缀，方便直接复制。
      # 配置块不受日志级别过滤影响；用 NEZHA_PRINT_CONFIG=0 关闭。
      def configuration(title:, json:)
        write_line(:config, "#{title}（复制 BEGIN/END 之间的 JSON）", force: true)
        @mutex.synchronize do
          begin
            @io.puts("----- BEGIN NEZHA MCP CONFIG -----")
            @io.puts(json)
            @io.puts("----- END NEZHA MCP CONFIG -----")
            @io.flush if @io.respond_to?(:flush)
          rescue IOError, SystemCallError
            nil
          end
          append_plain("----- BEGIN NEZHA MCP CONFIG -----")
          json.each_line { |line| append_plain(line.chomp) }
          append_plain("----- END NEZHA MCP CONFIG -----")
        end
      end

      def trace(message)
        write_line(:trace, message)
      end

      # 完整请求体（已脱敏/截断），便于排查“谁调用了什么”。
      def payload_request(id:, method:, payload:)
        return unless payload_enabled?

        write_line(:trace, "请求体 id=#{id.nil? ? '-' : id} 方法=#{method} 参数=#{payload_json(payload)}")
      end

      # 完整响应体（已脱敏/截断），便于排查“MCP 返回了什么”。
      def payload_response(id:, method:, response:)
        return unless payload_enabled?

        write_line(:trace, "响应体 id=#{id.nil? ? '-' : id} 方法=#{method} 结果=#{payload_json(response)}")
      end

      def rpc(id:, method:, detail: nil, bytes: nil, latency_ms: nil, fields: [])
        parts = ["id=#{id.nil? ? '-' : id}", "方法=#{method}"]
        parts << detail.to_s unless detail.to_s.empty?
        parts.concat(format_fields(fields))
        parts << "(#{format_bytes(bytes)})" unless bytes.nil?
        parts << "[#{format_latency(latency_ms)}]" unless latency_ms.nil?
        write_line(:request, parts.join(" "))
      end

      def tool(id:, tool:, ok:, bytes: nil, latency_ms: nil, fields: [])
        name = tool.to_s.empty? ? "unknown" : tool.to_s
        parts = ["id=#{id.nil? ? '-' : id}", "工具=#{name}", "结果=#{ok ? '成功' : '失败'}"]
        parts.concat(format_fields(fields))
        parts << "(#{format_bytes(bytes)})" unless bytes.nil?
        parts << "[#{format_latency(latency_ms)}]" unless latency_ms.nil?
        write_line(:tool, parts.join(" "))
      end

      def error(method:, id:, code:, message:, latency_ms: nil, fields: [])
        parts = ["id=#{id.nil? ? '-' : id}"]
        parts << "方法=#{method}" unless method.to_s.empty?
        parts << "code=#{code}"
        parts << sanitize(message)
        parts.concat(format_fields(fields))
        parts << "[#{format_latency(latency_ms)}]" unless latency_ms.nil?
        write_line(:error, parts.join(" "))
      end

      def stop(reason:, uptime:, rpcs:, tools:, notifs:, errors:)
        write_line(
          :stop,
          "原因=#{reason} 运行时长=#{format_uptime(uptime)} 请求=#{rpcs} 工具调用=#{tools} 通知=#{notifs} 错误=#{errors}"
        )
      end

      def normalize_level(value)
        normalized = value.to_s.strip.downcase
        return normalized if LOG_LEVELS.key?(normalized)
        return "warning" if normalized == "warn"

        DEFAULT_LEVEL
      end

      private

      def write_line(level, message, force: false)
        severity = SEVERITY.fetch(level, "debug")
        return if !force && LOG_LEVELS.fetch(severity, 0) < LOG_LEVELS.fetch(@level, 0)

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

      def format_fields(fields)
        keys = Array(fields).map(&:to_s).reject(&:empty?)
        return [] unless debug? && !keys.empty?

        ["参数键=[#{keys.join(',')}]"]
      end

      def payload_enabled?
        !%w[0 false no off summary].include?(ENV.fetch("NEZHA_LOG_PAYLOAD", "full").to_s.downcase)
      end

      def payload_json(value)
        text = JSON.generate(Support::Redactor.redact(value))
        max = ENV.fetch("NEZHA_LOG_PAYLOAD_MAX", "262144").to_i
        max = 262_144 if max <= 0
        text.bytesize > max ? "#{text[0, max]}…[truncated]" : text
      rescue JSON::GeneratorError
        "[unserializable payload]"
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
