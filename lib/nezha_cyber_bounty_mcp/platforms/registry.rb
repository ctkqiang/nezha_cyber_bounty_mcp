# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    # 平台注册表：每个平台适配器独立文件、独立类，注册后自动可发现。
    # 新增平台只需在 platforms/src/ 下放一个文件并调用 configure。
    module Registry
      @platforms = {}

      class << self
        def register(klass)
          meta = klass.meta
          raise PlatformError, "平台 #{klass} 缺少 name" unless meta && meta[:name]

          name = meta[:name].to_sym
          @platforms[name] = klass.instance
        end

        def all
          @platforms.values.sort_by { |platform| platform.display_name }
        end

        def names
          @platforms.keys
        end

        def find(name)
          return nil if name.nil?

          @platforms[name.to_s.downcase.to_sym]
        end

        def find!(name)
          find(name) || raise(PlatformError, "未知平台 #{name.inspect}。可用平台：#{names.join('、')}")
        end

        def src
          all.select { |platform| platform.kind == :src }
        end

        def size
          @platforms.size
        end
      end
    end
  end
end
