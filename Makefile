# 哪吒网络安全渗透MCP · Makefile
# 颜色、常用开发命令与自检入口。所有目标都可用 `make <target>` 调用。

SHELL := /bin/bash
.DEFAULT_GOAL := help
MAKEFLAGS += --no-print-directory

RUBY ?= ruby
BUNDLE ?= bundle
EXE := exe/nezha-cyber-bounty-mcp
GEM_NAME := nezha_cyber_bounty_mcp
VERSION := $(shell $(RUBY) -Ilib -e 'require "nezha_cyber_bounty_mcp/version"; print NezhaCyberBountyMcp::VERSION' 2>/dev/null)
PLATFORMS := $(shell $(RUBY) -Ilib -e 'require "nezha_cyber_bounty_mcp"; print NezhaCyberBountyMcp::Platforms::Registry.size' 2>/dev/null)
TOOLS := $(shell $(RUBY) -Ilib -e 'require "nezha_cyber_bounty_mcp"; print NezhaCyberBountyMcp.app.tools.names.size' 2>/dev/null)
SKILLS := $(shell $(RUBY) -Ilib -e 'require "nezha_cyber_bounty_mcp"; print NezhaCyberBountyMcp.app.skills.index.size' 2>/dev/null)

ifdef NO_COLOR
C_RESET :=
C_BOLD :=
C_DIM :=
C_RED :=
C_GREEN :=
C_YELLOW :=
C_BLUE :=
C_MAGENTA :=
C_CYAN :=
C_WHITE :=
else
ESC := $(shell printf '\033')
C_RESET := $(ESC)[0m
C_BOLD := $(ESC)[1m
C_DIM := $(ESC)[2m
C_RED := $(ESC)[31m
C_GREEN := $(ESC)[32m
C_YELLOW := $(ESC)[33m
C_BLUE := $(ESC)[34m
C_MAGENTA := $(ESC)[35m
C_CYAN := $(ESC)[36m
C_WHITE := $(ESC)[97m
endif

define banner
	@printf '\n$(C_BOLD)$(C_RED)  哪吒网络安全渗透MCP$(C_RESET) $(C_DIM)·$(C_RESET) $(C_CYAN)补天 / CNVD / 16 家 SRC$(C_RESET) $(C_DIM)·$(C_RESET) $(C_YELLOW)BAN=DDoS$(C_RESET)\n'
	@printf '  $(C_DIM)v$(VERSION) · Ruby $(shell $(RUBY) -e 'print RUBY_VERSION') · %s 平台 · %s 工具 · %s 技能$(C_RESET)\n\n' '$(PLATFORMS)' '$(TOOLS)' '$(SKILLS)'
endef

define step
	@printf '$(C_CYAN)▌$(C_RESET) $(C_BOLD)%s$(C_RESET)\n' '$(1)'
endef

define ok
	@printf '$(C_GREEN)✔$(C_RESET) %s\n' '$(1)'
endef

define warn
	@printf '$(C_YELLOW)▲$(C_RESET) %s\n' '$(1)'
endef

.PHONY: help install setup test syntax check build run mcp cli doctor status platforms skills goals docs-check clean release ci all

help: ## 显示本帮助
	$(call banner)
	@printf '$(C_BOLD)用法$(C_RESET)\n  make $(C_CYAN)<target>$(C_RESET)\n\n'
	@printf '$(C_BOLD)开发$(C_RESET)\n'
	@printf '  $(C_GREEN)install$(C_RESET)       安装依赖（bundle install）\n'
	@printf '  $(C_GREEN)setup$(C_RESET)         一键安装：依赖 + 环境诊断\n'
	@printf '  $(C_GREEN)test$(C_RESET)          运行 minitest 全量测试\n'
	@printf '  $(C_GREEN)syntax$(C_RESET)        检查所有 Ruby 文件语法\n'
	@printf '  $(C_GREEN)check$(C_RESET)         语法 + 测试 + JS 语法（有 node 时）\n'
	@printf '  $(C_GREEN)ci$(C_RESET)            本地 CI：check + gem build\n'
	@printf '  $(C_GREEN)build$(C_RESET)         构建 gem 包\n'
	@printf '  $(C_GREEN)clean$(C_RESET)         清理构建产物与临时文件\n'
	@printf '\n$(C_BOLD)运行$(C_RESET)\n'
	@printf '  $(C_GREEN)run$(C_RESET) / $(C_GREEN)mcp$(C_RESET)     启动 MCP stdio 服务端\n'
	@printf '  $(C_GREEN)cli$(C_RESET)           彩色 CLI 帮助（不入 MCP）\n'
	@printf '  $(C_GREEN)doctor$(C_RESET)        环境诊断\n'
	@printf '  $(C_GREEN)status$(C_RESET)        授权/登录态/报告/目标概览\n'
	@printf '  $(C_GREEN)platforms$(C_RESET)     平台矩阵\n'
	@printf '  $(C_GREEN)skills$(C_RESET)        技能库\n'
	@printf '  $(C_GREEN)goals$(C_RESET)         目标列表\n'
	@printf '\n$(C_BOLD)文档$(C_RESET)\n'
	@printf '  $(C_GREEN)docs-check$(C_RESET)    校验 GitBook SUMMARY.md 链接\n'
	@printf '  $(C_DIM)文档入口：doc/README.md · README.md$(C_RESET)\n\n'
	@printf '$(C_DIM)提示：$(C_RESET)NO_COLOR=1 make help 关闭颜色；make help 可随时回看。\n\n'

install: ## 安装依赖
	$(call step,安装依赖)
	$(BUNDLE) install
	$(call ok,依赖安装完成)

setup: install ## 一键安装：依赖 + 环境诊断
	$(call step,环境诊断)
	$(RUBY) $(EXE) doctor
	$(call ok,安装完成。下一步：make mcp，或查看 README 的「多客户端 MCP 安装」)

test: ## 运行测试
	$(call step,运行 minitest)
	$(BUNDLE) exec rake test
	$(call ok,测试通过)

syntax: ## Ruby 语法检查
	$(call step,Ruby 语法检查)
	@$(RUBY) -e 'files = Dir["{lib,exe,test}/**/*.rb"]; bad = []; files.each { |f| begin; RubyVM::InstructionSequence.compile_file(f); rescue SyntaxError => e; bad << "#{f}: #{e.message}"; end }; if bad.empty?; puts "  #{files.size} 个文件语法正确"; else; warn bad.join("\n"); exit 1; end'
	$(call ok,Ruby 语法检查通过)

check: syntax test ## 语法 + 测试 + 扩展检查
	$(call step,扩展 JavaScript 语法)
	@if command -v node >/dev/null 2>&1; then \
		node --check extension/background.js && node --check extension/popup.js; \
		printf '  JS 语法正确\n'; \
	else \
		printf '  未安装 node，跳过扩展 JS 检查\n'; \
	fi
	$(call ok,全部检查通过)

build: ## 构建 gem
	$(call step,构建 gem $(GEM_NAME)-$(VERSION).gem)
	gem build $(GEM_NAME).gemspec
	$(call ok,构建完成：$(GEM_NAME)-$(VERSION).gem)

run mcp: ## 启动 MCP stdio 服务端
	$(call step,启动 MCP（stdio；日志走 stderr）)
	$(RUBY) $(EXE) mcp

cli: ## 彩色 CLI 帮助
	$(RUBY) $(EXE) help

doctor: ## 环境诊断
	$(RUBY) $(EXE) doctor

status: ## 运行状态
	$(RUBY) $(EXE) status

platforms: ## 平台矩阵
	$(RUBY) $(EXE) platforms

skills: ## 技能库
	$(RUBY) $(EXE) skills

goals: ## 目标列表
	$(RUBY) $(EXE) goals

docs-check: ## 校验 GitBook SUMMARY 链接
	$(call step,校验 doc/SUMMARY.md)
	@$(RUBY) -e 'require "pathname"; root = Pathname("doc"); summary = root.join("SUMMARY.md"); abort "缺少 doc/SUMMARY.md" unless summary.exist?; missing = []; summary.read.scan(/\]\(([^)]+\.md)\)/).flatten.each { |link| next if link.start_with?("http"); missing << link unless root.join(link).exist? }; if missing.empty?; puts "  SUMMARY 链接全部存在"; else; puts "  缺失：#{missing.join(", ")}"; exit 1; end'
	$(call ok,文档检查完成)

clean: ## 清理构建产物
	$(call step,清理)
	@rm -rf pkg tmp coverage .yardoc && rm -f *.gem
	$(call ok,已清理 pkg/tmp/coverage/*.gem)

release: build ## 构建并提示发布
	$(call ok,构建完成：$(GEM_NAME)-$(VERSION).gem)
	$(call warn,发布前请确认 CHANGELOG、版本号与 git tag：gem push $(GEM_NAME)-$(VERSION).gem)

ci: check ## 本地 CI
	$(call step,gem build)
	@gem build $(GEM_NAME).gemspec >/dev/null && ls -lh $(GEM_NAME)-$(VERSION).gem
	$(call ok,CI 通过)

all: check build ## 全量检查 + 构建
