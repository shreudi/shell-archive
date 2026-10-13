package skwd

import "testing"

func TestIsVideoPath(t *testing.T) {
	tests := []struct {
		name string
		path string
		want bool
	}{
		{name: "mp4", path: "/home/u/wall.mp4", want: true},
		{name: "uppercase extension", path: "/home/u/WALL.MKV", want: true},
		{name: "webm", path: "/home/u/clip.webm", want: true},
		{name: "gif is not delegated", path: "/home/u/anim.gif", want: false},
		{name: "static image", path: "/home/u/photo.jpg", want: false},
		{name: "no extension", path: "/home/u/wallpaper", want: false},
		{name: "empty path", path: "", want: false},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			if got := isVideoPath(tt.path); got != tt.want {
				t.Errorf("isVideoPath(%q) = %v; want %v", tt.path, got, tt.want)
			}
		})
	}
}

func TestCleanPath(t *testing.T) {
	tests := []struct {
		name string
		in   string
		want string
	}{
		{name: "plain path", in: "/home/u/wall.mp4", want: "/home/u/wall.mp4"},
		{name: "file:// prefix stripped", in: "file:///home/u/wall.mp4", want: "/home/u/wall.mp4"},
		{name: "trailing slashes stripped", in: "/home/u/dir/", want: "/home/u/dir"},
		{name: "percent-encoded space decoded", in: "file:///home/u/my%20wall.mp4", want: "/home/u/my wall.mp4"},
		{name: "invalid escape left as-is", in: "/home/u/100%zz.mp4", want: "/home/u/100%zz.mp4"},
		{name: "empty path", in: "", want: ""},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			if got := cleanPath(tt.in); got != tt.want {
				t.Errorf("cleanPath(%q) = %q; want %q", tt.in, got, tt.want)
			}
		})
	}
}
