// Lists open tabs with the bamboo input mode each one gets, resolved the same
// way as IBusBambooEngine.getInputMode: the site's own mode
// ("<browser wm class>@<tag>"), else the browser's, else the default mode.
const HOST = "vn.bamboo.tab_tag";
const MODE_NAMES = {
  1: "1 · Pre-edit",
  2: "2 · Surrounding Text",
  3: "3 · ForwardKeyEvent I",
  4: "4 · ForwardKeyEvent II",
  5: "5 · Forward as commit",
  6: "6 · XTestFakeKeyEvent",
  7: "7 · Loại trừ",
};
const OFFICE_TITLE_RE = /\.(pptx?|docx?|xlsx?)\b/i; // bamboo's fallback without a tag

function browserWmClass() {
  const brands = (navigator.userAgentData && navigator.userAgentData.brands) || [];
  if (brands.some(b => b.brand === "Microsoft Edge")) {
    return "microsoft-edge:Microsoft-edge";
  }
  if (brands.some(b => b.brand === "Google Chrome")) {
    return "google-chrome:Google-chrome";
  }
  return "chromium-browser:Chromium-browser";
}

function validMode(m) {
  return Number.isInteger(m) && MODE_NAMES[m] !== undefined;
}

// tabInfo mirrors bamboo: the tag is read from the title when the content
// script has tagged it, otherwise only an Office file name is recognized.
function tabInfo(tab) {
  const title = tab.title || "";
  const tagged = TAG_PREFIX_RE.test(title);
  let tag = "";
  let url = null;
  try { url = new URL(tab.url || ""); } catch (e) { /* edge:// etc. */ }
  if (tagged && url) {
    tag = siteTag(url);
  } else if (OFFICE_TITLE_RE.test(title)) {
    tag = OFFICE_TAG;
  }
  const expected = url ? siteTag(url) : "";
  return { title: stripTagMarker(title) || tab.url || "", tag, tagged, expected, url };
}

function resolveMode(cfg, base, tag) {
  const own = tag ? cfg.mapping[base + "@" + tag] : undefined;
  if (validMode(own)) return { mode: own, source: "riêng cho trang" };
  if (validMode(cfg.mapping[base])) return { mode: cfg.mapping[base], source: "theo trình duyệt" };
  if (validMode(cfg.defaultMode)) return { mode: cfg.defaultMode, source: "mặc định" };
  return { mode: 1, source: "mặc định" };
}

function siteLine(info) {
  if (info.tag) {
    return (info.tag === OFFICE_TAG ? "Office 365" : info.tag) + (info.tagged ? "" : " (theo tên file)");
  }
  if (info.expected) return info.expected + " · chưa gắn tag, tải lại tab";
  return "trang của trình duyệt, không gắn tag được";
}

function el(tag, cls, text) {
  const e = document.createElement(tag);
  if (cls) e.className = cls;
  if (text !== undefined) e.textContent = text;
  return e;
}

function render(cfg, windows) {
  const list = document.getElementById("list");
  list.replaceChildren();
  const base = browserWmClass();
  windows.forEach((win, i) => {
    if (windows.length > 1) {
      list.append(el("div", "window", `Cửa sổ ${i + 1}${win.type === "app" ? " (ứng dụng)" : ""}`));
    }
    for (const tab of win.tabs) {
      const info = tabInfo(tab);
      const row = el("div", "tab" + (tab.active && win.focused ? " active" : ""));
      const icon = el("img");
      icon.src = tab.favIconUrl || "";
      icon.alt = "";
      icon.onerror = () => { icon.style.visibility = "hidden"; };
      const mode = el("div", "mode");
      if (win.type === "app") {
        mode.append("theo ứng dụng", el("small", "", "cửa sổ PWA"));
      } else {
        const r = resolveMode(cfg, base, info.tag);
        mode.classList.add("m" + r.mode);
        mode.append(MODE_NAMES[r.mode], el("small", "", r.source));
      }
      row.append(icon, el("div", "title", info.title), mode, el("div", "site", siteLine(info)));
      row.title = info.title;
      row.onclick = () => {
        chrome.tabs.update(tab.id, { active: true });
        chrome.windows.update(win.id, { focused: true });
      };
      list.append(row);
    }
  });
}

function showError(msg) {
  const box = document.getElementById("error");
  box.hidden = false;
  box.textContent = msg;
}

async function load() {
  document.getElementById("error").hidden = true;
  let cfg;
  try {
    cfg = await chrome.runtime.sendNativeMessage(HOST, { cmd: "get" });
  } catch (e) {
    showError("Không đọc được cấu hình bamboo (" + e.message + ").\n" +
      "Chạy extension/bamboo-tab-tag/native-host/install.sh rồi mở lại popup.");
    return;
  }
  if (!cfg || !cfg.ok) {
    showError("Lỗi đọc cấu hình: " + (cfg && cfg.error));
    return;
  }
  const windows = await chrome.windows.getAll({ populate: true, windowTypes: ["normal", "app"] });
  render(cfg, windows);
}

document.getElementById("refresh").onclick = load;
load();
