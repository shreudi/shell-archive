package main

import (
	"os"
	"path/filepath"
	"slices"
	"strings"
	"testing"
)

func TestIsHelpFlag(t *testing.T) {
	tests := []struct {
		arg  string
		want bool
	}{
		{"-h", true},
		{"--help", true},
		{"help", true},
		{"status", false},
		{"-v", false},
		{"", false},
	}
	for _, tc := range tests {
		if got := isHelpFlag(tc.arg); got != tc.want {
			t.Errorf("isHelpFlag(%q) = %v; want %v", tc.arg, got, tc.want)
		}
	}
}

func TestResolveWallpaperPath(t *testing.T) {
	// 1. Wallpaper Engine we: prefix remains untouched
	wePath := "we:12345678"
	if got := resolveWallpaperPath(wePath); got != wePath {
		t.Errorf("resolveWallpaperPath(%q) = %q; want %q", wePath, got, wePath)
	}

	// 2. Home dir expansion
	home, err := os.UserHomeDir()
	if err == nil {
		tildePath := "~/Pictures/wall.png"
		want := filepath.Join(home, "Pictures", "wall.png")
		if got := resolveWallpaperPath(tildePath); got != want {
			t.Errorf("resolveWallpaperPath(%q) = %q; want %q", tildePath, got, want)
		}
	}

	// 3. Absolute path remains clean
	absPath := "/tmp/test/wall.png"
	if got := resolveWallpaperPath(absPath); got != absPath {
		t.Errorf("resolveWallpaperPath(%q) = %q; want %q", absPath, got, absPath)
	}
}

func TestIsMatusProcess(t *testing.T) {
	// Current test process should be "main" or test runner (not matus)
	// Invalid/zero PID should always be false
	if isMatusProcess(0) {
		t.Errorf("isMatusProcess(0) = true; want false")
	}
	if isMatusProcess(-1) {
		t.Errorf("isMatusProcess(-1) = true; want false")
	}
	// Init / systemd process (PID 1) is not matus
	if isMatusProcess(1) {
		t.Errorf("isMatusProcess(1) = true; want false")
	}
}

func TestParseProcStat(t *testing.T) {
	tests := []struct {
		in    string
		state string
		ppid  int
		sid   int
	}{
		{"123 (matus) S 100 123 100 0", "S", 100, 100},
		{"456 (wl-paste) Z 1 456 456 0", "Z", 1, 456},
		{"789 (weird (name)) R 1 789 1 0", "R", 1, 1},
		{"garbage", "", 0, 0},
	}
	for _, tc := range tests {
		state, ppid, sid := parseProcStat(tc.in)
		if state != tc.state || ppid != tc.ppid || sid != tc.sid {
			t.Errorf("parseProcStat(%q) = %q,%d,%d; want %q,%d,%d", tc.in, state, ppid, sid, tc.state, tc.ppid, tc.sid)
		}
	}
}

func TestDescendantsOfSkipsSessionLeaders(t *testing.T) {
	// daemon 100 (session 100) -> qs 110, recorder 120 (own session, immune) -> gsr 121
	table := map[int]*procInfo{
		100: {ppid: 1, sid: 100},
		110: {ppid: 100, sid: 100},
		120: {ppid: 100, sid: 120},
		121: {ppid: 120, sid: 120},
		122: {ppid: 110, sid: 100},
	}
	got := descendantsOf(100, table)
	if len(got) != 2 || !containsInt(got, 110) || !containsInt(got, 122) {
		t.Errorf("descendantsOf = %v; want [110 122] (recorder subtree skipped)", got)
	}
}

func containsInt(list []int, v int) bool {
	for _, x := range list {
		if x == v {
			return true
		}
	}
	return false
}

func TestIsDaemonArgv(t *testing.T) {
	tests := []struct {
		argv []string
		want bool
	}{
		{[]string{"/usr/bin/matus", "run", "-d"}, true},
		{[]string{"matus", "run", "--no-qs"}, true},
		{[]string{"main", "run"}, false},
		{[]string{"/usr/bin/matus-dev", "run"}, false},
		{[]string{"xmatus", "run"}, false},
		{[]string{"matus", "screenshot"}, false},
		{[]string{"matus", "kill"}, false},
		{[]string{"qs", "run"}, false},
		{nil, false},
	}
	for _, tc := range tests {
		if got := isDaemonArgv(tc.argv); got != tc.want {
			t.Errorf("isDaemonArgv(%v) = %v; want %v", tc.argv, got, tc.want)
		}
	}
}

