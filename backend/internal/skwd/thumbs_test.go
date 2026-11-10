package skwd

import (
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestThumbName(t *testing.T) {
	cases := []struct {
		rel  string
		want string
	}{
		{"aurorah.jpg", "aurorah"},
		{"sub/dir/clip.mp4", "sub--dir--clip"},
		{"wallhaven-1qgk7w_3840x2160.png", "wallhaven-1qgk7w_3840x2160"},
		{"noext", "noext"},
	}
	for _, c := range cases {
		if got := ThumbName(c.rel); got != c.want {
			t.Errorf("ThumbName(%q) = %q, want %q", c.rel, got, c.want)
		}
	}
}

func TestResolveThumbPathsWE(t *testing.T) {
	thumb, thumbSM, kind := ResolveThumbPaths("we:2909676033")
	if kind != wallKindWE || !strings.HasSuffix(thumb, "we-thumbs/2909676033.webp") {
		t.Errorf("WE thumb = %q kind %q", thumb, kind)
	}
	if !strings.HasSuffix(thumbSM, "thumbs-sm/we--2909676033.webp") {
		t.Errorf("WE thumbSM = %q", thumbSM)
	}
}

func TestThumbKindGIFAsStatic(t *testing.T) {
	// GIFs scan as images upstream, never video-thumbs.
	if got := thumbKind("/home/marv/Pictures/Wallpapers/pixel-koi-pond_800.gif"); got != wallKindStatic {
		t.Errorf("thumbKind gif = %q, want static", got)
	}
	if got := thumbKind("/home/marv/Pictures/Wallpapers/clip.mp4"); got != wallKindVideo {
		t.Errorf("thumbKind mp4 = %q, want video", got)
	}
}

func TestResolveThumbPaths(t *testing.T) {
	cacheDir := t.TempDir()
	t.Setenv("SKWD_WALL_V2_CACHE", cacheDir)

	configDir := t.TempDir()
	t.Setenv("XDG_CONFIG_HOME", configDir)

	matusDir := filepath.Join(configDir, "matushell")
	_ = os.MkdirAll(matusDir, 0700)
	cfgJSON := `{"wallpaper": {"directories": ["/home/test/Wallpapers"]}}`
	_ = os.WriteFile(filepath.Join(matusDir, "config.json"), []byte(cfgJSON), 0600)

	tests := []struct {
		name        string
		path        string
		wantThumb   string
		wantThumbSM string
		wantKind    string
	}{
		{
			name:        "standard image",
			path:        "/home/test/Wallpapers/nature.jpg",
			wantThumb:   filepath.Join(cacheDir, "thumbs", "nature.webp"),
			wantThumbSM: filepath.Join(cacheDir, "thumbs-sm", "nature.webp"),
			wantKind:    wallKindStatic,
		},
		{
			name:        "video",
			path:        "/home/test/Wallpapers/clip.mp4",
			wantThumb:   filepath.Join(cacheDir, "video-thumbs", "clip.webp"),
			wantThumbSM: filepath.Join(cacheDir, "thumbs-sm", "vid--clip.webp"),
			wantKind:    wallKindVideo,
		},
		{
			name:        "subdirectories",
			path:        "/home/test/Wallpapers/landscapes/mountains/everest.png",
			wantThumb:   filepath.Join(cacheDir, "thumbs", "landscapes--mountains--everest.webp"),
			wantThumbSM: filepath.Join(cacheDir, "thumbs-sm", "landscapes--mountains--everest.webp"),
			wantKind:    wallKindStatic,
		},
		{
			name:        "out-of-library path",
			path:        "/home/test/OtherDir/outside.png",
			wantThumb:   "",
			wantThumbSM: "",
			wantKind:    wallKindStatic,
		},
	}

	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			gotThumb, gotThumbSM, gotKind := ResolveThumbPaths(tc.path)
			if gotThumb != tc.wantThumb {
				t.Errorf("ResolveThumbPaths(%q) thumb = %q, want %q", tc.path, gotThumb, tc.wantThumb)
			}
			if gotThumbSM != tc.wantThumbSM {
				t.Errorf("ResolveThumbPaths(%q) thumbSM = %q, want %q", tc.path, gotThumbSM, tc.wantThumbSM)
			}
			if gotKind != tc.wantKind {
				t.Errorf("ResolveThumbPaths(%q) kind = %q, want %q", tc.path, gotKind, tc.wantKind)
			}
		})
	}
}

func TestLibraryFolders(t *testing.T) {
	t.Run("default fallback", func(t *testing.T) {
		t.Setenv("XDG_CONFIG_HOME", t.TempDir())
		folders := LibraryFolders()
		home, _ := os.UserHomeDir()
		want := filepath.Join(home, "Pictures", "Wallpapers")
		if len(folders) != 1 || folders[0] != want {
			t.Errorf("LibraryFolders() = %v, want [%s]", folders, want)
		}
	})

	t.Run("matushell config directories", func(t *testing.T) {
		tmp := t.TempDir()
		t.Setenv("XDG_CONFIG_HOME", tmp)
		cfgDir := filepath.Join(tmp, "matushell")
		_ = os.MkdirAll(cfgDir, 0700)
		cfgJSON := `{"wallpaper": {"directories": ["/custom/walls", "/other/walls/", "/custom/walls"]}}`
		_ = os.WriteFile(filepath.Join(cfgDir, "config.json"), []byte(cfgJSON), 0600)

		folders := LibraryFolders()
		want := []string{"/custom/walls", "/other/walls"}
		if len(folders) != len(want) || folders[0] != want[0] || folders[1] != want[1] {
			t.Errorf("LibraryFolders() = %v, want %v", folders, want)
		}
	})
}
