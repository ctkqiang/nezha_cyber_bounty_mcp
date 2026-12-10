/* 哪吒网络安全渗透MCP 提交助手 —— 与本地 MCP 桥接通信的 MV3 service worker。 */

const DEFAULTS = {
  endpoint: "http://127.0.0.1:8720",
  token: "",
  allowAutoSubmit: false
};

const PLATFORM_DOMAINS = {
  butian: ["butian.net"],
  cnvd: ["cnvd.org.cn"],
  tencent: ["tencent.com", "security.tencent.com"],
  xiaomi: ["xiaomi.com", "sec.xiaomi.com"],
  kuaishou: ["kuaishou.com", "security.kuaishou.com"],
  alibaba: ["alibaba.com", "security.alibaba.com", "alipay.com", "taobao.com"],
  bytedance: ["bytedance.com", "security.bytedance.com", "douyin.com", "feishu.cn"],
  baidu: ["baidu.com", "bsrc.baidu.com"],
  jd: ["jd.com", "jsrc.jd.com"],
  meituan: ["meituan.com", "security.meituan.com", "dianping.com"],
  didi: ["didichuxing.com", "didiglobal.com", "sec.didichuxing.com"],
  huawei: ["huawei.com", "bugbounty.huawei.com"],
  "360": ["360.cn", "src.360.cn"],
  netease: ["163.com", "netease.com", "security.163.com"],
  oppo: ["oppo.com", "security.oppo.com"],
  vivo: ["vivo.com", "vivo.com.cn", "security.vivo.com.cn"]
};

async function getConfig() {
  const stored = await chrome.storage.local.get(DEFAULTS);
  return { ...DEFAULTS, ...stored };
}

function authHeaders(token) {
  return {
    Authorization: `Bearer ${token}`,
    "Content-Type": "application/json"
  };
}

async function api(path, options = {}) {
  const cfg = await getConfig();
  const base = cfg.endpoint.replace(/\/$/, "");
  return fetch(`${base}${path}`, {
    ...options,
    headers: { ...authHeaders(cfg.token), ...(options.headers || {}) }
  });
}

function ensureAlarm() {
  chrome.alarms.create("nezha-poll", { periodInMinutes: 0.5 });
}

chrome.runtime.onInstalled.addListener(() => {
  ensureAlarm();
  pollOnce().catch(() => {});
});

chrome.runtime.onStartup.addListener(() => {
  ensureAlarm();
  pollOnce().catch(() => {});
});

chrome.alarms.onAlarm.addListener((alarm) => {
  if (alarm.name === "nezha-poll") pollOnce().catch(() => {});
});

/* 长轮询：领取一条命令并执行，然后继续领取。 */
async function pollOnce() {
  const cfg = await getConfig();
  if (!cfg.token) return { ok: false, error: "未配置 token" };

  let resp;
  try {
    resp = await api("/command?wait=15");
  } catch (error) {
    return { ok: false, error: `无法连接桥接：${error}` };
  }
  if (resp.status === 204) return { ok: true, command: null };
  if (!resp.ok) return { ok: false, error: `桥接返回 ${resp.status}` };

  const command = await resp.json();
  let detail;
  try {
    detail = await execute(command);
    await api("/command_result", {
      method: "POST",
      body: JSON.stringify({ id: command.id, ok: true, detail: JSON.stringify(detail) })
    });
  } catch (error) {
    try {
      await api("/command_result", {
        method: "POST",
        body: JSON.stringify({ id: command.id, ok: false, detail: String(error) })
      });
    } catch (_ignored) {
      /* 桥接可能已停止 */
    }
  }
  setTimeout(() => pollOnce().catch(() => {}), 800);
  return { ok: true, command, detail };
}

async function execute(command) {
  if (command.type === "fill_form") return handleFill(command.payload);
  if (command.type === "collect_session") return handleCollect(command.payload);
  if (command.type === "open_tab") return handleOpen(command.payload);
  throw new Error(`未知命令类型：${command.type}`);
}

async function handleOpen(payload) {
  const url = payload.submit_url || payload.url;
  const tab = await findOrOpenTab(url);
  return { tab_id: tab.id, url };
}

