package dots

import (
	"os"
	"path/filepath"
	"testing"
)

func TestLoadManifest(t *testing.T) {
	dir := t.TempDir()
	content := `
version = 1
repo = "https://github.com/shreudi/matus-dots.git"

[[components]]
id = "fish"
name = "Fish"
category = "Shell"
mutex_group = "term_shell"
source = "fish"
target = "~/.config/fish"
default = true
preserve_files = ["fish_variables"]
`
	if err := os.WriteFile(filepath.Join(dir, ManifestFileName), []byte(content), 0644); err != nil {
		t.Fatal(err)
	}

	m, err := LoadManifest(dir)
	if err != nil {
		t.Fatalf("LoadManifest failed: %v", err)
	}
	if len(m.Components) != 1 || m.Components[0].ID != "fish" {
		t.Fatalf("unexpected components: %+v", m.Components)
	}
	if m.Components[0].MutexGroup != "term_shell" {
		t.Fatalf("expected mutex_group term_shell, got %q", m.Components[0].MutexGroup)
	}
}

func TestApplyComponentCopyBackupPreserveAndOnlyIfMissing(t *testing.T) {
	dotsDir := t.TempDir()
	homeDir := t.TempDir()
	backupDir := t.TempDir()

	// Create source files
	fishSrc := filepath.Join(dotsDir, "fish")
	if err := os.MkdirAll(fishSrc, 0755); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(filepath.Join(fishSrc, "config.fish"), []byte("new-fish"), 0644); err != nil {
		t.Fatal(err)
	}
	overrideSrc := filepath.Join(dotsDir, "override.conf")
	if err := os.WriteFile(overrideSrc, []byte("default-override"), 0644); err != nil {
		t.Fatal(err)
	}

	// Create existing target with a file to preserve
	fishDst := filepath.Join(homeDir, "fish")
	if err := os.MkdirAll(fishDst, 0755); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(filepath.Join(fishDst, "config.fish"), []byte("old-fish"), 0644); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(filepath.Join(fishDst, "fish_variables"), []byte("user-vars"), 0644); err != nil {
		t.Fatal(err)
	}

	overrideDst := filepath.Join(homeDir, "override.conf")
	if err := os.WriteFile(overrideDst, []byte("user-override"), 0644); err != nil {
		t.Fatal(err)
	}

	comp := Component{
		ID:            "fish",
		Source:        "fish",
		Target:        fishDst,
		PreserveFiles: []string{"fish_variables"},
		ExtraCopies: []ExtraCopy{
			{Source: "override.conf", Target: overrideDst, OnlyIfMissing: true},
		},
	}

	// Dry run should not modify files
	dryRes := ApplyComponent(dotsDir, comp, ApplyOptions{DryRun: true, BackupRoot: backupDir})
	if dryRes.Err != nil {
		t.Fatalf("dry run failed: %v", dryRes.Err)
	}
	gotOld, _ := os.ReadFile(filepath.Join(fishDst, "config.fish"))
	if string(gotOld) != "old-fish" {
		t.Fatalf("dry run modified target file: %q", string(gotOld))
	}

	// Real apply
	res := ApplyComponent(dotsDir, comp, ApplyOptions{DryRun: false, BackupRoot: backupDir})
	if res.Err != nil {
		t.Fatalf("apply failed: %v", res.Err)
	}
	if len(res.BackedUp) != 1 {
		t.Fatalf("expected 1 backup, got %v", res.BackedUp)
	}
	if len(res.Skipped) != 1 {
		t.Fatalf("expected 1 skipped only_if_missing, got %v", res.Skipped)
	}

	gotNew, _ := os.ReadFile(filepath.Join(fishDst, "config.fish"))
	if string(gotNew) != "new-fish" {
		t.Fatalf("expected new-fish, got %q", string(gotNew))
	}
	gotPreserved, _ := os.ReadFile(filepath.Join(fishDst, "fish_variables"))
	if string(gotPreserved) != "user-vars" {
		t.Fatalf("expected preserved fish_variables, got %q", string(gotPreserved))
	}
	gotOverride, _ := os.ReadFile(overrideDst)
	if string(gotOverride) != "user-override" {
		t.Fatalf("only_if_missing file was overwritten: %q", string(gotOverride))
	}
}

func TestMutexGroupToggle(t *testing.T) {
	m := setupModel{
		components: []Component{
			{ID: "fish", MutexGroup: "term_shell"},
			{ID: "zsh", MutexGroup: "term_shell"},
		},
		selected: map[string]bool{"fish": true, "zsh": false},
		cursor:   1,
	}
	m.toggleCurrent()
	if m.selected["fish"] || !m.selected["zsh"] {
		t.Fatalf("mutex group not enforced: %+v", m.selected)
	}
}
