package main

import "testing"

// encodeTabTag mirrors tagMarker in extension/bamboo-tab-tag/marker.js.
func encodeTabTag(tag string) string {
	var s = tabTagStart
	for i := 0; i < len(tag); i++ {
		for shift := 6; shift >= 0; shift -= 2 {
			s += string(tabTagDigits[(tag[i]>>uint(shift))&3])
		}
	}
	return s + tabTagEnd
}

func TestDecodeTabTag(t *testing.T) {
	var cases = []struct{ title, want string }{
		{encodeTabTag("docs.google.com") + "Doc - Microsoft\u200b Edge", "docs.google.com"},
		{encodeTabTag("office365") + "Tết 2027.pptx and 5 more pages - Work - Microsoft\u200b Edge", "office365"},
		{"Plain title - Microsoft Edge", ""},
		{tabTagStart + "\u200c\u200d" + tabTagEnd + "x", ""},  // not a whole byte
		{tabTagStart + "\u200c\u200d\u2060x" + tabTagEnd, ""}, // foreign rune
		{encodeTabTag("Bad Host!") + "x", ""},                 // not a host name
		{tabTagStart + "\u200c\u200d\u2060\u2061", ""},        // no end mark
	}
	for _, c := range cases {
		if got := decodeTabTag(c.title); got != c.want {
			t.Errorf("decodeTabTag(%q) = %q, want %q", c.title, got, c.want)
		}
	}
}

func TestTabWmClass(t *testing.T) {
	var edge = "microsoft-edge:Microsoft-edge"
	var office = edge + "@office365"
	var cases = []struct{ wm, title, want string }{
		{edge, "Tết 2027.pptx and 5 more pages - Work - Microsoft\u200b Edge", office},
		{edge, "Báo cáo.docx - Microsoft Edge", office},
		{edge, "Số liệu.XLSX - Microsoft Edge", office},
		{edge, "ZMM Servers - Microsoft Edge", edge},
		{office, "Google - Microsoft Edge", edge},
		{edge + "@docs.google.com", encodeTabTag("mail.google.com") + "Inbox - Microsoft Edge", edge + "@mail.google.com"},
		{edge, encodeTabTag("office365") + "Presentation - Microsoft Edge", office},
		{edge, encodeTabTag("docs.google.com") + "notes.docx - Microsoft Edge", edge + "@docs.google.com"},
		{"google-chrome:Google-chrome", "a.pptx - Google Chrome", "google-chrome:Google-chrome@office365"},
		{"dev.zed.Zed:dev.zed.Zed", "notes.docx", "dev.zed.Zed:dev.zed.Zed"},
		{"crx__abc:Microsoft-edge", "Outlook (PWA)", "crx__abc:Microsoft-edge"},
		{edge, "pptxfoo - Microsoft Edge", edge},
	}
	for _, c := range cases {
		if got := tabWmClass(c.wm, c.title); got != c.want {
			t.Errorf("tabWmClass(%q, %q) = %q, want %q", c.wm, c.title, got, c.want)
		}
	}
}

func TestBaseWmClass(t *testing.T) {
	var cases = map[string]string{
		"microsoft-edge:Microsoft-edge@docs.google.com": "microsoft-edge:Microsoft-edge",
		"microsoft-edge:Microsoft-edge":                 "microsoft-edge:Microsoft-edge",
		"foo@bar:Baz":                                   "foo@bar:Baz",
		"":                                              "",
	}
	for in, want := range cases {
		if got := baseWmClass(in); got != want {
			t.Errorf("baseWmClass(%q) = %q, want %q", in, got, want)
		}
	}
}
