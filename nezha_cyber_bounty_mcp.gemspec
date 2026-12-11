# frozen_string_literal: true

require_relative "lib/nezha_cyber_bounty_mcp/version"

Gem::Specification.new do |spec|
  spec.name = "nezha_cyber_bounty_mcp"
  spec.version = NezhaCyberBountyMcp::VERSION
  spec.authors = ["哪吒网络安全的钟智强"]
  spec.email = ["johnmelodymel@qq.com"]

  spec.summary = "中国漏洞赏金 MCP：补天、CNVD 与 33 家中国 SRC 的授权测试、FOFA/Censys 侦察、自动目标与报告提交工作台。"
  spec.description = <<~DESC
    纯 Ruby 实现的 MCP stdio 服务端，面向中国漏洞赏金平台：
    补天、CNVD、腾讯 TSRC、小米 MiSRC、快手 KSRC 等 33 家平台。
    包含授权范围守卫、BAN=DDoS 封禁守卫、AES-256-GCM 凭证保险库、
    44 个工具（含 FOFA/Censys 被动侦察、bounty_auto 自动赏金、
    MITRE/STRIDE/PASTA/OWASP/NIST 框架映射）、
    246 个技能（14 个内置 + 232 个上游中文翻译）、
    自动目标引擎与循环工程、彩色 CLI、报告七道门、CVSS 3.1 计算，
    以及配合 Chrome/Edge 扩展的本地浏览器桥接，
    实现登录态同步、表单自动填充与提交回执回传。
  DESC
  spec.homepage = "https://github.com/ctkqiang/nezha_cyber_bounty_mcp"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.2.0"
  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/main/CHANGELOG.md"
  spec.metadata["rubygems_mfa_required"] = "true"

  # 包含 lib（含 skills/*.md）、exe、浏览器扩展与文档；不依赖 git ls-files，
  # 保证新克隆/未提交的文件也能完整打包。
  spec.files = Dir.chdir(__dir__) do
    %w[lib/**/* exe/* extension/**/* sig/**/* doc/**/* assets/**/* Makefile .gitbook.yaml
       THIRD_PARTY_NOTICES.md README.md CHANGELOG.md LICENSE.txt]
      .flat_map { |pattern| Dir.glob(pattern, File::FNM_DOTMATCH) }
      .select { |path| File.file?(path) }
      .sort
  end
  spec.bindir = "exe"
  spec.executables = spec.files.grep(%r{\Aexe/}) { |path| File.basename(path) }
  spec.require_paths = ["lib"]
end
