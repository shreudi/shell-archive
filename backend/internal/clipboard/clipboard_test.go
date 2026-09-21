package clipboard

import (
	"os"
	"path/filepath"
	"testing"
	"time"
)

func TestIsSuppressed(t *testing.T) {
	tmpDir := t.TempDir()
	lockPath := filepath.Join(tmpDir, ".suppress_test")

	// Non-existent lock should not be suppressed
	if IsSuppressed(lockPath, 3*time.Second) {
		t.Errorf("Expected false for non-existent lock file")
	}

	// Recently created lock file should be suppressed
	if err := os.WriteFile(lockPath, []byte(""), 0644); err != nil {
		t.Fatalf("Failed to create test lock file: %v", err)
	}

	if !IsSuppressed(lockPath, 3*time.Second) {
		t.Errorf("Expected true for newly created lock file")
	}
}

func TestPruneOldClips(t *testing.T) {
	tmpDir := t.TempDir()

	// Create 15 fake clip files with distinct modification timestamps
	now := time.Now()
	for i := 0; i < 15; i++ {
		filePath := filepath.Join(tmpDir, filepath.Clean(filepath.Base(string(rune('a'+i)))+".png"))
		filePath = filepath.Join(tmpDir, "clip_"+string(rune('a'+i))+".png")
		if err := os.WriteFile(filePath, []byte("dummy"), 0644); err != nil {
			t.Fatalf("Failed to write test file: %v", err)
		}
		// Stagger mod times
		modTime := now.Add(time.Duration(i) * time.Second)
		_ = os.Chtimes(filePath, modTime, modTime)
	}

	PruneOldClips(tmpDir, 10)

	entries, err := os.ReadDir(tmpDir)
	if err != nil {
		t.Fatalf("Failed to read test dir: %v", err)
	}

	if len(entries) != 10 {
		t.Errorf("Expected 10 files after pruning, got %d", len(entries))
	}
}
