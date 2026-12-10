package main

import "testing"

func TestOfficeTabWmClass(t *testing.T) {
	var edge = "microsoft-edge:Microsoft-edge"
	var office = "microsoft-edge-office365:Microsoft-edge"
	var cases = []struct{ wm, title, want string }{
		{edge, "Tết 2027.pptx and 5 more pages - Work - Microsoft​ Edge", office},
		{edge, "Báo cáo.docx - Microsoft Edge", office},
		{edge, "Số liệu.XLSX - Microsoft Edge", office},
		{edge, "ZMM Servers - Microsoft Edge", edge},
		{office, "Google - Microsoft Edge", edge},
		{office, "Tết 2027.pptx - Microsoft Edge", office},
		{"google-chrome:Google-chrome", "a.pptx - Google Chrome", "google-chrome-office365:Google-chrome"},
		{"dev.zed.Zed:dev.zed.Zed", "notes.docx", "dev.zed.Zed:dev.zed.Zed"},
		{"crx__abc:Microsoft-edge", "Outlook (PWA)", "crx__abc:Microsoft-edge"},
		{"microsoft-edge:Microsoft-edge", "pptxfoo - Microsoft Edge", edge},
	}
	for _, c := range cases {
		if got := officeTabWmClass(c.wm, c.title); got != c.want {
			t.Errorf("officeTabWmClass(%q, %q) = %q, want %q", c.wm, c.title, got, c.want)
		}
	}
}
