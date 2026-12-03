package main

import (
	"reflect"
	"testing"
)

func TestSplitCommitRunes(t *testing.T) {
	cases := map[string][]string{
		"tiếng ": {"t", "i", "ế", "n", "g", " "},
		"aux":    {"a", "u", "x"},
		"ãu":     {"ã", "u"},
		"ế":      {"ế"},
		"":       {},
	}
	for in, want := range cases {
		if got := splitCommitRunes(in); !reflect.DeepEqual(got, want) {
			t.Errorf("%q: got %q want %q", in, got, want)
		}
	}
}
