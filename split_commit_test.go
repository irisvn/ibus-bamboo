package main

import (
	"reflect"
	"testing"
)

func TestSplitCommitChunks(t *testing.T) {
	cases := map[string][]string{
		"tiếng ":    {"tiế", "ng "},
		"ệt":        {"ệt"[:3], "t"},
		"người":     {"ngườ", "i"},
		"abc":       {"abc"},
		"ế":         {"ế"},
		"việt nam,": {"việ", "t nam,"},
	}
	for in, want := range cases {
		if got := splitCommitChunks(in); !reflect.DeepEqual(got, want) {
			t.Errorf("%q: got %q want %q", in, got, want)
		}
	}
}