func TestLiveSurvivors(t *testing.T) {
	unit := map[int]*procInfo{
		1: {comm: "matus"},
		2: {comm: "qs"},
		3: {comm: "skwd-walld"},
		4: {comm: "wl-paste"},
	}
	// 1 still alive; 2 recycled (comm changed); 3 exited (absent); 4 zombie.
	table := map[int]*procInfo{
		1: {comm: "matus", state: "S"},
		2: {comm: "other", state: "S"},
		4: {comm: "wl-paste", state: "Z"},
	}
	got := liveSurvivors([]int{1, 2, 3, 4, 99}, unit, table)
	if len(got) != 1 || got[0] != 1 {
		t.Errorf("liveSurvivors = %v; want [1]", got)
	}
}

func TestIsLeftover(t *testing.T) {
	tests := []struct {
		info *procInfo
		want bool
	}{
		{&procInfo{comm: "wl-paste", ppid: 1, argv: []string{"wl-paste", "--watch", "matus", "clipnotify"}}, true},
		{&procInfo{comm: "wl-paste", ppid: 4242, argv: []string{"wl-paste", "--watch", "matus", "clipnotify"}}, false}, // parented to live daemon: enumeration's job
		{&procInfo{comm: "wl-paste", ppid: 1, argv: []string{"wl-paste", "--type", "image"}}, false},
		{&procInfo{comm: "skwd-walld", ppid: 1, argv: []string{"skwd-walld"}}, true},
		{&procInfo{comm: "qs", ppid: 1, argv: []string{"qs", "-p", "/home/u/.config/quickshell/matushell/quickshell/shell.qml"}}, true},
		{&procInfo{comm: "qs", ppid: 1, argv: []string{"qs", "-c", "other"}}, false},
		{&procInfo{comm: "matus", ppid: 1, argv: []string{"matus", "run"}}, false}, // a daemon, not a leftover
	}
	for _, tc := range tests {
		if got := isLeftover(tc.info); got != tc.want {
			t.Errorf("isLeftover(%+v) = %v; want %v", tc.info, got, tc.want)
		}
	}
}

func TestSocketFromArgv(t *testing.T) {
	tests := []struct {
		argv []string
		want string
	}{
		{[]string{"matus", "run", "-s", "/tmp/t.sock"}, "/tmp/t.sock"},
		{[]string{"matus", "run", "--socket=/tmp/t.sock"}, "/tmp/t.sock"},
		{[]string{"matus", "run", "-d"}, ""},
	}
	for _, tc := range tests {
		if got := socketFromArgv(tc.argv); got != tc.want {
			t.Errorf("socketFromArgv(%v) = %q; want %q", tc.argv, got, tc.want)
		}
	}
}

func TestKebabToCamel(t *testing.T) {
	tests := []struct {
		in   string
		want string
	}{
		{"toggle", "toggle"},
		{"setMode", "setMode"},
		{"stop-preview", "stopPreview"},
		{"toggle-pause", "togglePause"},
		{"set-mode", "setMode"},
		{"get-scheme-types", "getSchemeTypes"},
		{"set-scheme-type", "setSchemeType"},
		{"", ""},
	}
	for _, tc := range tests {
		if got := kebabToCamel(tc.in); got != tc.want {
			t.Errorf("kebabToCamel(%q) = %q; want %q", tc.in, got, tc.want)
		}
	}
}

func TestClosestCommand(t *testing.T) {
	tests := []struct {
		in   string
		want string
	}{
		{"logz", "logs"},
		{"scre", "screenshot"},
		{"kil", "kill"},
		{"xyzzy", ""},
	}
	for _, tc := range tests {
		if got := closestCommand(tc.in); got != tc.want {
			t.Errorf("closestCommand(%q) = %q; want %q", tc.in, got, tc.want)
		}
	}
}

