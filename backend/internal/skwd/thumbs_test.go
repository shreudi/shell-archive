package skwd

import (
	"encoding/json"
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

func TestParseWallList(t *testing.T) {
	raw := json.RawMessage(`{"count":2,"wallpapers":[
		{"path":"/home/marv/Pictures/Wallpapers/aurorah.jpg","thumb":"/home/marv/.cache/skwd-wall-v2/thumbs/aurorah.webp","thumb_sm":"/home/marv/.cache/skwd-wall-v2/thumbs-sm/aurorah.webp","kind":"static"},
		{"key":"video:blue-live-skyy.mp4","video_file":"/home/marv/Pictures/Wallpapers/blue-live-skyy.mp4","thumb":"/home/marv/.cache/skwd-wall-v2/video-thumbs/blue-live-skyy.webp","thumb_sm":"/home/marv/.cache/skwd-wall-v2/thumbs-sm/vid--blue-live-skyy.webp","kind":"video"}
	]}`)
	parsed := ParseWallList(raw)
	if len(parsed) != 2 {
		t.Fatalf("ParseWallList len = %d, want 2: %v", len(parsed), parsed)
	}
	got := parsed["/home/marv/Pictures/Wallpapers/aurorah.jpg"]
	if got.Thumb == "" || got.ThumbSM == "" || got.Kind != "static" {
		t.Errorf("static entry = %+v", got)
	}
	if !strings.HasSuffix(parsed["/home/marv/Pictures/Wallpapers/blue-live-skyy.mp4"].ThumbSM, "vid--blue-live-skyy.webp") {
		t.Errorf("video entry thumb_sm = %q", parsed["/home/marv/Pictures/Wallpapers/blue-live-skyy.mp4"].ThumbSM)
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
