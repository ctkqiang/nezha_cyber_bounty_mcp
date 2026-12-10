# 浏览器桥接与扩展

## 为什么需要桥接

补天/CNVD/SRC 必须人工登录；MCP 不能持有浏览器会话，也不应伪造私有提交
API。桥接服务让“已登录的浏览器”与 MCP 通信：

```mermaid
sequenceDiagram
    participant U as 用户
    participant B as 浏览器（已登录）
    participant E as 扩展
    participant M as MCP
    participant V as 加密保险库

    U->>B: 手动登录补天/CNVD/SRC
    U->>E: 点「同步登录态」
    E->>B: chrome.cookies 读取 Cookie
    E->>M: POST /session
    M->>V: AES-256-GCM 保存 session:<platform>
    M->>E: submit_prepare 推送 fill_form
    E->>B: 打开提交页并填表
    U->>B: 人工复核/点击提交
    E->>M: POST /submission_proof
    M->>M: 报告状态 → submitted
```

## 启动

```text
bridge_start()
```

返回：

```json
{
  "endpoint": "http://127.0.0.1:8720",
  "token": "…",
  "token_file": "~/.nezha-cyber-bounty-mcp/bridge.token",
  "extension_setup": ["..."]
}
```

- 只监听回环地址（`127.0.0.1`/`localhost`/`::1`）；
- 端口默认 8720，`NEZHA_BRIDGE_PORT=0` 为随机端口；
- token 持久化 0600，重启 MCP 不需要重新配对；
- 非回环配置会直接报 `ConfigurationError`。

## HTTP 接口

| 方法 | 路径 | 鉴权 | 说明 |
| --- | --- | --- | --- |
| GET | `/health` | 否 | 健康检查 |
| GET/POST | `/command?wait=20` | 是 | 长轮询领取命令（≤25s） |
| POST | `/command_result` | 是 | 回报执行结果 |
| POST | `/session` | 是 | 同步 Cookie 登录态 |
| POST | `/submission_proof` | 是 | 提交回执，更新报告状态 |

鉴权：`Authorization: Bearer <token>` 或 `X-Nezha-Token`。
token 使用常量时间比较；请求体上限 5MB。

### POST /session

```json
{
  "platform": "butian",
  "cookies": [
    { "name": "PHPSESSID", "value": "…", "domain": ".butian.net", "httpOnly": true }
  ],
  "source_url": "https://www.butian.net/",
  "user_agent": "Mozilla/5.0 ..."
}
```

响应只返回数量与时间，不返回值。

### 命令类型

| 类型 | 作用 |
| --- | --- |
| `fill_form` | 打开提交页并按中文标签填表 |
| `collect_session` | 读取平台 Cookie 并 POST /session |
| `open_tab` | 仅打开 URL |

命令队列：

- `pending → delivered → done/failed`；
- 同一命令只投递一次；
- 支持长轮询与并发线程。

## fill_form 载荷

`submit_prepare` 生成 `browser_payload`：

```json
{
  "kind": "nezha_report_fill",
  "report_id": "RPT-...",
  "platform": "butian",
  "submit_url": "https://www.butian.net/",
  "auto_submit": false,
  "field_labels": {
    "title": "漏洞名称",
    "steps": "复现步骤",
    "impact": "漏洞影响"
  },
  "values": {
    "title": "...",
    "steps": "...",
    "impact": "..."
  },
  "instructions": ["..."]
}
```

扩展的填表策略：

1. 按 `name/id/placeholder/aria-label/className/label` 拼接；
2. 用中文标签做启发式匹配；
3. `select` 按选项文本匹配；
4. React 受控组件通过原生 setter + input/change 事件；
5. `contenteditable` 设置 textContent；
6. 找到提交按钮后高亮（红色 outline）；
7. 仅当 `auto_submit=true` 且扩展 `allowAutoSubmit=true` 时点击。

## 扩展安装

1. `bridge_start` 获取 Endpoint/Token；
2. Chrome/Edge 打开 `chrome://extensions`；
3. 开启「开发者模式」；
4. 「加载已解压的扩展程序」→ 选择 `extension/`；
5. 弹窗填 Endpoint/Token/平台；
6. 手动登录平台 → 点「同步登录态」；
7. 保持扩展轮询（每 30 秒；也可点「立即领取并执行命令」）。

## 自动提交安全门

自动点击需要**同时满足**：

1. MCP 调用 `submit_confirm(confirm="确认提交")`；
2. 报告通过七道门；
3. 目标在授权范围；
4. 桥接运行；
5. 扩展设置 `allowAutoSubmit=true`。

默认关闭。关闭时只填表并高亮按钮，由人复核后点击。

## 与其它浏览器 MCP 集成

不使用内置扩展时，把 `submit_prepare` 的 `browser_payload` 交给
Chrome DevTools MCP 等工具：

```text
1. 打开 submit_url
2. 按 field_labels 定位输入框
3. 写入 values
4. 人工确认提交
```

`submit_confirm` 仍要求桥接运行，因为它通过扩展执行；如果只用外部浏览器
MCP，可以由外部工具直接点击，然后手工更新报告状态/回传回执。

## 故障排查

| 现象 | 处理 |
| --- | --- |
| 连接被拒绝 | `bridge_start` 是否运行？端口是否被占用？ |
| 401 | Endpoint/Token 是否与 `bridge.token` 一致？ |
| 扩展不领取命令 | 点击「立即领取」；检查扩展是否被浏览器休眠 |
| Cookie 为空 | 是否在对应平台域手动登录？扩展是否有 cookies 权限？ |
| 自动提交没点击 | `allowAutoSubmit` 是否开启？报告是否七道门通过？ |
| 回执没更新 | 扩展弹窗手工回传，或调用 `submit_status` 查看命令 |