func TestCommandsTable(t *testing.T) {
	seen := map[string]bool{}
	for _, cmd := range commandList() {
		if seen[cmd.name] {
			t.Errorf("duplicate command %q", cmd.name)
		}
		seen[cmd.name] = true
		if cmd.help == "" || cmd.run == nil {
			t.Errorf("command %q missing help or handler", cmd.name)
		}
	}
	// Removed wrappers and alias soup must stay gone; debug commands stay hidden.
	for _, gone := range []string{"wallpaper", "wp", "theme", "dnd", "gamemode", "keepawake", "cava", "overview", "ipc", "stop", "log"} {
		if findCommand(gone) != nil {
			t.Errorf("command %q should not be registered", gone)
		}
	}
	for _, hidden := range []string{"skwd", "clipnotify"} {
		cmd := findCommand(hidden)
		if cmd == nil || cmd.short != "" {
			t.Errorf("command %q should be registered but hidden from root help", hidden)
		}
	}
}

func TestQsTargetArgs(t *testing.T) {
	args := qsTargetArgs()
	if len(args) != 2 {
		t.Fatalf("qsTargetArgs() returned %v; expected 2 elements", args)
	}
	if args[0] != "-p" && args[0] != "-c" {
		t.Errorf("unexpected flag %q in qsTargetArgs()", args[0])
	}
	if strings.TrimSpace(args[1]) == "" {
		t.Errorf("empty target path or name in qsTargetArgs()")
	}
}

func TestBuildDetachedRunArgs(t *testing.T) {
	tests := []struct {
		in   []string
		want []string
	}{
		{[]string{"-d"}, []string{"run"}},
		{[]string{"-d", "-v", "--", "-p", "/tmp/shell.qml", "-d"}, []string{"run", "-v", "--", "-p", "/tmp/shell.qml", "-d"}},
		{[]string{"--detach", "-s", "/tmp/a.sock"}, []string{"run", "-s", "/tmp/a.sock"}},
		{nil, []string{"run"}},
	}
	for _, tc := range tests {
		got := buildDetachedRunArgs(tc.in)
		if !slices.Equal(got, tc.want) {
			t.Errorf("buildDetachedRunArgs(%v) = %v; want %v", tc.in, got, tc.want)
		}
	}
}

func TestExtractRunArgs(t *testing.T) {
	tests := []struct {
		argv      []string
		wantFlags []string
		wantQs    []string
	}{
		{
			argv:      []string{"/usr/local/bin/matus", "run", "-d", "-v", "--", "-p", "/path/shell.qml"},
			wantFlags: []string{"-v"},
			wantQs:    []string{"-p", "/path/shell.qml"},
		},
		{
			argv:      []string{"matus", "run", "--detach", "--no-qs", "-s", "/tmp/m.sock"},
			wantFlags: []string{"--no-qs", "-s", "/tmp/m.sock"},
			wantQs:    nil,
		},
		{
			argv:      []string{"matus", "kill"},
			wantFlags: nil,
			wantQs:    nil,
		},
	}
	for _, tc := range tests {
		gotFlags, gotQs := extractRunArgs(tc.argv)
		if !slices.Equal(gotFlags, tc.wantFlags) || !slices.Equal(gotQs, tc.wantQs) {
			t.Errorf("extractRunArgs(%v) = (%v, %v); want (%v, %v)", tc.argv, gotFlags, gotQs, tc.wantFlags, tc.wantQs)
		}
	}
}