async function findOrOpenTab(url) {
  const target = new URL(url);
  const tabs = await chrome.tabs.query({});
  const existing = tabs.find((tab) => {
    try {
      return new URL(tab.url).host === target.host;
    } catch (_error) {
      return false;
    }
  });
  if (existing) {
    await chrome.tabs.update(existing.id, { active: true });
    return existing;
  }
  return chrome.tabs.create({ url });
}

function waitForComplete(tabId) {
  return new Promise((resolve) => {
    const listener = (id, info) => {
      if (id === tabId && info.status === "complete") {
        chrome.tabs.onUpdated.removeListener(listener);
        resolve();
      }
    };
    chrome.tabs.onUpdated.addListener(listener);
    setTimeout(() => {
      chrome.tabs.onUpdated.removeListener(listener);
      resolve();
    }, 15000);
  });
}

async function handleFill(payload) {
  const tab = await findOrOpenTab(payload.submit_url || payload.homepage);
  await waitForComplete(tab.id);
  const cfg = await getConfig();
  const results = await chrome.scripting.executeScript({
    target: { tabId: tab.id },
    func: fillForm,
    args: [payload, cfg.allowAutoSubmit === true]
  });
  const detail = results?.[0]?.result || { filled: 0 };

  if (payload.auto_submit && cfg.allowAutoSubmit) {
    setTimeout(async () => {
      try {
        const current = await chrome.tabs.get(tab.id);
        await api("/submission_proof", {
          method: "POST",
          body: JSON.stringify({
            report_id: payload.report_id,
            platform: payload.platform,
            url: current.url,
            receipt: current.title || "已由扩展自动提交"
          })
        });
      } catch (_ignored) {
        /* 回执失败可人工调用 submit_status 确认 */
      }
    }, 5000);
  }
  return detail;
}

async function handleCollect(payload) {
  const [active] = await chrome.tabs.query({ active: true, lastFocusedWindow: true });
  const domains = payload.cookie_domains || PLATFORM_DOMAINS[payload.platform] || [];
  const collected = [];
  for (const domain of domains) {
    const clean = domain.replace(/^\./, "");
    try {
      const cookies = await chrome.cookies.getAll({ domain: clean });
      collected.push(...cookies);
    } catch (_error) {
      /* 忽略单个域失败 */
    }
  }
  const unique = [...new Map(collected.map((c) => [`${c.name}|${c.domain}`, c])).values()];
  const response = await api("/session", {
    method: "POST",
    body: JSON.stringify({
      platform: payload.platform,
      cookies: unique.map((c) => ({
        name: c.name,
        value: c.value,
        domain: c.domain,
        path: c.path,
        secure: c.secure,
        httpOnly: c.httpOnly
      })),
      source_url: active?.url || payload.submit_url || "",
      user_agent: navigator.userAgent
    })
  });
  if (!response.ok) throw new Error(`同步登录态失败：HTTP ${response.status}`);
  return { cookie_count: unique.length };
}

