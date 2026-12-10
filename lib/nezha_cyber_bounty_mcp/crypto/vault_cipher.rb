# frozen_string_literal: true

require "json"
require "openssl"
require "securerandom"

module NezhaCyberBountyMcp
  module Crypto
    # AES-256-GCM 保险库加密器。
    #
    # 密钥来源二选一：
    #   1. 设置 NEZHA_VAULT_PASSPHRASE：通过 PBKDF2-HMAC-SHA256 派生（盐保存在 vault.salt）；
    #   2. 未设置：首次运行生成随机密钥写入 vault.key（0600 权限）。
    #
    # 每个记录使用独立随机 IV，附加数据绑定服务标识，防止密文被跨服务重放。
    class VaultCipher
      AUTH_DATA = "nezha-cyber-bounty-mcp:vault:v1"
      PASSPHRASE_ITERATIONS = 210_000
      KEY_LENGTH = 32

      def initialize(home:)
        @home = home
        @key_path = File.join(home, "vault.key")
        @salt_path = File.join(home, "vault.salt")
      end

      def encrypt(payload)
        cipher = OpenSSL::Cipher.new("aes-256-gcm").encrypt
        cipher.key = key
        iv = cipher.random_iv
        cipher.auth_data = AUTH_DATA

        ciphertext = cipher.update(JSON.generate(payload)) + cipher.final

        {
          "v" => 1,
          "iv" => strict_encode(iv),
          "tag" => strict_encode(cipher.auth_tag),
          "data" => strict_encode(ciphertext)
        }
      end

      def decrypt(record)
        raise VaultError, "保险库记录格式无效" unless record.is_a?(Hash)

        decipher = OpenSSL::Cipher.new("aes-256-gcm").decrypt
        decipher.key = key
        decipher.iv = strict_decode(record.fetch("iv"))
        decipher.auth_tag = strict_decode(record.fetch("tag"))
        decipher.auth_data = AUTH_DATA

        JSON.parse(decipher.update(strict_decode(record.fetch("data"))) + decipher.final)
      rescue KeyError, ArgumentError => e
        raise VaultError, "保险库记录损坏：#{e.class}"
      rescue OpenSSL::Cipher::CipherError
        raise VaultError,
              "保险库解密失败：密钥或口令与现有数据不匹配。" \
              "如更换过 NEZHA_VAULT_PASSPHRASE，请恢复原口令或重新导入登录态。"
      end

      private

      def key
        @key ||= if ENV["NEZHA_VAULT_PASSPHRASE"].to_s.empty?
                   file_key
                 else
                   passphrase_key
                 end
      end

      def file_key
        File.exist?(@key_path) ? read_key_file : generate_key_file
      rescue SystemCallError => e
        raise VaultError, "读取保险库密钥失败：#{e.message}"
      end

      def read_key_file
        raw = File.read(@key_path).strip
        decoded = [raw].pack("H*")
        raise VaultError, "vault.key 长度无效，应为 32 字节" unless decoded.bytesize == KEY_LENGTH

        decoded
      end

      def generate_key_file
        bytes = OpenSSL::Random.random_bytes(KEY_LENGTH)
        File.open(@key_path, File::WRONLY | File::CREAT | File::EXCL, 0o600) do |file|
          file.write(bytes.unpack1("H*"))
        end
        bytes
      rescue Errno::EEXIST
        # 并发首次启动：另一进程已创建密钥，直接复用对方写入的密钥。
        read_key_file
      end

      def passphrase_key
        salt = passphrase_salt
        OpenSSL::KDF.pbkdf2_hmac(
          ENV.fetch("NEZHA_VAULT_PASSPHRASE"),
          salt: salt,
          iterations: PASSPHRASE_ITERATIONS,
          length: KEY_LENGTH,
          hash: "sha256"
        )
      end

      def passphrase_salt
        return [File.read(@salt_path).strip].pack("H*") if File.exist?(@salt_path)

        salt = OpenSSL::Random.random_bytes(16)
        File.open(@salt_path, File::WRONLY | File::CREAT | File::EXCL, 0o600) do |file|
          file.write(salt.unpack1("H*"))
        end
        salt
      rescue Errno::EEXIST
        [File.read(@salt_path).strip].pack("H*")
      end

      def strict_encode(bytes)
        [bytes].pack("m0")
      end

      def strict_decode(string)
        string.to_s.unpack1("m0")
      end
    end
  end
end
