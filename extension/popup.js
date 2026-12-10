/* 哪吒网络安全渗透MCP 提交助手 —— 弹窗逻辑。 */

const DEFAULTS = {
  endpoint: "http://127.0.0.1:8720",
  token: "",
  allowAutoSubmit: false
};

const statusBox = document.getElementById("status");

function log(message) {
  const time = new Date().toLocaleTimeString("zh-CN", { hour12: false });
  statusBox.textContent = `[${time}] ${message}`;
}

async function load() {
  const config = await chrome.storage.local.get({ ...DEFAULTS, platform: "butian" });
  document.getElementById("endpoint").value = config.endpoint;
  document.getElementById("token").value = config.token;
  document.getElementById("platform").value = config.platform || "butian";
  document.getElementById("autoSubmit").checked = config.allowAutoSubmit === true;
}

async function save() {
  const endpoint = document.getElementById("endpoint").value.trim();
  const token = document.getElementById("token").value.trim();
  const platform = document.getElementById("platform").value;
  const allowAutoSubmit = document.getElementById("autoSubmit").checked;
  await chrome.storage.local.set({ endpoint, token, platform, allowAutoSubmit });
  log(`配置已保存。自动提交：${allowAutoSubmit ? "开启" : "关闭"}`);
}

document.getElementById("save").addEventListener("click", save);

document.getElementById("test").addEventListener("click", async () => {
  await save();
  const endpoint = document.getElementById("endpoint").value.trim();
  log("测试连接中…");
  const response = await chrome.runtime.sendMessage({ action: "testConnection", endpoint });
  if (response?.ok) log(`桥接连接成功（HTTP ${response.status}）。`);
  else log(`连接失败：${response?.error || `HTTP ${response?.status}`}`);
});

document.getElementById("sync").addEventListener("click", async () => {
  await save();
  const platform = document.getElementById("platform").value;
  log(`正在读取 ${platform} 的 Cookie（需在浏览器中已手动登录）…`);
  const response = await chrome.runtime.sendMessage({ action: "syncSession", platform });
  if (response?.ok) {
    log(`登录态已同步：${response.detail.cookie_count} 条 Cookie，已加密保存在本地 MCP。`);
  } else {
    log(`同步失败：${response?.error || "未知错误"}`);
  }
});

document.getElementById("poll").addEventListener("click", async () => {
  await save();
  log("领取命令中（最多等待 15 秒）…");
  const response = await chrome.runtime.sendMessage({ action: "pollNow" });
  if (!response?.ok) {
    log(`领取失败：${response?.error || "未知错误"}`);
    return;
  }
  if (!response.command) {
    log("当前没有新命令。MCP 执行 submit_prepare/submit_confirm 后可再试。");
    return;
  }
  log(`已执行命令 ${response.command.type}（${response.command.id}）：${JSON.stringify(response.detail)}`);
});

document.getElementById("proof").addEventListener("click", async () => {
  await save();
  const reportId = document.getElementById("reportId").value.trim();
  if (!reportId) {
    log("请先填写报告编号。");
    return;
  }
  const platform = document.getElementById("platform").value;
  log("回传提交回执中…");
  const response = await chrome.runtime.sendMessage({ action: "submitProof", report_id: reportId, platform });
  if (response?.ok) log(`回执已回传（HTTP ${response.status}）。`);
  else log(`回传失败：${response?.error || `HTTP ${response?.status}`}`);
});

load().then(() => log("就绪。请先启动 MCP 的 bridge_start，再保存配置。"));
