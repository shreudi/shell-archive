package matugen

import (
	"os"
	"os/exec"
	"path/filepath"
	"strings"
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

func TestFrameExtractArgs(t *testing.T) {
	probe := mediaProbe{}
	probe.Streams = append(probe.Streams, struct {
		Width        int    `json:"width"`
		Height       int    `json:"height"`
		CodecName    string `json:"codec_name"`
		AvgFrameRate string `json:"avg_frame_rate"`
	}{Width: 3840, Height: 2160})
	args := frameExtractArgs("/w/clip.mp4", probe, 1920, 400, "/cache/p.jpg", "/cache/t.jpg")
	joined := strings.Join(args, " ")

	for _, want := range []string{
		"-i /w/clip.mp4",
		"-frames:v 1",   // first frame only
		"split=2",       // single decode, two outputs
		"scale=1920:-2", // preview leg
		"scale=400:-2",  // thumb leg
		"-map [scaledA] -frames:v 1 -q:v 3 /cache/p.jpg",
		"-map [scaledB] -frames:v 1 -q:v 5 /cache/t.jpg",
	} {
		if !strings.Contains(joined, want) {
			t.Errorf("args missing %q; got: %s", want, joined)
		}
	}

	if strings.Contains(joined, "-ss") {
		t.Errorf("frame grab must be frame 0 (no seek) for a seamless handoff; got: %s", joined)
	}

	// Unfiltered probe (no streams): split legs map directly.
	bare := frameExtractArgs("/w/clip.gif", mediaProbe{}, 1920, 400, "/cache/p.jpg", "/cache/t.jpg")
	joinedBare := strings.Join(bare, " ")
	if !strings.Contains(joinedBare, "-map [legA]") || !strings.Contains(joinedBare, "-map [legB]") {
		t.Errorf("streamless probe should map bare legs; got: %s", joinedBare)
	}
}

func TestThumbnailPoolPreviewPath(t *testing.T) {
	tp := NewThumbnailPool(t.TempDir(), 400, 1)
	defer tp.Stop()

	src := "/home/user/wall.mp4"
	if tp.PreviewPath(src) == tp.ThumbPath(src) {
		t.Fatal("preview path must differ from thumb path")
	}
	if want := HashPath(CleanPath(src)) + "_preview.jpg"; !strings.HasSuffix(tp.PreviewPath(src), want) {
		t.Errorf("PreviewPath = %q, want suffix %q", tp.PreviewPath(src), want)
	}
}

// TestGenerateAnimatedFrames is an integration test: it renders a tiny test
// video with ffmpeg and verifies the pool produces both derived images.
func TestGenerateAnimatedFrames(t *testing.T) {
	if _, err := exec.LookPath("ffmpeg"); err != nil {
		t.Skip("ffmpeg not installed")
	}
	if _, err := exec.LookPath("ffprobe"); err != nil {
		t.Skip("ffprobe not installed")
	}

	dir := t.TempDir()
	src := filepath.Join(dir, "clip.mp4")
	// 2s 320x200 test pattern; preview cap 1920/thumb cap 400 both no-op scale.
	out, err := exec.Command("ffmpeg", "-nostdin", "-v", "error", "-f", "lavfi",
		"-i", "testsrc=duration=2:size=320x200:rate=10", "-pix_fmt", "yuv420p", src).CombinedOutput()
	if err != nil {
		t.Fatalf("failed to render test clip: %v (%s)", err, string(out))
	}

	thumbDir := filepath.Join(dir, "thumbs")
	tp := NewThumbnailPool(thumbDir, 400, 1)
	defer tp.Stop()

	tp.generate(src)

	thumb := tp.ThumbPath(src)
	preview := tp.PreviewPath(src)
	for _, p := range []string{thumb, preview} {
		info, err := os.Stat(p)
		if err != nil || info.Size() == 0 {
			t.Fatalf("expected generated artifact %s", p)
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
