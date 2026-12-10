// Site tags shared by the content script (marker.js) and the popup.
//
// Tag: the host name without "www.", or "office365" for Office web documents
// (they live on many hosts, and on sharepoint.com only the editors need it).
// Encoding in the title: START, 4 base-4 digits per ASCII byte (high digit
// first) using DIGITS, END. Keep in sync with browser_tab.go.
const TAG_START = "\u2063\u2062";
const TAG_END = "\u2064";
const TAG_DIGITS = ["\u200c", "\u200d", "\u2060", "\u2061"];
const TAG_PREFIX_RE = /^\u2063\u2062[\u200c\u200d\u2060\u2061]*\u2064/;
const TAG_VALID_RE = /^[a-z0-9.-]{1,253}$/;
const OFFICE_TAG = "office365";

function isOfficeDocument(loc) {
  const host = loc.hostname.toLowerCase();
  const path = loc.pathname;
  if (host.endsWith(".officeapps.live.com")) {
    return true;
  }
  if (host.endsWith(".sharepoint.com")) {
    // Doc.aspx / WopiFrame.aspx host the editors; /:p:/ /:w:/ /:x:/ are
    // sharing links that redirect there
    return /\/_layouts\/15\/(Doc|WopiFrame|WopiFrame2|xlviewer)\.aspx/i.test(path) ||
      /^\/:[pwx]:\//i.test(path);
  }
  if (host === "onedrive.live.com") {
    return /^\/(edit|view)(\.aspx)?/i.test(path);
  }
  return /^(word|excel|powerpoint)\.cloud\.microsoft$/.test(host);
}

// siteTag returns the tag for a page URL, or "" when it has none.
function siteTag(loc) {
  if (loc.protocol !== "http:" && loc.protocol !== "https:") {
    return "";
  }
  const tag = isOfficeDocument(loc) ? OFFICE_TAG : loc.hostname.toLowerCase().replace(/^www\./, "");
  return TAG_VALID_RE.test(tag) ? tag : "";
}

function tagMarker(tag) {
  let s = TAG_START;
  for (const ch of tag) {
    const b = ch.charCodeAt(0);
    for (let shift = 6; shift >= 0; shift -= 2) {
      s += TAG_DIGITS[(b >> shift) & 3];
    }
  }
  return s + TAG_END;
}

function stripTagMarker(title) {
  return title.replace(TAG_PREFIX_RE, "");
}
