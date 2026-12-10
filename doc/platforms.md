# 平台矩阵

共 33 家平台适配器，一平台一文件，注册表自动发现。

| 标识 | 平台 | 类型 | 登录 | 提交 |
| --- | --- | --- | --- | --- |
| `butian` | 补天漏洞响应平台 | 公益/企业 SRC | 手动（验证码/风控） | 桥接填表 |
| `cnvd` | 国家信息安全漏洞共享平台 | 国家平台 | 手动 | 桥接填表 / `.eml` 邮件草稿 |
| `tencent` | 腾讯 TSRC | 企业 SRC | 手动（2FA） | 桥接填表 |
| `xiaomi` | 小米 MiSRC | 企业 SRC | 手动 | 桥接填表 |
| `kuaishou` | 快手 KSRC | 企业 SRC | 手动 | 桥接填表 |
| `alibaba` | 阿里 ASRC | 企业 SRC | 手动 | 桥接填表 |
| `bytedance` | 字节 ByteSRC | 企业 SRC | 手动 | 桥接填表 |
| `baidu` | 百度 BSRC | 企业 SRC | 手动 | 桥接填表 |
| `jd` | 京东 JSRC | 企业 SRC | 手动 | 桥接填表 |
| `meituan` | 美团 MSRC | 企业 SRC | 手动 | 桥接填表 |
| `didi` | 滴滴 DSRC | 企业 SRC | 手动 | 桥接填表 |
| `huawei` | 华为 SRC | 企业 SRC | 手动 | 桥接填表 |
| `360` | 360 SRC | 企业 SRC | 手动 | 桥接填表 |
| `netease` | 网易 NSRC | 企业 SRC | 手动 | 桥接填表 |
| `oppo` | OPPO OSRC | 企业 SRC | 手动 | 桥接填表 |
| `vivo` | vivo vSRC | 企业 SRC | 手动 | 桥接填表 |
| `ctrip` | 携程 Ctrip SRC | 企业 SRC | 手动 | 桥接填表 |
| `vip` | 唯品会 VIP SRC | 企业 SRC | 手动 | 桥接填表 |
| `bilibili` | 哔哩哔哩 BILISRC | 企业 SRC | 手动 | 桥接填表 |
| `weibo` | 微博 WSRC | 企业 SRC | 手动 | 桥接填表 |
| `xiaohongshu` | 小红书 XHSRC | 企业 SRC | 手动 | 桥接填表 |
| `pinduoduo` | 拼多多 PDD SRC | 企业 SRC | 手动 | 桥接填表 |
| `honor` | 荣耀 HONOR SRC | 企业 SRC | 手动 | 桥接填表 |
| `dji` | 大疆 DJI SRC | 企业 SRC | 手动 | 桥接填表 |
| `lixiang` | 理想汽车 Li Auto SRC | 企业 SRC | 手动 | 桥接填表 |
| `webank` | 微众银行 WeBank SRC | 企业 SRC | 手动 | 桥接填表 |
| `futunn` | 富途 Futunn SRC | 企业 SRC | 手动 | 桥接填表 |
| `eastmoney` | 东方财富 Eastmoney SRC | 企业 SRC | 手动 | 桥接填表 |
| `beike` | 贝壳 Beike SRC | 企业 SRC | 手动 | 桥接填表 |
| `58` | 58 同城 58 SRC | 企业 SRC | 手动 | 桥接填表 |
| `sina` | 新浪 Sina SRC | 企业 SRC | 手动 | 桥接填表 |
| `wps` | 金山办公 WPS SRC | 企业 SRC | 手动 | 桥接填表 |
| `yonyou` | 用友 Yonyou SRC | 企业 SRC | 手动 | 桥接填表 |

## 为什么全部是手动登录

- 补天登录带图形验证码与风控；
- CNVD 需要注册/登录；
- 企业 SRC 普遍有 2FA、短信或扫码。

本工具不会实现自动登录、验证码识别或 2FA 绕过。流程是：

```text
浏览器手动登录 → 扩展读取 Cookie（含 HttpOnly）
→ POST /session → 保险库加密保存 session:<platform>
```

`auth_status` 只显示掩码与 Cookie 数量，不返回值。

## 平台元数据

每个适配器通过 `configure` 声明：

```ruby
configure(
  name: :butian,
  display_name: "补天漏洞响应平台",
  kind: :marketplace,
  homepage: "https://www.butian.net/",
  submit_url: "https://www.butian.net/",
  login_mode: :manual,
  submit_mode: :bridge,
  cookie_domains: [".butian.net", "www.butian.net"],
  login_note: "...",
  submit_hint: "...",
  form_fields: { ... },
  notes: [...]
)
```

`platform_info` 返回完整元数据；`Platforms::Base#to_h` 会补齐默认表单字段。

## 新增平台

在 `lib/nezha_cyber_bounty_mcp/platforms/src/` 新建一个文件：

```ruby
# frozen_string_literal: true

module NezhaCyberBountyMcp
  module Platforms
    module Src
      class Example < Base
        configure(
          name: :example,
          display_name: "示例 SRC",
          kind: :src,
          homepage: "https://security.example.com/",
          submit_url: "https://security.example.com/",
          login_mode: :manual,
          submit_mode: :bridge,
          cookie_domains: [".example.com"],
          login_note: "请在浏览器手动登录。",
          submit_hint: "登录后进入「提交漏洞」。",
          notes: ["禁止 DDoS/压力测试。"]
        )
      end
    end
  end
end
```

无需修改核心：`lib/nezha_cyber_bounty_mcp.rb` 会 glob `platforms/*.rb` 与
`platforms/src/*.rb` 自动加载。

## 提交模式

| 模式 | 现状 | 说明 |
| --- | --- | --- |
| `bridge` | 内置平台默认 | 扩展在已登录浏览器填表 |
| `direct` | 未启用 | 需要用户自行配置私有端点；默认不伪造 API |
| `email` | CNVD | `report_export(format="email")` 生成 `.eml`，不自动发送 |

## CNVD 邮件

```text
report_export(report_id="RPT-...", format="email")
```

生成文件：`~/.nezha-cyber-bounty-mcp/exports/RPT-....eml`。

- 收件人默认 `cnvd@cnvd.org.cn`；
- 需要人工核对收件人与内容后发送；
- 不会自动发信；
- 报告应包含受影响产品/版本、网络条件、复现步骤与修复建议。

## 资产归属

企业 SRC 常见拒收原因之一是“资产不属于本项目”。提交前确认：

- 域名/APP/小程序是否在项目 scope；
- 是否属于子公司/合作方；
- 是否已在历史报告中披露；
- 是否测试环境而无生产路径。

`scope_set` 只登记授权域，不判断平台项目归属；平台项目选择仍需人工。
