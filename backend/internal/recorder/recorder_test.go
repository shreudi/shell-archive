package recorder

import (
	"os"
	"path/filepath"
	"testing"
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