/* 注入到目标页面的填表函数（必须自包含，不能引用外部变量）。 */
function fillForm(payload, allowAutoSubmit) {
  const normalize = (value) =>
    String(value || "")
      .replace(/\s+/g, "")
      .replace(/[：:*（）()【】[\]]/g, "")
      .toLowerCase();

  const hints = {
    title: ["漏洞名称", "漏洞标题", "标题", "名称", "title", "subject"],
    asset: ["资产", "项目", "域名", "业务", "厂商", "系统", "asset", "target"],
    vuln_class: ["漏洞类型", "漏洞分类", "类型", "分类", "category", "type"],
    severity: ["危害", "等级", "严重", "severity", "level"],
    summary: ["简述", "描述", "概述", "详情", "summary", "description", "content"],
    steps: ["复现", "步骤", "过程", "steps", "reproduce"],
    impact: ["影响", "危害", "impact"],
    remediation: ["修复", "建议", "方案", "remediation", "fix"],
    evidence: ["证据", "证明", "截图", "evidence", "proof", "attachment"]
  };

  const fields = [...document.querySelectorAll("input, textarea, select, [contenteditable=true]")];
  const visible = fields.filter((el) => {
    if (el.disabled || el.type === "hidden" || el.type === "password" || el.type === "file") return false;
    const style = window.getComputedStyle(el);
    return style.display !== "none" && style.visibility !== "hidden" && el.offsetParent !== null;
  });

  function labelText(el) {
    if (el.id) {
      const label = document.querySelector(`label[for="${CSS.escape(el.id)}"]`);
      if (label) return label.innerText;
    }
    const closest = el.closest("label");
    if (closest) return closest.innerText;
    return "";
  }

  function setValue(el, value) {
    if (el.tagName === "SELECT") {
      const option = [...el.options].find((opt) => normalize(opt.text).includes(normalize(value)) || normalize(opt.value) === normalize(value));
      if (option) {
        el.value = option.value;
        el.dispatchEvent(new Event("change", { bubbles: true }));
        return true;
      }
      return false;
    }
    if (el.isContentEditable) {
      el.textContent = value;
      el.dispatchEvent(new Event("input", { bubbles: true }));
      return true;
    }
    const proto = el.tagName === "TEXTAREA" ? HTMLTextAreaElement.prototype : HTMLInputElement.prototype;
    const setter = Object.getOwnPropertyDescriptor(proto, "value")?.set;
    if (setter) setter.call(el, value);
    else el.value = value;
    el.dispatchEvent(new Event("input", { bubbles: true }));
    el.dispatchEvent(new Event("change", { bubbles: true }));
    return true;
  }

  const values = payload.values || {};
  let filled = 0;
  let total = 0;

  Object.keys(hints).forEach((key) => {
    const value = values[key];
    if (!value) return;
    total += 1;

    if (key === "severity" || key === "vuln_class") {
      const select = visible.find((el) => el.tagName === "SELECT" && hints[key].some((hint) => normalize(labelText(el) + el.name + el.id).includes(normalize(hint))));
      if (select && setValue(select, value)) {
        filled += 1;
        return;
      }
    }

    const target = visible.find((el) => {
      const blob = normalize([el.name, el.id, el.placeholder, el.getAttribute("aria-label"), el.getAttribute("data-label"), labelText(el)].join(" "));
      return hints[key].some((hint) => blob.includes(normalize(hint)));
    });
    if (target && setValue(target, value)) filled += 1;
  });

  const submitCandidates = [...document.querySelectorAll("button, input[type=submit], input[type=button], a.button, .btn")];
  const submit = submitCandidates.find((el) => /提交|上报|保存|确认|submit/i.test((el.innerText || el.value || "").trim()));

  if (submit) {
    submit.style.outline = "3px solid #e53935";
    submit.style.outlineOffset = "2px";
    if (payload.auto_submit && allowAutoSubmit) {
      setTimeout(() => submit.click(), 600);
    }
  }

  window.scrollTo({ top: 0, behavior: "smooth" });
  return {
    filled,
    total,
    submit_found: Boolean(submit),
    auto_submit_clicked: Boolean(submit && payload.auto_submit && allowAutoSubmit),
    allowAutoSubmit
  };
}

/* 弹窗消息处理。 */
chrome.runtime.onMessage.addListener((message, _sender, sendResponse) => {
  (async () => {
    try {
      if (message.action === "testConnection") {
        const cfg = await getConfig();
        const base = (message.endpoint || cfg.endpoint).replace(/\/$/, "");
        const response = await fetch(`${base}/health`);
        sendResponse({ ok: response.ok, status: response.status });
      } else if (message.action === "pollNow") {
        sendResponse(await pollOnce());
      } else if (message.action === "syncSession") {
        const detail = await handleCollect({
          platform: message.platform,
          cookie_domains: message.cookie_domains,
          submit_url: message.submit_url
        });
        sendResponse({ ok: true, detail });
      } else if (message.action === "submitProof") {
        const [tab] = await chrome.tabs.query({ active: true, lastFocusedWindow: true });
        const response = await api("/submission_proof", {
          method: "POST",
          body: JSON.stringify({
            report_id: message.report_id,
            platform: message.platform,
            url: tab?.url || "",
            receipt: message.receipt || tab?.title || "人工回传"
          })
        });
        sendResponse({ ok: response.ok, status: response.status });
      } else {
        sendResponse({ ok: false, error: `未知操作：${message.action}` });
      }
    } catch (error) {
      sendResponse({ ok: false, error: String(error) });
    }
  })();
  return true;
});
