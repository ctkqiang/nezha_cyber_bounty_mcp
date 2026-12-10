# frozen_string_literal: true

require "securerandom"
require "time"

module NezhaCyberBountyMcp
  module BrowserBridge
    # 浏览器扩展与 MCP 之间的命令队列（线程安全，支持长轮询）。
    class CommandQueue
      Command = Struct.new(
        :id, :type, :payload, :status, :created_at, :delivered_at, :result, :completed_at,
        keyword_init: true
      )

      def initialize
        @mutex = Mutex.new
        @condition = ConditionVariable.new
        @commands = {}
      end

      def push(type:, payload: {})
        command = Command.new(
          id: SecureRandom.hex(8),
          type: type.to_s,
          payload: payload,
          status: :pending,
          created_at: Time.now.utc
        )
        @mutex.synchronize do
          @commands[command.id] = command
          @condition.broadcast
        end
        command
      end

      # 长轮询取命令；超时返回 nil。
      def pop(timeout: 20)
        deadline = Time.now + timeout.to_f
        @mutex.synchronize do
          loop do
            command = @commands.values.find { |item| item.status == :pending }
            if command
              command.status = :delivered
              command.delivered_at = Time.now.utc
              return command
            end

            remaining = deadline - Time.now
            return nil if remaining <= 0

            @condition.wait(@mutex, remaining)
          end
        end
      end

      def complete(id, ok:, detail: nil)
        @mutex.synchronize do
          command = @commands[id.to_s]
          return nil unless command

          command.status = ok ? :done : :failed
          command.result = detail.to_s
          command.completed_at = Time.now.utc
          command
        end
      end

      def find(id)
        @mutex.synchronize { @commands[id.to_s] }
      end

      def snapshot
        @mutex.synchronize { @commands.values.sort_by(&:created_at).map { |command| serialize(command) } }
      end

      def pending_count
        @mutex.synchronize { @commands.values.count { |item| %i[pending delivered].include?(item.status) } }
      end

      def serialize(command)
        {
          "id" => command.id,
          "type" => command.type,
          "payload" => command.payload,
          "status" => command.status.to_s,
          "created_at" => command.created_at&.iso8601,
          "delivered_at" => command.delivered_at&.iso8601,
          "result" => command.result,
          "completed_at" => command.completed_at&.iso8601
        }
      end
    end
  end
end
