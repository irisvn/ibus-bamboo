# Bamboo Tab Tag

Lets ibus-bamboo use a different input mode per website in Edge/Chrome, for
example pre-edit (1) for PowerPoint Online, which loses text in backspace
forwarding mode (3), while every other site keeps mode 3.

The extension prefixes each tab title with an invisible tag naming the site:
the host name without `www.`, or `office365` for Office web documents (Word,
Excel, PowerPoint on `*.sharepoint.com` editors, `*.officeapps.live.com`,
`onedrive.live.com/edit`, `{word,excel,powerpoint}.cloud.microsoft`). The
window title follows the active tab, so bamboo reads the tag and gives the
window the wm class `<instance>:<Class>@<tag>`, e.g.
`microsoft-edge:Microsoft-edge@docs.google.com`.

Without the extension, bamboo only recognizes Office documents whose title
shows a `.pptx`/`.docx`/`.xlsx` file name.

## Install

1. Open `edge://extensions` (or `chrome://extensions`).
2. Turn on **Developer mode**.
3. **Load unpacked** and pick this folder (`extension/bamboo-tab-tag`).
4. Reload open tabs (or just keep browsing; new pages get tagged).
5. For the popup, register the native host (below).

## Popup: input mode of each open tab

Click the extension's toolbar icon to see every open tab with the input mode
bamboo uses for it, and whether that mode is the site's own, the browser's or
the default. Click a row to switch to the tab.

The popup reads bamboo's config through a native messaging host (browsers
cannot read `~/.config` themselves). Register it once:

```sh
extension/bamboo-tab-tag/native-host/install.sh          # Edge, Chrome, Chromium
extension/bamboo-tab-tag/native-host/install.sh --remove
```

The host (`native-host/bamboo_config_host.py`) only reads
`~/.config/ibus-bamboo/ibus-bamboo.config.json`. It only accepts this
extension, whose ID (`binonjekblcmnahhlafblfnmlnlcakgh`) is fixed by the
`key` in `manifest.json`, so it does not depend on the folder path.

## Choosing a mode per site

Focus a tab of the site, press **Shift+~** and pick a mode. The menu shows
the site (`Microsoft-edge@docs.google.com`). Sites without their own mode use
the browser's mode. The choice is saved in
`~/.config/ibus-bamboo/ibus-bamboo.config.json`:

```json
"InputModeMapping": {
  "microsoft-edge:Microsoft-edge": 3,
  "microsoft-edge:Microsoft-edge@office365": 1
}
```

## Notes

- Browser pages (`edge://`, the PDF viewer, the extension store) cannot run
  extensions, so they use the browser's mode.
- The tag is invisible but part of the window title, so tools that read
  window titles see it.
- Encoding (keep in sync with `browser_tab.go`): `U+2063 U+2062`, then 4
  base-4 digits per tag byte (high digit first) using `U+200C U+200D U+2060
  U+2061`, then `U+2064`.
