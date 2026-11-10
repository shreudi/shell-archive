package matugen

import (
	"path/filepath"
	"testing"
)

func TestPosterPath(t *testing.T) {
	posterDir := "/var/cache/matushell/posters"
	src := "/home/user/Pictures/wallpaper.mp4"
	got := PosterPath(posterDir, src)
	want := filepath.Join(posterDir, HashPath(src)+"_poster.jpg")
	if got != want {
		t.Errorf("PosterPath(%q, %q) = %q, want %q", posterDir, src, got, want)
	}

	// file:// prefix normalisation
	gotWithFile := PosterPath(posterDir, "file://"+src)
	if gotWithFile != want {
		t.Errorf("PosterPath with file:// prefix = %q, want %q", gotWithFile, want)
	}
}
