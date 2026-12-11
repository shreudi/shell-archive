package main

import (
	"os"
	"path/filepath"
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
