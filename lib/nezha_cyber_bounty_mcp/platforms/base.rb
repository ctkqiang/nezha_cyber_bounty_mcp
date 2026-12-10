# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    # 平台适配器基类。
    #
    # 约定：
    #   - 所有国内平台默认 login_mode: :manual（补天/CNVD/SRC 普遍有验证码与 2FA）；
    #   - 提交默认走浏览器桥接（bridge）：扩展在用户已登录的浏览器里填表；
    #   - 只有显式配置了直连端点并导入登录态时，才允许 direct 提交。
    class Base
      DEFAULT_FORM_FIELDS = {
        "title" => "漏洞名称",
        "asset" => "目标域名/业务",
        "vuln_class" => "漏洞类型",
        "severity" => "危害等级",
        "summary" => "漏洞简述",
        "steps" => "复现步骤",
        "impact" => "漏洞影响",
        "remediation" => "修复建议",
        "evidence" => "证明与证据"
      }.freeze

      class << self
        attr_reader :meta

        def configure(**meta)
          @meta = meta.freeze
          Platforms::Registry.register(self)
        end

        def instance
          @instance ||= new
        end
      end

      def name = self.class.meta.fetch(:name).to_s
      def display_name = self.class.meta.fetch(:display_name)
      def kind = self.class.meta.fetch(:kind)
      def homepage = self.class.meta[:homepage]
      def submit_url = self.class.meta[:submit_url] || homepage
      def login_mode = self.class.meta.fetch(:login_mode, :manual)
      def submit_mode = self.class.meta.fetch(:submit_mode, :bridge)
      def login_note = self.class.meta[:login_note]
      def submit_hint = self.class.meta[:submit_hint]
      def notes = Array(self.class.meta[:notes])
      def cookie_domains = Array(self.class.meta[:cookie_domains])
      def supports_email = self.class.meta.fetch(:supports_email, false)
      def direct_endpoint = self.class.meta[:direct_endpoint]

      def form_fields
        self.class.meta[:form_fields] || DEFAULT_FORM_FIELDS
      end

      # 手动登录是否是当前平台唯一可靠方式。
      def manual_login_required?
        login_mode == :manual
      end

      def to_h
        {
          "name" => name,
          "display_name" => display_name,
          "kind" => kind.to_s,
          "homepage" => homepage,
          "submit_url" => submit_url,
          "login_mode" => login_mode.to_s,
          "submit_mode" => submit_mode.to_s,
          "manual_login_required" => manual_login_required?,
          "supports_email" => supports_email,
          "direct_endpoint_configured" => !direct_endpoint.nil?,
          "cookie_domains" => cookie_domains,
          "login_note" => login_note,
          "submit_hint" => submit_hint,
          "form_fields" => form_fields,
          "notes" => notes
        }
      end
    end
  end
end
