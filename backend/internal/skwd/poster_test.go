package skwd

import (
	"path/filepath"
	"testing"
)

func TestHashPath(t *testing.T) {
	cases := []struct {
		input string
		want  string
	}{
		{"/home/marv/Pictures/Wallpapers/blue-animesitgirl.png", "10caeg9"},
		{"file:///home/marv/Pictures/Wallpapers/blue-animesitgirl.png", "1rcqd29"},
		// Non-ASCII: must match JS charCodeAt (UTF-16 code unit) semantics.
		{"café.png", "osc2z"},
		{"🖼 wallpaper.png", "1yjiluh"},
		{"日本語背景.jpg", "tpehmm"},
	}

	for _, tc := range cases {
		if got := HashPath(tc.input); got != tc.want {
			t.Errorf("HashPath(%q) = %q, want %q", tc.input, got, tc.want)
		}
	}
}

func TestPosterPath(t *testing.T) {
	posterDir := "/var/cache/matushell/posters"
	cases := []struct {
		name string
		src  string
		want string
	}{
		{
			name: "plain path",
			src:  "/home/user/Pictures/wallpaper.mp4",
			want: filepath.Join(posterDir, HashPath("/home/user/Pictures/wallpaper.mp4")+"_poster.jpg"),
		},
		{
			name: "file:// prefix normalized",
			src:  "file:///home/user/Pictures/wallpaper.mp4",
			want: filepath.Join(posterDir, HashPath("/home/user/Pictures/wallpaper.mp4")+"_poster.jpg"),
		},
		{
			name: "percent-encoded path normalized",
			src:  "file:///home/user/Pictures/my%20wallpaper.mp4",
			want: filepath.Join(posterDir, HashPath("/home/user/Pictures/my wallpaper.mp4")+"_poster.jpg"),
		},
	}

	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			if got := PosterPath(posterDir, tc.src); got != tc.want {
				t.Errorf("PosterPath(%q, %q) = %q, want %q", posterDir, tc.src, got, tc.want)
			}
		})
	}
}
