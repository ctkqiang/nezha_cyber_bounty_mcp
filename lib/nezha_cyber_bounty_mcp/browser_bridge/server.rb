# frozen_string_literal: true

require "json"
require "socket"
require "uri"
require "securerandom"
require "time"

module NezhaCyberBountyMcp
  module BrowserBridge
    # 本地浏览器桥接服务（只监听回环地址）。
    #
    # 协议：
    #   GET  /health
    #   GET  /command?wait=20          扩展长轮询领取命令
    #   POST /command_result           扩展回报执行结果
    #   POST /session                  扩展同步登录态（Cookie）
    #   POST /submission_proof         扩展回报提交回执
    #
    # 除 /health 外全部要求 Bearer Token（token 保存在 ~/.nezha-cyber-bounty-mcp/bridge.token）。
    class Server
      Request = Struct.new(:method, :path, :query, :headers, :body, keyword_init: true)
      MAX_BODY_BYTES = 5 * 1024 * 1024

      class Unauthorized < StandardError; end

      attr_reader :config, :vault, :reports, :queue
      attr_reader :host, :port

      def initialize(config:, vault:, reports:)
        @config = config
        @vault = vault
        @reports = reports
        @host = config.bridge_host
        @port = config.bridge_port
        @queue = CommandQueue.new
        @running = false
        @mutex = Mutex.new
      end

      def start
        @mutex.synchronize do
          return self if @running

          @server = TCPServer.new(@host, @port)
          @port = @server.addr[1]
          @running = true
          @thread = Thread.new { accept_loop }
        end
        self
      rescue Errno::EADDRINUSE
        raise BridgeError, "端口 #{@port} 已被占用。可设置 NEZHA_BRIDGE_PORT 更换端口后重试。"
      rescue SystemCallError => e
        raise BridgeError, "桥接服务启动失败：#{e.message}"
      end

      def stop
        @mutex.synchronize do
          return self unless @running

          @running = false
          @server&.close
          @thread&.join(2)
          @thread = nil
          @server = nil
        end
        self
      end

      def running?
        @running
      end

      def endpoint
        "http://#{@host}:#{@port}"
      end

      # 稳定 token：写入 0600 权限文件，扩展配置后重启 MCP 不需要重新配对。
      def token
        @token ||= load_or_create_token
      end

      def push_command(type:, payload: {})
        queue.push(type: type, payload: payload)
      end

      def snapshot
        {
          "running" => running?,
          "endpoint" => endpoint,
          "token_file" => @config.bridge_token_path,
          "pending_commands" => queue.pending_count,
          "commands" => queue.snapshot.last(10)
        }
      end

      private

      def accept_loop
        while @running
          begin
            socket = @server.accept
          rescue IOError, Errno::EBADF, Errno::ECONNABORTED
            break
          end
          Thread.new(socket) { |client| handle_connection(client) }
        end
      end

      def handle_connection(socket)
        request = read_request(socket)
        return unless request

        status, payload = route(request)
        respond(socket, status, payload)
      rescue Unauthorized
        respond(socket, 401, { "error" => "未授权：请配置 bridge token" })
      rescue StandardError => e
        respond(socket, 500, { "error" => "桥接内部错误：#{e.class}" }) rescue nil
      ensure
        socket.close rescue nil
      end

      def read_request(socket)
        request_line = socket.gets
        return nil if request_line.nil?

        method, target, _http = request_line.strip.split(" ")
        return nil if method.nil? || target.nil?

        headers = read_headers(socket)
        length = headers.fetch("content-length", "0").to_i
        return nil if length > MAX_BODY_BYTES

        body = length.positive? ? socket.read(length).to_s : ""
        uri = URI.parse(target)
        Request.new(
          method: method.upcase,
          path: uri.path,
          query: URI.decode_www_form(uri.query.to_s).to_h,
          headers: headers,
          body: body
        )
      rescue URI::InvalidURIError
        nil
      end

      def read_headers(socket)
        headers = {}
        loop do
          line = socket.gets
          break if line.nil? || line == "\r\n" || line == "\n"

          key, value = line.split(":", 2)
          headers[key.to_s.strip.downcase] = value.to_s.strip if key && value
        end
        headers
      end

      def route(request)
        case [request.method, request.path]
        in ["GET", "/health"]
          [200, { "ok" => true, "service" => "nezha-browser-bridge", "version" => NezhaCyberBountyMcp::VERSION }]
        in ["GET", "/command"] | ["POST", "/command"]
          authorize!(request)
          wait = [[request.query.fetch("wait", 20).to_f, 0].max, 25].min
          command = queue.pop(timeout: wait)
          command ? [200, queue.serialize(command)] : [204, nil]
        in ["POST", "/command_result"]
          authorize!(request)
          body = parse_body(request)
          result = queue.complete(body["id"].to_s, ok: body["ok"] != false, detail: body["detail"])
          result ? [200, { "ok" => true }] : [404, { "error" => "命令不存在" }]
        in ["POST", "/session"]
          authorize!(request)
          [200, store_session(parse_body(request))]
        in ["POST", "/submission_proof"]
          authorize!(request)
          [200, store_proof(parse_body(request))]
        else
          [404, { "error" => "未知接口" }]
        end
      end

      def authorize!(request)
        header = request.headers.fetch("authorization", "")
        provided = header.start_with?("Bearer ") ? header.delete_prefix("Bearer ") : request.headers.fetch("x-nezha-token", "")
        raise Unauthorized unless secure_compare(provided, token)
      end

      def secure_compare(left, right)
        left = left.to_s
        right = right.to_s
        return false unless left.bytesize == right.bytesize

        result = 0
        left.bytes.zip(right.bytes) { |a, b| result |= a ^ b }
        result.zero?
      end

      def parse_body(request)
        body = JSON.parse(request.body.to_s)
        raise ToolError, "请求体必须是 JSON 对象" unless body.is_a?(Hash)

        body
      rescue JSON::ParserError
        raise ToolError, "请求体不是合法 JSON"
      end

      def store_session(body)
        platform = Platforms::Registry.find!(body["platform"])
        cookies = Array(body["cookies"]).filter_map do |cookie|
          next unless cookie.is_a?(Hash) && cookie["name"]

          {
            "name" => cookie["name"].to_s,
            "value" => cookie["value"].to_s,
            "domain" => cookie["domain"].to_s,
            "path" => cookie["path"].to_s,
            "secure" => !!cookie["secure"],
            "httpOnly" => !!cookie["httpOnly"]
          }
        end
        if cookies.empty? && body["cookie_header"].to_s.empty?
          raise ToolError, "cookies 为空，无法同步登录态"
        end

        record = {
          "type" => "session",
          "platform" => platform.name,
          "cookies" => cookies,
          "cookie_header" => body["cookie_header"].to_s,
          "csrf" => body["csrf"].to_s,
          "user_agent" => body["user_agent"].to_s,
          "source_url" => body["source_url"].to_s,
          "imported_at" => Time.now.utc.iso8601,
          "source" => "browser_bridge"
        }
        vault.store("session:#{platform.name}", record)
        {
          "ok" => true,
          "platform" => platform.name,
          "cookie_count" => cookies.size,
          "has_cookie_header" => !body["cookie_header"].to_s.empty?,
          "imported_at" => record["imported_at"]
        }
      end

      def store_proof(body)
        report_id = body["report_id"].to_s
        raise ToolError, "缺少 report_id" if report_id.empty?
        raise ToolError, "报告不存在：#{report_id}" unless reports.exist?(report_id)

        ticket = reports.mark_submitted(report_id, {
                                         "mode" => "browser_bridge",
                                         "receipt" => body["receipt"].to_s.empty? ? "已由浏览器扩展提交" : body["receipt"].to_s,
                                         "url" => body["url"].to_s
                                       })
        { "ok" => true, "report_id" => ticket["id"], "status" => ticket["status"] }
      end

      def respond(socket, status, payload)
        body = payload.nil? ? "" : JSON.generate(payload)
        reason = { 200 => "OK", 204 => "No Content", 401 => "Unauthorized", 404 => "Not Found", 500 => "Internal Server Error" }.fetch(status, "OK")
        headers = [
          "HTTP/1.1 #{status} #{reason}",
          "Content-Type: application/json; charset=utf-8",
          "Content-Length: #{body.bytesize}",
          "Connection: close",
          "Cache-Control: no-store",
          "",
          body
        ]
        socket.write(headers.join("\r\n"))
      end

      def load_or_create_token
        path = @config.bridge_token_path
        return File.read(path).strip if File.exist?(path) && !File.read(path).strip.empty?

        token = SecureRandom.hex(24)
        File.open(path, File::WRONLY | File::CREAT | File::TRUNC, 0o600) { |file| file.write(token) }
        token
      end
    end
  end
end
