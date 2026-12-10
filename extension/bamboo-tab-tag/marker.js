// Prefix the tab title with an invisible site tag (see tag.js), so ibus-bamboo
// can keep an input mode per site. The window title follows the active tab;
// bamboo decodes the tag from _NET_WM_NAME and uses the wm class
// "<instance>:<Class>@<tag>" (see browser_tab.go).

// a page that keeps resetting its title would fight us forever: give up
// rewriting after too many rewrites in a short window
let rewrites = 0;
setInterval(() => { rewrites = 0; }, 10000);

function apply() {
  const tag = siteTag(location);
  if (tag === "") {
    return;
  }
  const marker = tagMarker(tag);
  const title = document.title;
  if (title.startsWith(marker)) {
    return;
  }
  const plain = stripTagMarker(title);
  if (plain === "" || rewrites >= 30) {
    return;
  }
  rewrites++;
  document.title = marker + plain;
}

apply();
// sites rewrite their title (unread counts, file names), sometimes replacing
// the <title> element, and single-page apps navigate without reloading
new MutationObserver(apply).observe(document.head || document.documentElement, {
  childList: true,
  subtree: true,
  characterData: true,
});
setInterval(apply, 1000);
