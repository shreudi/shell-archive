package recorder

import (
	"os"
	"path/filepath"
	"testing"
	"time"
)

func TestFormatElapsed(t *testing.T) {
	if got := FormatElapsed(5); got != "00:05" {
		t.Errorf("FormatElapsed(5) = %q; want 00:05", got)
	}
	if got := FormatElapsed(65); got != "01:05" {
		t.Errorf("FormatElapsed(65) = %q; want 01:05", got)
	}
	if got := FormatElapsed(3665); got != "01:01:05" {
		t.Errorf("FormatElapsed(3665) = %q; want 01:01:05", got)
	}
}

func TestMoveFile(t *testing.T) {
	tmpDir := t.TempDir()
	src := filepath.Join(tmpDir, "src", "recording.mp4")
	dst := filepath.Join(tmpDir, "dst", "Videos", "Recordings", "saved.mp4")

	if err := os.MkdirAll(filepath.Dir(src), 0755); err != nil {
		t.Fatalf("Failed to create src dir: %v", err)
	}

	content := []byte("test recording content")
	if err := os.WriteFile(src, content, 0644); err != nil {
		t.Fatalf("Failed to write src file: %v", err)
	}

	if err := moveFile(src, dst); err != nil {
		t.Fatalf("moveFile failed: %v", err)
	}

	// Verify src is gone
	if _, err := os.Stat(src); !os.IsNotExist(err) {
		t.Errorf("Source file still exists after move: %v", err)
	}

	// Verify dst exists and content matches
	got, err := os.ReadFile(dst)
	if err != nil {
		t.Fatalf("Failed to read dst file: %v", err)
	}
	if string(got) != string(content) {
		t.Errorf("Content mismatch: got %q, want %q", got, content)
	}
}

// TestStartStopLifecycle drives a full record cycle against a fake
// gpu-screen-recorder
func TestStartStopLifecycle(t *testing.T) {
	binDir := t.TempDir()
	script := "#!/bin/sh\n" +
		"while [ $# -gt 0 ]; do\n" +
		"  if [ \"$1\" = \"-o\" ]; then out=\"$2\"; fi\n" +
		"  shift\n" +
		"done\n" +
		"echo staged > \"$out\"\n" +
		"trap 'kill $! 2>/dev/null; echo done > \"$out\"; exit 0' INT\n" +
		"sleep 60 & wait $!\n"
	if err := os.WriteFile(filepath.Join(binDir, "gpu-screen-recorder"), []byte(script), 0755); err != nil {
		t.Fatalf("Failed to write fake gpu-screen-recorder: %v", err)
	}
	t.Setenv("PATH", binDir+string(os.PathListSeparator)+os.Getenv("PATH"))

	tmp := t.TempDir()
	s := New(nil)
	s.stageFile = filepath.Join(tmp, "recording.mp4")
	s.saveDir = filepath.Join(tmp, "saves")

	s.Start(StartRequest{})
	if !s.Data().Recording {
		t.Fatal("Recording flag not set after Start")
	}

	// Wait for the fake recorder to stage its file — signaling SIGINT before
	// the shell installed its trap would kill it with the default disposition.
	deadline := time.Now().Add(5 * time.Second)
	for {
		if _, err := os.Stat(s.stageFile); err == nil {
			break
		}
		if time.Now().After(deadline) {
			t.Fatal("Fake recorder never staged a recording")
		}
		time.Sleep(10 * time.Millisecond)
	}

	s.Stop()
	if d := s.Data(); d.Recording || s.stopping {
		t.Errorf("Recording/stopping flags not reset after Stop (recording=%v stopping=%v)", d.Recording, s.stopping)
	}

	entries, err := os.ReadDir(s.saveDir)
	if err != nil || len(entries) != 1 {
		t.Fatalf("Expected exactly 1 saved recording, got %d (err: %v)", len(entries), err)
	}
	if _, err := os.Stat(s.stageFile); !os.IsNotExist(err) {
		t.Errorf("Stage file not moved into save dir: %v", err)
	}
}
