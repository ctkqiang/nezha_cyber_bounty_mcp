# frozen_string_literal: true

require "yaml"

module NezhaCyberBountyMcp
  module Skills
    # 技能加载器：读取 lib/nezha_cyber_bounty_mcp/skills/*.md。
    #
    # 每个技能文件由 YAML front matter + 中文正文组成：
    #   ---
    #   name: sqli
    #   title: SQL 注入（SQLi）
    #   platforms: [butian, cnvd, tencent]
    #   severity_hint: 高危~严重
    #   tags: [注入, 数据库]
    #   ---
    #   正文……
    class Loader
      FRONT_MATTER = /\A---\s*\n(.*?)\n---\s*\n(.*)\z/m
      ALLOWED_META_KEYS = %w[name title platforms severity_hint tags].freeze

      attr_reader :dir

      def initialize(dir:)
        @dir = File.expand_path(dir)
      end

      # 返回按标题排序的技能摘要列表。
      def index
        all.map do |skill|
          {
            "id" => skill["id"],
            "name" => skill["meta"]["name"],
            "title" => skill["meta"]["title"],
            "platforms" => Array(skill["meta"]["platforms"]),
            "severity_hint" => skill["meta"]["severity_hint"],
            "tags" => Array(skill["meta"]["tags"])
          }
        end.sort_by { |skill| skill["id"] }
      end

      # 全部技能（含正文），按文件名排序。
      def all
        return [] unless File.directory?(@dir)

        Dir.glob(File.join(@dir, "*.md")).sort.filter_map { |path| parse_file(path) }
      end

      def find(id)
        normalized = id.to_s.strip.downcase
        all.find { |skill| skill["id"] == normalized || skill["meta"]["name"].to_s.downcase == normalized }
      end

      def fetch!(id)
        find(id) || raise(ToolError, "技能不存在：#{id}。可用技能：#{index.map { |skill| skill['id'] }.join('、')}")
      end

      # 关键词搜索：标题、标签、正文均参与匹配。
      def search(query)
        keyword = query.to_s.strip.downcase
        return [] if keyword.empty?

        all.select do |skill|
          haystack = [skill["id"], skill["meta"]["title"], skill["meta"]["tags"].to_s, skill["body"]].join("\n").downcase
          haystack.include?(keyword)
        end
      end

      # 按漏洞类别挑选相关技能；没有匹配时回退到通用技能。
      def related(classes, platform: nil)
        wanted = Array(classes).map { |item| item.to_s.strip.downcase }.reject(&:empty?)
        return [] if wanted.empty?

        all.select do |skill|
          meta = skill["meta"]
          haystack = [skill["id"], meta["name"], meta["title"], Array(meta["tags"]).join(" ")].join(" ").downcase
          wanted.any? { |item| haystack.include?(item) }
        end
      end

      # 生成 Pentest 计划所需的技能集合：命中类别 + 总则。
      def playbook_sources(classes, platform: nil)
        picked = related(classes, platform: platform)
        general = find("general")
        ([general] + picked).compact.uniq { |skill| skill["id"] }
      end

      private

      def parse_file(path)
        raw = File.read(path)
        match = FRONT_MATTER.match(raw)
        raise ToolError, "技能文件 #{File.basename(path)} 缺少 front matter" unless match

        meta = normalize_meta(YAML.safe_load(match[1], permitted_classes: [Symbol], aliases: false) || {})
        body = match[2].strip
        {
          "id" => File.basename(path, ".md"),
          "path" => path,
          "meta" => meta,
          "body" => body
        }
      rescue Psych::SyntaxError => e
        raise ToolError, "技能文件 #{File.basename(path)} front matter 解析失败：#{e.message}"
      end

      def normalize_meta(meta)
        raise ToolError, "技能 front matter 必须是键值映射" unless meta.is_a?(Hash)

        normalized = meta.transform_keys(&:to_s).slice(*ALLOWED_META_KEYS)
        normalized["title"] ||= normalized["name"] || "未命名技能"
        normalized
      end
    end
  end
end
