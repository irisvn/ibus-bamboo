/*
 * Bamboo - A Vietnamese Input method editor
 * Copyright (C) 2018 Luong Thanh Lam <ltlam93@gmail.com>
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <http://www.gnu.org/licenses/>.
 *
 */

package main

/*
#cgo LDFLAGS: -lX11
#include <stdlib.h>
extern char *x11GetActiveWindowTitle(void);
*/
import "C"

import (
	"regexp"
	"strings"
	"unsafe"
)

// Per-site input modes for browsers.
//
// Some web apps need a different input mode than the rest of the browser:
// PowerPoint Online processes the forwarded BackSpace of backspace forwarding
// mode asynchronously and drops the text committed right after it. A browser
// window gets the wm class "<instance>:<Class>@<tag>" for its active tab, so
// InputModeMapping (and the Shift+~ menu) can hold a mode per site; sites
// without one use the browser's mode.
//
// The tag comes from the tab title, which the window title follows:
//   - the extension in extension/bamboo-tab-tag prefixes every tab title with
//     an invisible tag: tabTagStart, the tag (ASCII, 4 base-4 digits per byte
//     written with tabTagDigits, high digit first), tabTagEnd. The tag is the
//     host name, or "office365" for Office web documents.
//   - without the extension, a title naming an Office document file is
//     tagged "office365".
// The title changes with the active tab, so it is re-checked on focus changes
// and on every key press.

const (
	officeTabTag = "office365"
	tabTagSep    = "@"
	// keep in sync with marker.js
	tabTagStart = "\u2063\u2062"
	tabTagEnd   = "\u2064"
)

var (
	tabTagDigits         = []rune{'\u200c', '\u200d', '\u2060', '\u2061'}
	tabTagBrowserClasses = []string{"Microsoft-edge", "Google-chrome", "Chromium", "Chromium-browser"}
	officeTitleRe        = regexp.MustCompile(`(?i)\.(pptx?|docx?|xlsx?)\b`)
	tabTagRe             = regexp.MustCompile(`^[a-z0-9.-]{1,253}$`)
)

func x11GetActiveWindowTitle() string {
	var cs = C.x11GetActiveWindowTitle()
	if cs == nil {
		return ""
	}
	defer C.free(unsafe.Pointer(cs))
	return C.GoString(cs)
}

// baseWmClass strips the tab tag: "a:B@tag" -> "a:B".
func baseWmClass(wmClass string) string {
	if i := strings.LastIndex(wmClass, tabTagSep); i >= 0 && i > strings.Index(wmClass, ":") {
		return wmClass[:i]
	}
	return wmClass
}

func isTabTagBrowser(wmClass string) bool {
	var parts = strings.SplitN(wmClass, ":", 2)
	return len(parts) == 2 && inStringList(tabTagBrowserClasses, parts[1])
}

// decodeTabTag returns the tag hidden in title by the extension, or "".
func decodeTabTag(title string) string {
	var start = strings.Index(title, tabTagStart)
	if start < 0 {
		return ""
	}
	var rest = title[start+len(tabTagStart):]
	var end = strings.Index(rest, tabTagEnd)
	if end < 0 {
		return ""
	}
	var digits = []rune(rest[:end])
	if len(digits) == 0 || len(digits)%4 != 0 {
		return ""
	}
	var tag = make([]byte, 0, len(digits)/4)
	for i := 0; i < len(digits); i += 4 {
		var b byte
		for _, d := range digits[i : i+4] {
			var v = indexRune(tabTagDigits, d)
			if v < 0 {
				return ""
			}
			b = b<<2 | byte(v)
		}
		tag = append(tag, b)
	}
	if !tabTagRe.Match(tag) {
		return ""
	}
	return string(tag)
}

func indexRune(rs []rune, r rune) int {
	for i, x := range rs {
		if x == r {
			return i
		}
	}
	return -1
}

func tabTag(title string) string {
	if tag := decodeTabTag(title); tag != "" {
		return tag
	}
	if officeTitleRe.MatchString(title) {
		return officeTabTag
	}
	return ""
}

// tabWmClass returns the wm class of a browser window's active tab: the base
// wm class plus the tab's tag, or the base wm class when there is no tag.
func tabWmClass(wmClass, title string) string {
	var base = baseWmClass(wmClass)
	if !isTabTagBrowser(base) {
		return base
	}
	if tag := tabTag(title); tag != "" {
		return base + tabTagSep + tag
	}
	return base
}

// refreshBrowserTab re-reads the active window title and switches the wm
// class when the browser's active tab changed.
func (e *IBusBambooEngine) refreshBrowserTab() {
	var wmClass = e.getWmClass()
	if !isTabTagBrowser(baseWmClass(wmClass)) {
		return
	}
	var newClass = tabWmClass(wmClass, x11GetActiveWindowTitle())
	if newClass != wmClass {
		e.resetBuffer() // flush pending pre-edit while the old mode still applies
		e.checkWmClass(newClass)
	}
}