func TestBuildRestartRunArgs(t *testing.T) {
	prev := []string{"matus", "run", "-v", "--", "-p", "/worktree/quickshell/shell.qml"}

	tests := []struct {
		name          string
		explicitFlags []string
		explicitQs    []string
		hasExplicitQs bool
		prevArgv      []string
		want          []string
	}{
		{
			name:     "bare restart preserves previous daemon flags and qs target",
			prevArgv: prev,
			want:     []string{"-d", "-v", "--", "-p", "/worktree/quickshell/shell.qml"},
		},
		{
			name:          "explicit run flags override previous flags while keeping qs target",
			explicitFlags: []string{"-q"},
			prevArgv:      prev,
			want:          []string{"-d", "-q", "--", "-p", "/worktree/quickshell/shell.qml"},
		},
		{
			name:          "explicit qs args override previous qs target",
			explicitQs:    []string{"-c", "matushell"},
			hasExplicitQs: true,
			prevArgv:      prev,
			want:          []string{"-d", "-v", "--", "-c", "matushell"},
		},
		{
			name:     "no previous daemon starts detached with defaults",
			prevArgv: nil,
			want:     []string{"-d"},
		},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			got := buildRestartRunArgs(tc.explicitFlags, tc.explicitQs, tc.hasExplicitQs, tc.prevArgv)
			if !slices.Equal(got, tc.want) {
				t.Errorf("buildRestartRunArgs() = %v; want %v", got, tc.want)
			}
		})
	}
}

func TestParseRunFlags(t *testing.T) {
	tests := []struct {
		name              string
		args              []string
		allowForce        bool
		wantErr           bool
		wantVerbose       bool
		wantForce         bool
		wantDetach        bool
		wantSocket        string
		wantExplicitFlags []string
		wantQsArgs        []string
		wantDoubleDash    bool
	}{
		{
			name:              "run flags with pass-through qs args",
			args:              []string{"-v", "-d", "-s", "/tmp/m.sock", "--", "-p", "/tmp/shell.qml"},
			allowForce:        false,
			wantVerbose:       true,
			wantDetach:        true,
			wantSocket:        "/tmp/m.sock",
			wantExplicitFlags: []string{"-v", "-s", "/tmp/m.sock"},
			wantQsArgs:        []string{"-p", "/tmp/shell.qml"},
			wantDoubleDash:    true,
		},
		{
			name:              "restart accepts -f and --socket=",
			args:              []string{"-f", "--socket=/tmp/r.sock", "--no-qs"},
			allowForce:        true,
			wantForce:         true,
			wantSocket:        "/tmp/r.sock",
			wantExplicitFlags: []string{"--socket=/tmp/r.sock", "--no-qs"},
		},
		{
			name:       "run rejects -f",
			args:       []string{"-f"},
			allowForce: false,
			wantErr:    true,
		},
		{
			name:       "missing socket value errors",
			args:       []string{"-s"},
			allowForce: false,
			wantErr:    true,
		},
		{
			name:       "empty --socket= errors",
			args:       []string{"--socket="},
			allowForce: true,
			wantErr:    true,
		},
	}

	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			got, err := parseRunFlags(tc.args, tc.allowForce)
			if tc.wantErr {
				if err == nil {
					t.Fatalf("parseRunFlags(%v, %v) expected error, got nil", tc.args, tc.allowForce)
				}
				return
			}
			if err != nil {
				t.Fatalf("parseRunFlags(%v, %v) unexpected error: %v", tc.args, tc.allowForce, err)
			}
			if got.verbose != tc.wantVerbose || got.force != tc.wantForce || got.detach != tc.wantDetach || got.hasDoubleDash != tc.wantDoubleDash {
				t.Errorf("parseRunFlags flags mismatch: got %+v", got)
			}
			if tc.wantSocket != "" && got.socketPath != tc.wantSocket {
				t.Errorf("socketPath = %q; want %q", got.socketPath, tc.wantSocket)
			}
			if !slices.Equal(got.explicitFlags, tc.wantExplicitFlags) {
				t.Errorf("explicitFlags = %v; want %v", got.explicitFlags, tc.wantExplicitFlags)
			}
			if !slices.Equal(got.qsArgs, tc.wantQsArgs) {
				t.Errorf("qsArgs = %v; want %v", got.qsArgs, tc.wantQsArgs)
			}
		})
	}
}

func TestRestartAndDoctorRegistered(t *testing.T) {
	for _, name := range []string{"restart", "doctor"} {
		cmd := findCommand(name)
		if cmd == nil {
			t.Fatalf("command %q not registered", name)
		}
		if cmd.group != "Daemon" || cmd.short == "" || cmd.help == "" {
			t.Errorf("command %q missing group/short/help: %+v", name, cmd)
		}
	}
}
