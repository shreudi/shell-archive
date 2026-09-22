package keyboard

import (
	"encoding/json"
	"os"
	"path/filepath"
	"testing"

	"matus/internal/server"
)

func TestKeyboardLocksDataFormat(t *testing.T) {
	data := KeyboardLocksData{
		Available: true,
		CapsLock:  true,
		NumLock:   false,
	}

	raw, err := json.Marshal(data)
	if err != nil {
		t.Fatalf("failed to marshal KeyboardLocksData: %v", err)
	}

	var parsed map[string]any
	if err := json.Unmarshal(raw, &parsed); err != nil {
		t.Fatalf("failed to unmarshal JSON: %v", err)
	}

	if parsed["available"] != true {
		t.Errorf("expected available=true, got %v", parsed["available"])
	}
	if parsed["capsLock"] != true {
		t.Errorf("expected capsLock=true, got %v", parsed["capsLock"])
	}
	if parsed["numLock"] != false {
		t.Errorf("expected numLock=false, got %v", parsed["numLock"])
	}
}

func TestKeyboardServiceLifecycle(t *testing.T) {
	tmpDir := t.TempDir()
	sockPath := filepath.Join(tmpDir, "matus_kb_test.sock")

	srv := server.New(sockPath)
	if err := srv.Start(); err != nil {
		t.Fatalf("failed to start server: %v", err)
	}
	defer srv.Close()

	svc := New(srv)
	defer svc.Close()

	data := svc.Data()
	_ = data // verify no panic on reading data
}

func TestReadSysfsStateMock(t *testing.T) {
	// Create mock sysfs directories
	tmpDir := t.TempDir()
	capsDir := filepath.Join(tmpDir, "input0::capslock")
	numDir := filepath.Join(tmpDir, "input0::numlock")

	_ = os.MkdirAll(capsDir, 0755)
	_ = os.MkdirAll(numDir, 0755)

	_ = os.WriteFile(filepath.Join(capsDir, "brightness"), []byte("1\n"), 0644)
	_ = os.WriteFile(filepath.Join(numDir, "brightness"), []byte("0\n"), 0644)

	svc := &Service{
		sysfsPath: tmpDir,
	}

	capsOn, numOn, ok := svc.readSysfsState()
	if !ok {
		t.Fatalf("expected readSysfsState to return ok=true")
	}

	if !capsOn {
		t.Errorf("expected capsOn=true, got %v", capsOn)
	}
	if numOn {
		t.Errorf("expected numOn=false, got %v", numOn)
	}
}

func TestProbeCurrentStateAndRefresh(t *testing.T) {
	tmpDir := t.TempDir()
	capsDir := filepath.Join(tmpDir, "input0::capslock")
	numDir := filepath.Join(tmpDir, "input0::numlock")

	_ = os.MkdirAll(capsDir, 0755)
	_ = os.MkdirAll(numDir, 0755)

	_ = os.WriteFile(filepath.Join(capsDir, "brightness"), []byte("1\n"), 0644)
	_ = os.WriteFile(filepath.Join(numDir, "brightness"), []byte("1\n"), 0644)

	svc := &Service{
		sysfsPath: tmpDir,
		devices:   make(map[string]*os.File),
	}

	svc.refreshLockStates()
	data := svc.Data()

	if !data.CapsLock {
		t.Errorf("expected CapsLock=true, got %v", data.CapsLock)
	}
	if !data.NumLock {
		t.Errorf("expected NumLock=true, got %v", data.NumLock)
	}
}
