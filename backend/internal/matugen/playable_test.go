package matugen

import (
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"testing"
	"time"
)

func TestNeedsProxy(t *testing.T) {
	cases := []struct {
		name  string
		w, h  int
		codec string
		cap   int
		want  bool
	}{
		{"4k h264 over 1080p cap", 3840, 2160, "h264", 1920, true},
		{"4k h264 over 720p cap", 3840, 2160, "h264", 1280, true},
		{"1080p h264 at 1080p cap", 1920, 1080, "h264", 1920, false},
		{"720p h264 under 1080p cap", 1280, 720, "h264", 1920, false},
		{"portrait h264 over cap", 1080, 1920, "h264", 1280, true},
		{"1440p av1 under 1080p cap", 2560, 1440, "av1", 1920, true},
		{"1080p vp9 under 1080p cap", 1920, 1080, "vp9", 1920, true},
		{"1080p hevc under 1080p cap", 1920, 1080, "hevc", 1920, false},
		{"invalid dims", 0, 0, "h264", 1920, false},
		{"invalid dims av1", 0, 0, "av1", 1920, false},
	}
	for _, c := range cases {
		if got := needsProxy(c.w, c.h, c.codec, c.cap); got != c.want {
			t.Errorf("%s: needsProxy(%d,%d,%q,%d) = %v, want %v", c.name, c.w, c.h, c.codec, c.cap, got, c.want)
		}
	}
}

func TestIsProxyableVideo(t *testing.T) {
	cases := []struct {
		path string
		want bool
	}{
		{"/home/user/wall.mp4", true},
		{"/home/user/wall.MKV", true},
		{"/home/user/wall.webm", true},
		{"/home/user/wall.gif", false},
		{"/home/user/wall.jpg", false},
		{"/home/user/wall.png", false},
		{"/home/user/wall", false},
	}
	for _, c := range cases {
		if got := isProxyableVideo(c.path); got != c.want {
			t.Errorf("isProxyableVideo(%q) = %v, want %v", c.path, got, c.want)
		}
	}
}

func TestParseFps(t *testing.T) {
	cases := []struct {
		in   string
		want float64
	}{
		{"60/1", 60},
		{"60000/1001", 59.94},
		{"30", 30},
		{"29.97", 29.97},
		{"", 0},
		{"0/0", 0},
		{"bogus", 0},
	}
	for _, c := range cases {
		if got := parseFps(c.in); got < c.want-0.01 || got > c.want+0.01 {
			t.Errorf("parseFps(%q) = %v, want %v", c.in, got, c.want)
		}
	}
}

func probe4k() mediaProbe {
	probe := mediaProbe{}
	probe.Streams = append(probe.Streams, struct {
		Width        int    `json:"width"`
		Height       int    `json:"height"`
		CodecName    string `json:"codec_name"`
		AvgFrameRate string `json:"avg_frame_rate"`
	}{Width: 3840, Height: 2160, CodecName: "h264", AvgFrameRate: "60/1"})
	return probe
}

func TestPlayableArgs(t *testing.T) {
	probe := probe4k()

	// Same-fps cap: scale only, no fps filter, audio stripped.
	args := playableArgs("/w/clip.mp4", probe, 1920, 60, "/cache/p.mp4")
	joined := strings.Join(args, " ")
	for _, want := range []string{
		"-i /w/clip.mp4",
		"-an",
		"scale=1920:-2",
		"-c:v libx264",
		"-crf 18",
		"-threads 4",
		"+faststart",
		"/cache/p.mp4",
	} {
		if !strings.Contains(joined, want) {
			t.Errorf("args missing %q; got: %s", want, joined)
		}
	}
	if strings.Contains(joined, "fps=") {
		t.Errorf("same-fps proxy must not add an fps filter; got: %s", joined)
	}
	if strings.Contains(joined, "-ss") {
		t.Errorf("proxy transcodes the full stream (no seek); got: %s", joined)
	}

	// Lower fps cap: fps filter leads the chain.
	capped := playableArgs("/w/clip.mp4", probe, 1280, 30, "/cache/p.mp4")
	joinedCapped := strings.Join(capped, " ")
	if !strings.Contains(joinedCapped, "fps=30,scale=1280:-2") {
		t.Errorf("fps filter must lead the scale filter; got: %s", joinedCapped)
	}
}

func TestPlayablePoolPath(t *testing.T) {
	tp := NewPlayablePool(t.TempDir())
	defer tp.Stop()

	src := "/home/user/wall.mp4"
	want := HashPath(CleanPath(src)) + "_play1920p60.mp4"
	if got := filepath.Base(tp.PlayablePath(src, 1920, 60)); got != want {
		t.Errorf("PlayablePath base = %q, want %q", got, want)
	}
	if tp.PlayablePath(src, 1920, 60) == tp.PlayablePath(src, 1280, 30) {
		t.Error("per-mode params must produce distinct proxy paths")
	}
}

// TestGeneratePlayableProxy is an integration test: it renders a tiny test
// video and verifies the pool produces a smaller playable proxy.
func TestGeneratePlayableProxy(t *testing.T) {
	if _, err := exec.LookPath("ffmpeg"); err != nil {
		t.Skip("ffmpeg not installed")
	}
	if _, err := exec.LookPath("ffprobe"); err != nil {
		t.Skip("ffprobe not installed")
	}

	dir := t.TempDir()
	src := filepath.Join(dir, "clip.mp4")
	out, err := exec.Command("ffmpeg", "-nostdin", "-v", "error", "-f", "lavfi",
		"-i", "testsrc=duration=1:size=320x200:rate=10", "-pix_fmt", "yuv420p", src).CombinedOutput()
	if err != nil {
		t.Fatalf("failed to render test clip: %v (%s)", err, string(out))
	}

	tp := NewPlayablePool(filepath.Join(dir, "play"))
	defer tp.Stop()

	ready := make(chan string, 1)
	tp.onReady = func(_src, playable string, _cap, _fps int) { ready <- playable }

	// Cap below the 320px source so a proxy is required.
	tp.Ensure(src, 160, 10)
	select {
	case playable := <-ready:
		info, err := os.Stat(playable)
		if err != nil || info.Size() == 0 {
			t.Fatalf("expected generated proxy %s", playable)
		}
	case <-time.After(60 * time.Second):
		t.Fatal("timed out waiting for proxy transcode")
	}
}

func TestCleanOrphanedTmp(t *testing.T) {
	dir := t.TempDir()
	tmpFile := filepath.Join(dir, "test.tmp.1234.mp4")
	realFile := filepath.Join(dir, "valid_play1080p60.mp4")
	if err := os.WriteFile(tmpFile, []byte("garbage"), 0644); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(realFile, []byte("valid"), 0644); err != nil {
		t.Fatal(err)
	}

	tp := NewPlayablePool(dir)
	defer tp.Stop()

	if _, err := os.Stat(tmpFile); !os.IsNotExist(err) {
		t.Errorf("orphaned tmp file should have been cleaned up")
	}
	if _, err := os.Stat(realFile); err != nil {
		t.Errorf("valid proxy file should remain: %v", err)
	}
}
