# frozen_string_literal: true

module NezhaCyberBountyMcp
  # 所有自定义异常的基类。
  class Error < StandardError; end

  # 配置无效（路径、端口、绑定了非回环地址等）。
  class ConfigurationError < Error; end

  # 授权范围缺失、过期或目标不在范围内。
  class ScopeError < Error; end

  # 命中封禁动作（DDoS / 压力测试等）。
  class BannedActionError < Error; end

  # 保险库读写或解密失败。
  class VaultError < Error; end

  # 报告校验未通过。
  class ValidationError < Error; end

  # 平台不存在或平台能力不支持。
  class PlatformError < Error; end

  # 浏览器桥接服务异常。
  class BridgeError < Error; end

  # 工具调用参数错误。
  class ToolError < Error; end
end
