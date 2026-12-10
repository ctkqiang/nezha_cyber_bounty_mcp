# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Frameworks
    # 安全框架目录：MITRE ATT&CK、STRIDE、PASTA、OWASP Top 10 2021、
    # NIST CSF 2.0 与 NIST SP 800-115。
    # 映射用于威胁建模与报告补充，不替代人工判断。
    module Catalog
      OWASP = {
        "A01" => "Broken Access Control（访问控制失效）",
        "A02" => "Cryptographic Failures（加密失败）",
        "A03" => "Injection（注入）",
        "A04" => "Insecure Design（不安全设计）",
        "A05" => "Security Misconfiguration（安全配置错误）",
        "A06" => "Vulnerable and Outdated Components（易受攻击和过时的组件）",
        "A07" => "Identification and Authentication Failures（识别和认证失败）",
        "A08" => "Software and Data Integrity Failures（软件和数据完整性失败）",
        "A09" => "Security Logging and Monitoring Failures（安全日志和监控失败）",
        "A10" => "Server-Side Request Forgery（服务端请求伪造）"
      }.freeze

      STRIDE = {
        "S" => "Spoofing（身份伪造）",
        "T" => "Tampering（篡改）",
        "R" => "Repudiation（抵赖）",
        "I" => "Information Disclosure（信息泄露）",
        "D" => "Denial of Service（拒绝服务）",
        "E" => "Elevation of Privilege（权限提升）"
      }.freeze

      PASTA = {
        1 => "定义目标（Define Objectives）",
        2 => "定义技术范围（Define Technical Scope）",
        3 => "应用分解（Application Decomposition）",
        4 => "威胁分析（Threat Analysis）",
        5 => "漏洞分析（Vulnerability Analysis）",
        6 => "攻击建模（Attack Modeling）",
        7 => "风险与影响分析（Risk & Impact Analysis）"
      }.freeze

      NIST_CSF = {
        "GV" => "Govern（治理）",
        "ID" => "Identify（识别）",
        "PR" => "Protect（保护）",
        "DE" => "Detect（检测）",
        "RS" => "Respond（响应）",
        "RC" => "Recover（恢复）"
      }.freeze

      NIST_800_115 = %w[Planning Discovery Attack Reporting].freeze

      MITRE_TACTICS = {
        "TA0043" => "Reconnaissance（侦察）",
        "TA0042" => "Resource Development（资源开发）",
        "TA0001" => "Initial Access（初始访问）",
        "TA0002" => "Execution（执行）",
        "TA0003" => "Persistence（持久化）",
        "TA0004" => "Privilege Escalation（权限提升）",
        "TA0005" => "Defense Evasion（防御规避）",
        "TA0006" => "Credential Access（凭据访问）",
        "TA0007" => "Discovery（发现）",
        "TA0008" => "Lateral Movement（横向移动）",
        "TA0009" => "Collection（收集）",
        "TA0011" => "Command and Control（命令与控制）",
        "TA0010" => "Exfiltration（数据外传）",
        "TA0040" => "Impact（影响）"
      }.freeze

      MITRE_TECHNIQUES = {
        "T1003" => "OS Credential Dumping（操作系统凭据转储）",
        "T1005" => "Data from Local System（本地系统数据）",
        "T1021" => "Remote Services（远程服务）",
        "T1053" => "Scheduled Task/Job（计划任务/作业）",
        "T1059" => "Command and Scripting Interpreter（命令与脚本解释器）",
        "T1059.007" => "JavaScript",
        "T1068" => "Exploitation for Privilege Escalation（利用漏洞提权）",
        "T1078" => "Valid Accounts（有效账户）",
        "T1090" => "Proxy（代理）",
        "T1105" => "Ingress Tool Transfer（入口工具传输）",
        "T1110" => "Brute Force（暴力破解）",
        "T1119" => "Automated Collection（自动化收集）",
        "T1136" => "Create Account（创建账户）",
        "T1185" => "Browser Session Hijacking（浏览器会话劫持）",
        "T1189" => "Drive-by Compromise（路过式攻击）",
        "T1190" => "Exploit Public-Facing Application（利用面向公众的应用）",
        "T1195" => "Supply Chain Compromise（供应链入侵）",
        "T1195.002" => "Compromise Software Supply Chain（软件供应链入侵）",
        "T1204" => "User Execution（用户执行）",
        "T1213" => "Data from Information Repositories（信息仓库数据）",
        "T1499" => "Endpoint Denial of Service（端点拒绝服务）",
        "T1505.003" => "Web Shell（Web Shell）",
        "T1530" => "Data from Cloud Storage（云存储数据）",
        "T1539" => "Steal Web Session Cookie（窃取 Web 会话 Cookie）",
        "T1547" => "Boot or Logon Autostart Execution（开机/登录自启动执行）",
        "T1548" => "Abuse Elevation Control Mechanism（滥用提权控制机制）",
        "T1552" => "Unsecured Credentials（不安全凭据）",
        "T1552.005" => "Cloud Instance Metadata API（云实例元数据 API）",
        "T1556" => "Modify Authentication Process（修改认证过程）",
        "T1558" => "Steal or Forge Kerberos Tickets（窃取或伪造 Kerberos 票据）",
        "T1562" => "Impair Defenses（破坏防御）",
        "T1565" => "Data Manipulation（数据篡改）",
        "T1566" => "Phishing（钓鱼）",
        "T1570" => "Lateral Tool Transfer（横向工具传输）",
        "T1657" => "Financial Theft（金融盗窃）",
        "T1027" => "Obfuscated Files or Information（混淆文件或信息）"
      }.freeze

      # 每类漏洞的跨框架映射。
      # 说明：OWASP 映射为 2021 版；NIST CSF 为 2.0；SP 800-115 为测试阶段。
      CLASSES = {
        "sqli" => {
          "display" => "SQL 注入",
          "aliases" => ["sqli", "sql injection", "sql注入", "sql 注入", "sql-injection"],
          "mitre" => { "tactics" => %w[TA0001 TA0009], "techniques" => %w[T1190 T1005] },
          "stride" => %w[T I], "pasta" => [4, 5, 6, 7],
          "owasp" => %w[A03], "nist_csf" => %w[PR DE RS],
          "nist_800_115" => %w[Discovery Attack Reporting]
        },
        "xss" => {
          "display" => "跨站脚本（XSS）",
          "aliases" => ["xss", "cross-site scripting", "跨站脚本", "cross site scripting"],
          "mitre" => { "tactics" => %w[TA0001 TA0009], "techniques" => %w[T1189 T1059.007 T1539] },
          "stride" => %w[S T I], "pasta" => [4, 5, 6, 7],
          "owasp" => %w[A03], "nist_csf" => %w[PR DE RS],
          "nist_800_115" => %w[Discovery Attack Reporting]
        },
        "ssrf" => {
          "display" => "服务端请求伪造（SSRF）",
          "aliases" => ["ssrf", "server-side request forgery", "服务端请求伪造", "server side request forgery"],
          "mitre" => { "tactics" => %w[TA0001 TA0007 TA0009], "techniques" => %w[T1190 T1090 T1552.005] },
          "stride" => %w[I E], "pasta" => [4, 5, 6, 7],
          "owasp" => %w[A10], "nist_csf" => %w[ID PR DE RS],
          "nist_800_115" => %w[Discovery Attack Reporting]
        },
        "idor" => {
          "display" => "越权访问与 IDOR",
          "aliases" => ["idor", "越权", "broken object level authorization", "bola", "insecure direct object reference"],
          "mitre" => { "tactics" => %w[TA0009 TA0010], "techniques" => %w[T1078 T1530 T1119] },
          "stride" => %w[I E], "pasta" => [4, 5, 6, 7],
          "owasp" => %w[A01], "nist_csf" => %w[ID PR DE RS],
          "nist_800_115" => %w[Discovery Attack Reporting]
        },
        "rce" => {
          "display" => "远程代码执行（RCE）",
          "aliases" => ["rce", "remote code execution", "远程代码执行", "命令注入", "command injection", "os command injection"],
          "mitre" => { "tactics" => %w[TA0001 TA0002], "techniques" => %w[T1190 T1059 T1105] },
          "stride" => %w[T E], "pasta" => [4, 5, 6, 7],
          "owasp" => %w[A03], "nist_csf" => %w[PR DE RS RC],
          "nist_800_115" => %w[Discovery Attack Reporting]
        },
        "file-upload" => {
          "display" => "文件上传",
          "aliases" => ["file upload", "file-upload", "上传", "unrestricted upload", "webshell"],
          "mitre" => { "tactics" => %w[TA0001 TA0002], "techniques" => %w[T1505.003 T1105] },
          "stride" => %w[T E], "pasta" => [4, 5, 6, 7],
          "owasp" => %w[A04], "nist_csf" => %w[PR DE RS],
          "nist_800_115" => %w[Discovery Attack Reporting]
        },
        "auth-bypass" => {
          "display" => "认证绕过与会话缺陷",
          "aliases" => ["auth bypass", "authentication bypass", "认证绕过", "session", "会话", "jwt", "oauth"],
          "mitre" => { "tactics" => %w[TA0001 TA0006 TA0004], "techniques" => %w[T1078 T1110 T1556] },
          "stride" => %w[S E], "pasta" => [4, 5, 6, 7],
          "owasp" => %w[A07], "nist_csf" => %w[ID PR DE RS],
          "nist_800_115" => %w[Discovery Attack Reporting]
        },
        "info-disclosure" => {
          "display" => "敏感信息泄露",
          "aliases" => ["info disclosure", "information disclosure", "信息泄露", "sensitive information", "data exposure"],
          "mitre" => { "tactics" => %w[TA0009 TA0010], "techniques" => %w[T1552 T1213] },
          "stride" => %w[I], "pasta" => [4, 5, 7],
          "owasp" => %w[A01], "nist_csf" => %w[PR DE RS],
          "nist_800_115" => %w[Discovery Reporting]
        },
        "csrf" => {
          "display" => "跨站请求伪造（CSRF）",
          "aliases" => ["csrf", "cross-site request forgery", "跨站请求伪造"],
          "mitre" => { "tactics" => %w[TA0001 TA0009], "techniques" => %w[T1185 T1204] },
          "stride" => %w[S T], "pasta" => [4, 5, 6, 7],
          "owasp" => %w[A01], "nist_csf" => %w[PR DE],
          "nist_800_115" => %w[Discovery Attack Reporting]
        },
        "business-logic" => {
          "display" => "业务逻辑漏洞",
          "aliases" => ["business logic", "业务逻辑", "logic flaw", "logic bug", "race condition"],
          "mitre" => { "tactics" => %w[TA0009 TA0040], "techniques" => %w[T1565 T1657] },
          "stride" => %w[T R E], "pasta" => [1, 4, 5, 7],
          "owasp" => %w[A04], "nist_csf" => %w[GV ID PR DE RS],
          "nist_800_115" => %w[Planning Discovery Attack Reporting]
        },
        "unauthorized-access" => {
          "display" => "未授权访问",
          "aliases" => ["unauthorized access", "未授权访问", "exposed service", "default credential"],
          "mitre" => { "tactics" => %w[TA0001 TA0008], "techniques" => %w[T1078 T1021] },
          "stride" => %w[S I E], "pasta" => [4, 5, 6, 7],
          "owasp" => %w[A01 A07], "nist_csf" => %w[ID PR DE],
          "nist_800_115" => %w[Discovery Attack Reporting]
        },
        "deserialization" => {
          "display" => "不安全反序列化",
          "aliases" => ["deserialization", "反序列化", "insecure deserialization", "ysoserial"],
          "mitre" => { "tactics" => %w[TA0001 TA0002], "techniques" => %w[T1190 T1059] },
          "stride" => %w[T E], "pasta" => [4, 5, 6, 7],
          "owasp" => %w[A08], "nist_csf" => %w[PR DE RS],
          "nist_800_115" => %w[Discovery Attack Reporting]
        },
        "xxe" => {
          "display" => "XML 外部实体注入（XXE）",
          "aliases" => ["xxe", "xml external entity", "外部实体"],
          "mitre" => { "tactics" => %w[TA0001 TA0009], "techniques" => %w[T1190 T1005] },
          "stride" => %w[I T], "pasta" => [4, 5, 6, 7],
          "owasp" => %w[A05], "nist_csf" => %w[PR DE],
          "nist_800_115" => %w[Discovery Attack Reporting]
        },
        "supply-chain" => {
          "display" => "软件供应链风险",
          "aliases" => ["supply chain", "供应链", "dependency confusion", "ci/cd"],
          "mitre" => { "tactics" => %w[TA0042 TA0001], "techniques" => %w[T1195 T1195.002] },
          "stride" => %w[T E], "pasta" => [2, 3, 4, 7],
          "owasp" => %w[A06 A08], "nist_csf" => %w[GV ID PR DE],
          "nist_800_115" => %w[Planning Discovery Reporting]
        },
        "phishing" => {
          "display" => "钓鱼与社会工程",
          "aliases" => ["phishing", "钓鱼", "social engineering", "社会工程"],
          "mitre" => { "tactics" => %w[TA0001], "techniques" => %w[T1566 T1204] },
          "stride" => %w[S], "pasta" => [1, 4, 6, 7],
          "owasp" => %w[A07], "nist_csf" => %w[GV PR DE RS],
          "nist_800_115" => %w[Planning Reporting]
        },
        "credential-access" => {
          "display" => "凭据访问",
          "aliases" => ["credential", "凭据", "credential access", "password", "kerberoasting", "dcsync"],
          "mitre" => { "tactics" => %w[TA0006], "techniques" => %w[T1110 T1003 T1558] },
          "stride" => %w[S E], "pasta" => [4, 5, 6, 7],
          "owasp" => %w[A07], "nist_csf" => %w[PR DE RS],
          "nist_800_115" => %w[Discovery Attack Reporting]
        },
        "privilege-escalation" => {
          "display" => "权限提升",
          "aliases" => ["privilege escalation", "提权", "privesc", "elevation of privilege"],
          "mitre" => { "tactics" => %w[TA0004], "techniques" => %w[T1068 T1548] },
          "stride" => %w[E], "pasta" => [4, 5, 6, 7],
          "owasp" => %w[A01], "nist_csf" => %w[PR DE RS],
          "nist_800_115" => %w[Discovery Attack Reporting]
        },
        "lateral-movement" => {
          "display" => "横向移动",
          "aliases" => ["lateral movement", "横向移动", "pass the hash", "psexec"],
          "mitre" => { "tactics" => %w[TA0008], "techniques" => %w[T1021 T1570] },
          "stride" => %w[E], "pasta" => [4, 6, 7],
          "owasp" => [], "nist_csf" => %w[PR DE RS],
          "nist_800_115" => %w[Discovery Attack Reporting]
        },
        "persistence" => {
          "display" => "持久化",
          "aliases" => ["persistence", "持久化", "golden ticket", "wmi event subscription"],
          "mitre" => { "tactics" => %w[TA0003], "techniques" => %w[T1547 T1053 T1136] },
          "stride" => %w[T E], "pasta" => [4, 6, 7],
          "owasp" => [], "nist_csf" => %w[PR DE RS],
          "nist_800_115" => %w[Discovery Attack Reporting]
        },
        "evasion" => {
          "display" => "防御规避",
          "aliases" => ["evasion", "规避", "defense evasion", "amsi", "edr bypass"],
          "mitre" => { "tactics" => %w[TA0005], "techniques" => %w[T1562 T1027] },
          "stride" => %w[R E], "pasta" => [4, 6, 7],
          "owasp" => [], "nist_csf" => %w[DE RS],
          "nist_800_115" => %w[Discovery Reporting]
        },
        "dos" => {
          "display" => "拒绝服务（仅分类，禁止执行）",
          "aliases" => ["dos", "ddos", "拒绝服务", "denial of service"],
          "mitre" => { "tactics" => %w[TA0040], "techniques" => %w[T1499] },
          "stride" => %w[D], "pasta" => [4, 7],
          "owasp" => [], "nist_csf" => %w[DE RS RC],
          "nist_800_115" => %w[Planning Reporting]
        },
        "generic" => {
          "display" => "通用 Web/API 漏洞",
          "aliases" => ["generic", "其他", "other", "api", "web"],
          "mitre" => { "tactics" => %w[TA0001 TA0009], "techniques" => %w[T1190] },
          "stride" => %w[T I], "pasta" => [1, 4, 5, 7],
          "owasp" => %w[A04], "nist_csf" => %w[PR DE RS],
          "nist_800_115" => %w[Discovery Attack Reporting]
        }
      }.freeze

      module_function

      def find(vuln_class)
        normalized = normalize(vuln_class)
        CLASSES.find do |id, entry|
          id == normalized || Array(entry["aliases"]).any? { |item| normalize(item) == normalized }
        end&.last
      end

      def normalize(value)
        value.to_s.downcase.strip.gsub(/[\s_\-]+/, " ")
      end

      def list
        CLASSES.map do |id, entry|
          {
            "id" => id,
            "display" => entry["display"],
            "aliases" => entry["aliases"],
            "frameworks" => %w[mitre stride pasta owasp nist]
          }
        end
      end

      def technique(id)
        { "id" => id, "name" => MITRE_TECHNIQUES.fetch(id, id) }
      end

      def tactic(id)
        { "id" => id, "name" => MITRE_TACTICS.fetch(id, id) }
      end
    end
  end
end
