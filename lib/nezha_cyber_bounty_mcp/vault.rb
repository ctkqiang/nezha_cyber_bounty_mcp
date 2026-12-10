# frozen_string_literal: true

require "json"
require "fileutils"

module NezhaCyberBountyMcp
  # 加密保险库：凭证与浏览器登录态（Cookie）落盘前统一加密。
  #
  # 文件结构：
  #   { "version": 1, "records": { "<key>": { "v","iv","tag","data" } } }
  #
  # 使用方式：
  #   vault.store("session:butian", { "type" => "session", "platform" => "butian", ... })
  #   vault.fetch("session:butian")
  class Vault
    VERSION = 1

    def initialize(config:, cipher: nil)
      @config = config
      @cipher = cipher || Crypto::VaultCipher.new(home: config.home)
    end

    def store(key, record)
      raise VaultError, "保险库键名不能为空" if key.to_s.empty?

      with_lock do
        data = load_file
        data["records"][key.to_s] = @cipher.encrypt(record)
        persist(data)
      end
      true
    end

    def fetch(key)
      return nil unless exist?(key.to_s)

      with_lock { load_file["records"][key.to_s] }.then { |record| @cipher.decrypt(record) }
    end

    def delete(key)
      with_lock do
        data = load_file
        data["records"].delete(key.to_s)
        persist(data)
      end
      true
    end

    def exist?(key)
      with_lock { load_file["records"].key?(key.to_s) }
    end

    def keys
      with_lock { load_file["records"].keys.sort }
    end

    # 只返回摘要信息，绝不返回敏感值。
    def summary
      keys.filter_map do |key|
        record = fetch(key)
        {
          "key" => key,
          "type" => record["type"],
          "platform" => record["platform"],
          "updated_at" => record["updated_at"] || record["imported_at"]
        }
      rescue VaultError
        { "key" => key, "type" => "unreadable", "platform" => nil, "updated_at" => nil }
      end
    end

    private

    def load_file
      return empty_data unless File.exist?(@config.vault_path)

      parsed = JSON.parse(File.read(@config.vault_path))
      raise VaultError, "保险库文件结构无效" unless parsed.is_a?(Hash) && parsed["records"].is_a?(Hash)

      parsed
    rescue JSON::ParserError
      raise VaultError, "保险库文件已损坏（不是合法 JSON）：#{@config.vault_path}"
    end

    def empty_data
      { "version" => VERSION, "records" => {} }
    end

    def persist(data)
      tmp = "#{@config.vault_path}.tmp.#{Process.pid}"
      File.open(tmp, File::WRONLY | File::CREAT | File::TRUNC, 0o600) do |file|
        file.write(JSON.pretty_generate(data))
        file.flush
        file.fsync
      end
      File.rename(tmp, @config.vault_path)
    ensure
      File.delete(tmp) if tmp && File.exist?(tmp)
    end

    def with_lock
      return yield unless File.directory?(@config.home)

      lock_path = @config.path("vault.lock")
      File.open(lock_path, File::RDWR | File::CREAT, 0o600) do |lock|
        lock.flock(File::LOCK_EX)
        yield
      ensure
        lock&.flock(File::LOCK_UN)
      end
    end
  end
end
