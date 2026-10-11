package matugen

import (
	"os"
	"path/filepath"
	"testing"
)

func TestHashPath(t *testing.T) {
	testCases := []struct {
		input    string
		expected string
	}{
		{"/home/marv/Pictures/Wallpapers/blue-animesitgirl.png", "10caeg9"},
		{"file:///home/marv/Pictures/Wallpapers/blue-animesitgirl.png", "1rcqd29"},
		// Non-ASCII: must match JS charCodeAt (UTF-16 code unit) semantics.
		{"café.png", "osc2z"},
		{"🖼 wallpaper.png", "1yjiluh"},
		{"日本語背景.jpg", "tpehmm"},
	}

	for _, tc := range testCases {
		res := HashPath(tc.input)
		if res != tc.expected {
			t.Errorf("HashPath(%q) = %q; want %q", tc.input, res, tc.expected)
		}
	}
}

func TestCleanPath(t *testing.T) {
	testCases := []struct {
		input    string
		expected string
	}{
		{"file:///home/user/wall.png", "/home/user/wall.png"},
		{"/home/user/wall.png/", "/home/user/wall.png"},
		{"file:///home/user/wall.png/", "/home/user/wall.png"},
		{"file:///home/user/my%20wall.png", "/home/user/my wall.png"},
		{"/home/user/my%20wall.png/", "/home/user/my wall.png"},
	}

	for _, tc := range testCases {
		res := CleanPath(tc.input)
		if res != tc.expected {
			t.Errorf("CleanPath(%q) = %q; want %q", tc.input, res, tc.expected)
		}
	}
}

func TestParseMatugenRaw(t *testing.T) {
	rawJSON := []byte(`{
  "base16": {
    "base00": { "dark": "#150b09", "default": "#150b09", "light": "#bc918d" }
  },
  "colors": {
    "background": { "dark": "#1a1110", "default": "#1a1110", "light": "#fff8f7" },
    "primary": { "dark": "#ffb3ad", "default": "#ffb3ad", "light": "#904a45" },
    "primary_container": { "dark": "#73332f", "default": "#73332f", "light": "#ffdad6" }
  }
}`)

	s := &Service{}
	palette, err := s.parseMatugenRaw(rawJSON)
	if err != nil {
		t.Fatalf("parseMatugenRaw failed: %v", err)
	}

	if palette.Current != "#1a1110" {
		t.Errorf("Current = %q; want #1a1110", palette.Current)
	}
	if palette.Colors["dark"]["primary"] != "#ffb3ad" {
		t.Errorf("dark primary = %q; want #ffb3ad", palette.Colors["dark"]["primary"])
	}
	if palette.Colors["light"]["primary"] != "#904a45" {
		t.Errorf("light primary = %q; want #904a45", palette.Colors["light"]["primary"])
	}
	if palette.Base16["base00"] != "#150b09" {
		t.Errorf("base00 = %q; want #150b09", palette.Base16["base00"])
	}
}

func TestUpdateCurrentLink(t *testing.T) {
	tmpDir := t.TempDir()
	linkPath := filepath.Join(tmpDir, "matushell", "current")
	targetPath := filepath.Join(tmpDir, "wall.png")

	_ = os.WriteFile(targetPath, []byte("dummy image"), 0644)

	s := &Service{
		currentLink: linkPath,
	}

	s.updateCurrentLink(targetPath)

	resolved, err := os.Readlink(linkPath)
	if err != nil {
		t.Fatalf("Failed to read symlink %s: %v", linkPath, err)
	}

	if resolved != targetPath {
		t.Errorf("Symlink target = %q; want %q", resolved, targetPath)
	}

	// Update to a new target
	targetPath2 := filepath.Join(tmpDir, "wall2.png")
	_ = os.WriteFile(targetPath2, []byte("dummy image 2"), 0644)

	s.updateCurrentLink(targetPath2)

	resolved2, err := os.Readlink(linkPath)
	if err != nil {
		t.Fatalf("Failed to read updated symlink %s: %v", linkPath, err)
	}

	if resolved2 != targetPath2 {
		t.Errorf("Updated symlink target = %q; want %q", resolved2, targetPath2)
	}
}

func TestRecolorCustomCommandEnv(t *testing.T) {
	tmpDir := t.TempDir()
	colorsPath := filepath.Join(tmpDir, "colors.json")

	s := &Service{
		colorsPath: colorsPath,
	}

	req := RecolorRequest{
		Path:          "/tmp/test wall; injected.png",
		Mode:          "dark",
		UseCustom:     true,
		CustomCommand: `printf "%s|%s|%s" "$wallpaper" "$mode" "$output" > "$output"`,
	}

	if err := s.Recolor(req); err != nil {
		t.Fatalf("Recolor failed: %v", err)
	}

	content, err := os.ReadFile(colorsPath)
	if err != nil {
		t.Fatalf("Failed to read output: %v", err)
	}

	expected := "/tmp/test wall; injected.png|dark|" + colorsPath
	if string(content) != expected {
		t.Errorf("Output = %q; want %q", string(content), expected)
	}
}
