# frozen_string_literal: true

module NezhaCyberBountyMcp
  # 组合根：把配置、保险库、授权范围、技能、报告、目标引擎、桥接服务与工具表装配在一起。
  # 所有组件互相解耦，只依赖接口不依赖具体实现。
  class App
    attr_reader :config, :vault, :scope, :skills, :reports, :dedupe, :bridge, :goals

    def initialize(config: nil)
      @config = config || Config.new
      @vault = Vault.new(config: @config)
      @scope = Scope::Guard.new(config: @config)
      @skills = Skills::Loader.new(dir: @config.skills_dir)
      @reports = Report::Store.new(config: @config)
      @dedupe = Report::Dedupe.new(reports: @reports)
      @bridge = BrowserBridge::Server.new(config: @config, vault: @vault, reports: @reports)
      @goals = Goals::Engine.new(config: @config, app: self)
      @tools = Registry::ToolRegistry.new(self)
    end

    def tools
      @tools
    end

    def platform(name)
      Platforms::Registry.find(name)
    end

    def validator
      Report::Validator.new(scope: @scope, dedupe: @dedupe)
    end

    def builder
      Report::Builder.new(reports: @reports, skills: @skills)
    end
  end
end
