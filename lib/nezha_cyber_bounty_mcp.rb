# frozen_string_literal: true

require "json"
require "time"

require_relative "nezha_cyber_bounty_mcp/version"
require_relative "nezha_cyber_bounty_mcp/errors"
require_relative "nezha_cyber_bounty_mcp/config"
require_relative "nezha_cyber_bounty_mcp/mode"
require_relative "nezha_cyber_bounty_mcp/support/redactor"
require_relative "nezha_cyber_bounty_mcp/crypto/vault_cipher"
require_relative "nezha_cyber_bounty_mcp/vault"
require_relative "nezha_cyber_bounty_mcp/guards/ban_list"
require_relative "nezha_cyber_bounty_mcp/scope/guard"
require_relative "nezha_cyber_bounty_mcp/frameworks/catalog"
require_relative "nezha_cyber_bounty_mcp/frameworks/mapper"
require_relative "nezha_cyber_bounty_mcp/frameworks/threat_model"
require_relative "nezha_cyber_bounty_mcp/recon/credentials"
require_relative "nezha_cyber_bounty_mcp/recon/http_client"
require_relative "nezha_cyber_bounty_mcp/recon/fofa"
require_relative "nezha_cyber_bounty_mcp/recon/censys"

require_relative "nezha_cyber_bounty_mcp/browser_bridge/command_queue"
require_relative "nezha_cyber_bounty_mcp/browser_bridge/server"

require_relative "nezha_cyber_bounty_mcp/platforms/registry"
require_relative "nezha_cyber_bounty_mcp/platforms/base"
Dir[File.join(__dir__, "nezha_cyber_bounty_mcp/platforms/*.rb")].sort.each do |path|
  next if %w[base.rb registry.rb].include?(File.basename(path))

  require path
end
Dir[File.join(__dir__, "nezha_cyber_bounty_mcp/platforms/src/*.rb")].sort.each { |path| require path }

require_relative "nezha_cyber_bounty_mcp/skills/loader"

require_relative "nezha_cyber_bounty_mcp/report/cvss"
require_relative "nezha_cyber_bounty_mcp/report/draft"
require_relative "nezha_cyber_bounty_mcp/report/store"
require_relative "nezha_cyber_bounty_mcp/report/dedupe"
require_relative "nezha_cyber_bounty_mcp/report/builder"
require_relative "nezha_cyber_bounty_mcp/report/validator"
require_relative "nezha_cyber_bounty_mcp/report/submission_payload"

require_relative "nezha_cyber_bounty_mcp/goals/engine"

require_relative "nezha_cyber_bounty_mcp/registry/tool"
require_relative "nezha_cyber_bounty_mcp/tools/base"
Dir[File.join(__dir__, "nezha_cyber_bounty_mcp/tools/*.rb")].sort.each do |path|
  next if File.basename(path) == "base.rb"

  require path
end
require_relative "nezha_cyber_bounty_mcp/registry/tool_registry"

require_relative "nezha_cyber_bounty_mcp/mcp/prompts"
require_relative "nezha_cyber_bounty_mcp/mcp/logger"
require_relative "nezha_cyber_bounty_mcp/mcp/client_config"
require_relative "nezha_cyber_bounty_mcp/mcp/clipboard"
require_relative "nezha_cyber_bounty_mcp/mcp/server"

require_relative "nezha_cyber_bounty_mcp/app"
require_relative "nezha_cyber_bounty_mcp/cli"

module NezhaCyberBountyMcp
  class << self
    def app
      @app ||= App.new
    end

    def reset_app!
      @app = nil
    end
  end
end
