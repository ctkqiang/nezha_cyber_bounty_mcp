# frozen_string_literal: true

require "fileutils"

module NezhaCyberBountyMcp
  # 集中管理运行目录、桥接服务与技能目录。
  # 通过环境变量覆盖：
  #   NEZHA_HOME              运行数据目录（默认 ~/.nezha-cyber-bounty-mcp）
  #   NEZHA_SKILLS_DIR        技能目录（默认 lib/nezha_cyber_bounty_mcp/skills）
  #   NEZHA_BRIDGE_HOST       桥接监听地址（只允许回环地址）
  #   NEZHA_BRIDGE_PORT       桥接监听端口（默认 8720，0 表示随机端口）
  #   NEZHA_VAULT_PASSPHRASE  保险库口令（不设置则使用本地随机密钥文件）
  class Config
    DEFAULT_BRIDGE_HOST = "127.0.0.1"
    DEFAULT_BRIDGE_PORT = 8720
    LOOPBACK_HOSTS = %w[127.0.0.1 localhost ::1 0:0:0:0:0:0:0:1].freeze

    attr_reader :home, :skills_dir, :bridge_host, :bridge_port

    def initialize(home: nil, skills_dir: nil)
      @home = File.expand_path(home || ENV.fetch("NEZHA_HOME", "~/.nezha-cyber-bounty-mcp"))
      @skills_dir = File.expand_path(
        skills_dir || ENV["NEZHA_SKILLS_DIR"] || File.join(__dir__, "skills")
      )
      @bridge_host = ENV.fetch("NEZHA_BRIDGE_HOST", DEFAULT_BRIDGE_HOST)
      @bridge_port = parse_port(ENV.fetch("NEZHA_BRIDGE_PORT", DEFAULT_BRIDGE_PORT))

      validate_bridge_host!
      prepare_directories!
    end

    def path(*parts)
      File.join(@home, *parts)
    end

    def vault_path = path("vault.json")
    def vault_key_path = path("vault.key")
    def vault_salt_path = path("vault.salt")
    def scope_path = path("scope.json")
    def bridge_token_path = path("bridge.token")
    def reports_dir = path("reports")
    def exports_dir = path("exports")
    def log_path = path("mcp.log")

    # MCP 客户端配置中使用的可执行文件绝对路径。
    def exe_path
      File.expand_path("../../exe/nezha-cyber-bounty-mcp", __dir__)
    end

    def prepare_directories!
      FileUtils.mkdir_p(@home, mode: 0o700)
      FileUtils.mkdir_p(reports_dir, mode: 0o700)
      FileUtils.mkdir_p(exports_dir, mode: 0o700)
      File.chmod(0o700, @home) if File.stat(@home).mode & 0o777 != 0o700
    rescue SystemCallError => e
      raise ConfigurationError, "无法创建运行目录 #{@home}：#{e.message}"
    end

    private

    def parse_port(raw)
      port = Integer(raw.to_s, 10)
      raise ArgumentError if port.negative? || port > 65_535

      port
    rescue ArgumentError, TypeError
      raise ConfigurationError, "NEZHA_BRIDGE_PORT 必须是 0-65535 之间的整数，当前为 #{raw.inspect}"
    end

    def validate_bridge_host!
      return if LOOPBACK_HOSTS.include?(@bridge_host)

      raise ConfigurationError,
            "浏览器桥接只允许绑定回环地址（#{LOOPBACK_HOSTS.join('、')}），" \
            "当前配置为 #{@bridge_host.inspect}。为避免凭证泄露，禁止监听公网地址。"
    end
  end
end
