package supervisor

import (
	"sort"
	"strings"
	"testing"
)

func TestChildEnvWithLoggingRule(t *testing.T) {
	const rule = "qt.qpa.wayland.textinput.warning=false"

	tests := []struct {
		name string
		env  []string
		want string
	}{
		{
			name: "no existing rules appends entry",
			env:  []string{"PATH=/usr/bin", "HOME=/home/marv"},
			want: "QT_LOGGING_RULES=" + rule,
		},
		{
			name: "existing rules are merged not clobbered",
			env:  []string{"PATH=/usr/bin", "QT_LOGGING_RULES=qt.foo.warning=false"},
			want: "QT_LOGGING_RULES=qt.foo.warning=false;" + rule,
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			env := childEnvWithLoggingRule(append([]string(nil), tt.env...), rule)

			var got string
			for _, entry := range env {
				if strings.HasPrefix(entry, "QT_LOGGING_RULES=") {
					if got != "" {
						t.Fatalf("multiple QT_LOGGING_RULES entries in env: %v", env)
					}
					got = entry
				}
			}
			if got != tt.want {
				t.Fatalf("got %q, want %q", got, tt.want)
			}

			// Non-rule entries must survive untouched (the rule entry is
			// intentionally rewritten in place when merging)
			sort.Strings(tt.env)
			for _, base := range tt.env {
				if strings.HasPrefix(base, "QT_LOGGING_RULES=") {
					continue
				}
				found := false
				for _, entry := range env {
					if entry == base {
						found = true
						break
					}
				}
				if !found {
					t.Fatalf("base entry %q lost", base)
				}
			}
		})
	}
}

func TestChildEnvWithPreload(t *testing.T) {
	tests := []struct {
		name string
		env  []string
		lib  string
		want string
	}{
		{
			name: "empty lib does nothing",
			env:  []string{"PATH=/usr/bin"},
			lib:  "",
			want: "",
		},
		{
			name: "appends when LD_PRELOAD absent",
			env:  []string{"PATH=/usr/bin"},
			lib:  "/usr/lib/libmimalloc.so",
			want: "LD_PRELOAD=/usr/lib/libmimalloc.so",
		},
		{
			name: "merges when LD_PRELOAD present",
			env:  []string{"LD_PRELOAD=/other/lib.so"},
			lib:  "/usr/lib/libmimalloc.so",
			want: "LD_PRELOAD=/other/lib.so:/usr/lib/libmimalloc.so",
		},
		{
			name: "idempotent when already present",
			env:  []string{"LD_PRELOAD=/usr/lib/libmimalloc.so"},
			lib:  "/usr/lib/libmimalloc.so",
			want: "LD_PRELOAD=/usr/lib/libmimalloc.so",
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			res := childEnvWithPreload(append([]string(nil), tt.env...), tt.lib)
			if tt.want == "" {
				for _, e := range res {
					if strings.HasPrefix(e, "LD_PRELOAD=") {
						t.Fatalf("unexpected LD_PRELOAD in %v", res)
					}
				}
				return
			}
			found := false
			for _, e := range res {
				if e == tt.want {
					found = true
					break
				}
			}
			if !found {
				t.Fatalf("got %v, wanted entry %q", res, tt.want)
			}
		})
	}
}

func TestChildEnvWithDefault(t *testing.T) {
	tests := []struct {
		name  string
		env   []string
		key   string
		value string
		want  string
	}{
		{
			name:  "appends default when key missing",
			env:   []string{"PATH=/usr/bin"},
			key:   "MALLOC_TRIM_THRESHOLD_",
			value: "131072",
			want:  "MALLOC_TRIM_THRESHOLD_=131072",
		},
		{
			name:  "keeps existing value when key present",
			env:   []string{"MALLOC_TRIM_THRESHOLD_=65536"},
			key:   "MALLOC_TRIM_THRESHOLD_",
			value: "131072",
			want:  "MALLOC_TRIM_THRESHOLD_=65536",
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			res := childEnvWithDefault(append([]string(nil), tt.env...), tt.key, tt.value)
			found := false
			for _, e := range res {
				if e == tt.want {
					found = true
					break
				}
			}
			if !found {
				t.Fatalf("got %v, wanted entry %q", res, tt.want)
			}
		})
	}
}
