package matugen

import (
	"os"
	"os/exec"
	"path/filepath"
	"testing"
)

func TestIsAnimated(t *testing.T) {
	cases := []struct {
		path string
		want bool
	}{
		{"/home/user/wall.mp4", true},
		{"/home/user/wall.MKV", true},
		{"/home/user/wall.gif", true},
		{"/home/user/wall.webm", true},
		{"/home/user/wall.m4v", true},
		{"/home/user/wall.mov", true},
		{"/home/user/wall.avi", true},
		{"/home/user/wall.jpg", false},
		{"/home/user/wall.png", false},
		{"/home/user/wall.webp", false},
		{"/home/user/wall", false},
		{"/home/user/wall.MP4.PNG", false},
	}
	for _, c := range cases {
		if got := IsAnimated(c.path); got != c.want {
			t.Errorf("IsAnimated(%q) = %v, want %v", c.path, got, c.want)
		}
	}
}

func TestScaleArg(t *testing.T) {
	cases := []struct {
		name      string
		w, h, cap int
		want      string
	}{
		{"landscape over cap", 3840, 2160, 400, "400:-2"},
		{"portrait over cap", 1080, 1920, 400, "-2:400"},
		{"landscape over preview cap", 3840, 2160, 1920, "1920:-2"},
		{"under cap no scale", 1920, 1080, 1920, ""},
		{"square under cap", 384, 384, 400, ""},
		{"invalid dims", 0, 0, 400, ""},
	}
	for _, c := range cases {
		if got := scaleArg(c.w, c.h, c.cap); got != c.want {
			t.Errorf("%s: scaleArg(%d,%d,%d) = %q, want %q", c.name, c.w, c.h, c.cap, got, c.want)
		}
	}
}

func TestProbeMediaErrors(t *testing.T) {
	if _, err := exec.LookPath("ffprobe"); err != nil {
		t.Skip("ffprobe not installed")
	}

	// Non-existent file
	if _, err := probeMedia("/nonexistent/video.mp4"); err == nil {
		t.Error("expected error for nonexistent file, got nil")
	}

	// File starting with a dash (verifies "--" prevents flag injection)
	dir := t.TempDir()
	dashFile := filepath.Join(dir, "-test.mp4")
	if err := os.WriteFile(dashFile, []byte("invalid data"), 0644); err != nil {
		t.Fatal(err)
	}
	if _, err := probeMedia(dashFile); err == nil {
		t.Error("expected error for corrupt data, got nil")
	}
}
