# 被动侦察：FOFA + Censys

FOFA 与 Censys 是互联网资产搜索引擎。本 MCP 把它们做成**只读工具**：

- 只访问服务商 API，不向目标发送扫描/攻击流量；
- 查询前必须已登记书面授权；
- API 凭据加密保存在本地，或从环境变量读取；
- 结果需人工核实资产归属，不能直接当作授权证明。

## 凭据

### 保险库（推荐）

GUI 客户端（Claude Desktop、Cursor、Trae 等）通常不会继承 shell 环境变量，
建议用 `recon_auth_set` 写入本地加密保险库：

```text
recon_auth_set(provider="fofa", email="you@example.com", key="FOFA_KEY")
recon_auth_set(provider="censys", token="PAT", org_id="ORG_ID", mode="platform")
recon_auth_set(provider="censys", id="API_ID", secret="API_SECRET", mode="legacy")
```

- AES-256-GCM，键 `api:fofa` / `api:censys`；
- 工具不返回明文；
- `recon_auth_status` 只显示掩码与来源；
- `recon_auth_clear(provider=...)` 清除。

### 环境变量

| 服务 | 变量 |
| --- | --- |
| FOFA | `FOFA_EMAIL`、`FOFA_KEY` |
| Censys Platform | `CENSYS_API_TOKEN`、`CENSYS_ORG_ID` |
| Censys Legacy | `CENSYS_API_ID`、`CENSYS_API_SECRET` |
| 模式覆盖 | `CENSYS_API_MODE=platform\|legacy` |
| 自定义端点 | `FOFA_BASE_URL`、`CENSYS_API_BASE` |

优先级：保险库 > 环境变量。

## FOFA

### API

```text
GET /api/v1/search/all
  ?email=...&key=...
  &qbase64=<Base64(UTF-8 query)>
  &fields=host,ip,port,title,domain
  &page=1&size=50
```

### 工具

```text
fofa_search(
  query='domain="example.com" && port="443"',
  size=50,
  fields="host,ip,port,title,domain"
)
```

返回：

```json
{
  "ok": true,
  "provider": "fofa",
  "query": "domain=\"example.com\" && port=\"443\"",
  "fields": ["host", "ip", "port", "title", "domain"],
  "size": 50,
  "total": 1234,
  "results": [
    { "host": "https://example.com", "ip": "1.2.3.4", "port": "443", "title": "Example", "domain": "example.com" }
  ]
}
```

约束：

- `size` 1–500，默认 50；
- `fields` 只允许字母、数字、下划线、逗号、点；
- API 返回 `error=true` 时抛中文 `ToolError`；
- 查询需要授权范围已登记。

## Censys

### Platform API（推荐）

```text
POST https://api.platform.censys.io/v3/global/search/query
Authorization: Bearer <PAT>
X-Organization-ID: <ORG_ID>
Content-Type: application/json

{"query": "host.services.port: 443", "page_size": 50}
```

- 需要 Personal Access Token；
- `org_id` 可选但建议提供；
- 响应结构：`result.hits`、`result.total_hits`、`result.next_page_token`。

### Legacy API

```text
GET https://search.censys.io/api/v2/hosts/search?q=...&per_page=50
Authorization: Basic base64(API_ID:API_SECRET)
```

- `kind` 支持 `hosts` 与 `certificates`；
- 兼容旧账号，新账号请用 Platform API。

### 工具

```text
censys_search(
  query="host.services.port: 443 and host.services.tls.certificates.subject_dn: example.com",
  size=50,
  kind="hosts"
)
```

## 安全与合规

- 只读：不提供扫描、爆破、流量攻击；
- 授权：`scope_set` 登记后才能查询；
- 数据：返回的是历史/被动数据，可能过期；
- 归属：搜索结果不等于资产归属，提交前必须确认；
- 凭证：不写入日志、不返回明文；
- 配额：由 FOFA/Censys 账号决定；工具只取一页；
- 禁止把 FOFA/Censys 结果直接当作“已授权”证明。

## 故障排查

| 现象 | 处理 |
| --- | --- |
| 未配置 FOFA API | `recon_auth_set(provider="fofa", ...)` 或设置环境变量 |
| 未配置 Censys API | `recon_auth_set(provider="censys", ...)` |
| 401/403 | 检查 token/key、org_id、mode |
| 查询语法错误 | 先阅读 FOFA/Censys 查询语法，工具会返回 API 错误 |
| 结果为空 | 查询过窄/资产未暴露；不要用主动扫描补充 |
| 授权未登记 | 先 `scope_set` |

## 相关工具

- `fofa_search`
- `censys_search`
- `recon_auth_set`
- `recon_auth_status`
- `recon_auth_clear`
- `guard_check`（确认没有把查询变成攻击动作）
