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

// Office web apps (PowerPoint Online in particular) lose text in backspace
// forwarding mode: they process the forwarded BackSpace asynchronously and
// drop the text committed right after it. A browser window whose title shows
// an Office document gets its own wm class, "<instance>-office365:<Class>",
// so it can have its own input mode (e.g. pre-edit) in InputModeMapping while
// other tabs of the same browser keep theirs. The title changes with the
// active tab, so it is re-checked on focus changes and on every key press.

const officeTabSuffix = "-office365"

var (
	officeTabBrowserClasses = []string{"Microsoft-edge", "Google-chrome", "Chromium", "Chromium-browser"}
	officeTabTitleRe        = regexp.MustCompile(`(?i)\.(pptx?|docx?|xlsx?)\b`)
)

func x11GetActiveWindowTitle() string {
	var cs = C.x11GetActiveWindowTitle()
	if cs == nil {
		return ""
	}
	defer C.free(unsafe.Pointer(cs))
	return C.GoString(cs)
}

// baseWmClass strips the Office tab marker: "a-office365:B" -> "a:B".
func baseWmClass(wmClass string) string {
	var parts = strings.SplitN(wmClass, ":", 2)
	if len(parts) != 2 {
		return wmClass
	}
	return strings.TrimSuffix(parts[0], officeTabSuffix) + ":" + parts[1]
}

func isOfficeTabBrowser(wmClass string) bool {
	var parts = strings.SplitN(wmClass, ":", 2)
	return len(parts) == 2 && inStringList(officeTabBrowserClasses, parts[1])
}

// officeTabWmClass returns the Office tab wm class for a browser window whose
// title names an Office document, otherwise the base wm class.
func officeTabWmClass(wmClass, title string) string {
	var base = baseWmClass(wmClass)
	if !isOfficeTabBrowser(base) || !officeTabTitleRe.MatchString(title) {
		return base
	}
	var parts = strings.SplitN(base, ":", 2)
	return parts[0] + officeTabSuffix + ":" + parts[1]
}

// refreshOfficeTab re-checks the active browser tab's title and switches
// between the browser's wm class and its Office tab wm class.
func (e *IBusBambooEngine) refreshOfficeTab() {
	var wmClass = e.getWmClass()
	if !isOfficeTabBrowser(baseWmClass(wmClass)) {
		return
	}
	var newClass = officeTabWmClass(wmClass, x11GetActiveWindowTitle())
	if newClass != wmClass {
		e.resetBuffer() // flush pending pre-edit while the old mode still applies
		e.checkWmClass(newClass)
	}
}
