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
