# frozen_string_literal: true

require "test_helper"

class TestVault < Minitest::Test
  include TestHelpers

  def test_cipher_roundtrip
    Dir.mktmpdir do |dir|
      cipher = NezhaCyberBountyMcp::Crypto::VaultCipher.new(home: dir)
      payload = { "username" => "alice", "password" => "s3cret", "n" => 1 }
      record = cipher.encrypt(payload)
      assert_equal payload, cipher.decrypt(record)
      refute_includes record.to_s, "s3cret"
    end
  end

  def test_tampered_ciphertext_raises
    Dir.mktmpdir do |dir|
      cipher = NezhaCyberBountyMcp::Crypto::VaultCipher.new(home: dir)
      record = cipher.encrypt({ "a" => "b" })
      record["data"] = record["data"].reverse
      assert_raises(NezhaCyberBountyMcp::VaultError) { cipher.decrypt(record) }
    end
  end

  def test_vault_persists_encrypted_records_only
    with_app do |app, dir|
      app.vault.store("credentials:butian", {
                        "type" => "credentials",
                        "platform" => "butian",
                        "username" => "13800000000",
                        "password" => "super-secret-password"
                      })
      raw = File.read(File.join(dir, "vault.json"))
      refute_includes raw, "super-secret-password"
      refute_includes raw, "13800000000"

      record = app.vault.fetch("credentials:butian")
      assert_equal "super-secret-password", record["password"]
      assert_equal 0o600, File.stat(File.join(dir, "vault.json")).mode & 0o777
      assert_equal 0o600, File.stat(File.join(dir, "vault.key")).mode & 0o777
    end
  end

  def test_vault_delete_and_summary
    with_app do |app, _dir|
      app.vault.store("session:tencent", { "type" => "session", "platform" => "tencent", "cookies" => [] })
      summary = app.vault.summary
      assert_equal 1, summary.size
      assert_equal "session", summary.first["type"]
      app.vault.delete("session:tencent")
      refute app.vault.exist?("session:tencent")
    end
  end

  def test_passphrase_mode_requires_matching_passphrase
    Dir.mktmpdir do |dir|
      ENV["NEZHA_VAULT_PASSPHRASE"] = "correct horse battery staple"
      cipher = NezhaCyberBountyMcp::Crypto::VaultCipher.new(home: dir)
      record = cipher.encrypt({ "secret" => "value" })

      wrong = NezhaCyberBountyMcp::Crypto::VaultCipher.new(home: dir)
      ENV["NEZHA_VAULT_PASSPHRASE"] = "wrong passphrase"
      assert_raises(NezhaCyberBountyMcp::VaultError) { wrong.decrypt(record) }
    ensure
      ENV.delete("NEZHA_VAULT_PASSPHRASE")
    end
  end

  def test_redactor_masks_secrets
    masked = NezhaCyberBountyMcp::Support::Redactor.mask("abcdef123456")
    assert_includes masked, "*"
    refute_equal "abcdef123456", masked

    redacted = NezhaCyberBountyMcp::Support::Redactor.redact(
      "password" => "hunter2",
      "nested" => { "token" => "abcdef" },
      "plain" => "visible"
    )
    refute_equal "hunter2", redacted["password"]
    assert_equal "visible", redacted["plain"]
  end
end
