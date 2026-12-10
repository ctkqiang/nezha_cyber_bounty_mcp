# frozen_string_literal: true

module NezhaCyberBountyMcp
  module MCP
    # 跨平台剪贴板（可选）：macOS pbcopy、Wayland wl-copy、
    # X11 xclip/xsel、Windows clip。失败时静默返回 false。
    module Clipboard
      COMMANDS = [
        ["pbcopy", []],
        ["wl-copy", []],
        ["xclip", ["-selection", "clipboard"]],
        ["xsel", ["--clipboard", "--input"]],
        ["clip", []]
      ].freeze

      module_function

      def copy(text, writer: nil)
        if writer
          writer.write(text)
          writer.flush if writer.respond_to?(:flush)
          return true
        end

        command = command_for_platform
        return false unless command

        IO.popen(command, "w") { |io| io.write(text) }
        true
      rescue SystemCallError, IOError
        false
      end

      def command_for_platform
        COMMANDS.each do |name, args|
          next unless executable?(name)

          return [name, *args]
        end
        nil
      end

      def executable?(name)
        ENV.fetch("PATH", "").split(File::PATH_SEPARATOR).any? do |dir|
          path = File.join(dir, name)
          File.file?(path) && File.executable?(path)
        end
      end
    end
  end
end
