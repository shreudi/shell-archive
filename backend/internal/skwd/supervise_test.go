package skwd

import (
	"bytes"
	"encoding/json"
	"errors"
	"os"
	"path/filepath"
	"syscall"
	"testing"
	"time"
)

// seedConfig writes a config file into an isolated XDG_CONFIG_HOME and returns
// its path. Must be called after t.Setenv.
func seedConfig(t *testing.T, content string) string {
	t.Helper()
	cfgDir := filepath.Join(os.Getenv("XDG_CONFIG_HOME"), "skwd-wall-v2")
	if err := os.MkdirAll(cfgDir, 0700); err != nil {
		t.Fatalf("failed to create config dir: %v", err)
	}
	cfgPath := filepath.Join(cfgDir, "config.json")
	if err := os.WriteFile(cfgPath, []byte(content), 0600); err != nil {
		t.Fatalf("failed to seed config: %v", err)
	}
	return cfgPath
}

func TestEnsureSkwdConfig(t *testing.T) {
	t.Run("merges integration keys and preserves user keys", func(t *testing.T) {
		t.Setenv("XDG_CONFIG_HOME", t.TempDir())
		cfgPath := seedConfig(t, `{
			"paper": {"wallpaperLayer": "overlay", "customPaper": 1},
			"general": {"notifyOnWallpaperChange": true, "locale": "en"},
			"features": {"matugen": true},
			"restoreOnStartup": true,
			"playback": {"fullscreen": false, "customPlayback": "keep"},
			"userSection": {"keep": "me"}
		}`)

		EnsureSkwdConfig()

		data, err := os.ReadFile(cfgPath)
		if err != nil {
			t.Fatalf("config missing after EnsureSkwdConfig: %v", err)
		}
		var root map[string]any
		if err := json.Unmarshal(data, &root); err != nil {
			t.Fatalf("config is not valid JSON: %v", err)
		}

		paper := root["paper"].(map[string]any)
		if paper["wallpaperLayer"] != "background" {
			t.Errorf("paper.wallpaperLayer = %v; want background", paper["wallpaperLayer"])
		}
		if paper["customPaper"] != float64(1) {
			t.Errorf("user key paper.customPaper lost: %v", paper["customPaper"])
		}
		general := root["general"].(map[string]any)
		if general["notifyOnWallpaperChange"] != false {
			t.Errorf("general.notifyOnWallpaperChange = %v; want false", general["notifyOnWallpaperChange"])
		}
		if general["locale"] != "en" {
			t.Errorf("user key general.locale lost: %v", general["locale"])
		}
		features := root["features"].(map[string]any)
		if features["matugen"] != false {
			t.Errorf("features.matugen = %v; want false", features["matugen"])
		}
		if root["restoreOnStartup"] != false {
			t.Errorf("restoreOnStartup = %v; want false", root["restoreOnStartup"])
		}
		playback := root["playback"].(map[string]any)
		if playback["fullscreen"] != true {
			t.Errorf("playback.fullscreen = %v; want true", playback["fullscreen"])
		}
		if playback["fullscreenScope"] != "display" {
			t.Errorf("playback.fullscreenScope = %v; want display", playback["fullscreenScope"])
		}
		if playback["customPlayback"] != "keep" {
			t.Errorf("user key playback.customPlayback lost: %v", playback["customPlayback"])
		}
		if root["userSection"].(map[string]any)["keep"] != "me" {
			t.Errorf("userSection was wiped: %v", root["userSection"])
		}
	})

	t.Run("malformed config is left untouched", func(t *testing.T) {
		t.Setenv("XDG_CONFIG_HOME", t.TempDir())
		broken := `{"broken`
		cfgPath := seedConfig(t, broken)

		EnsureSkwdConfig()

		data, err := os.ReadFile(cfgPath)
		if err != nil {
			t.Fatalf("config missing after EnsureSkwdConfig: %v", err)
		}
		if string(data) != broken {
			t.Errorf("malformed config was rewritten: %q", string(data))
		}
	})

	t.Run("empty file gets a fresh integration config", func(t *testing.T) {
		t.Setenv("XDG_CONFIG_HOME", t.TempDir())
		cfgPath := seedConfig(t, "")

		EnsureSkwdConfig()

		data, err := os.ReadFile(cfgPath)
		if err != nil {
			t.Fatalf("config missing after EnsureSkwdConfig: %v", err)
		}
		var root map[string]any
		if err := json.Unmarshal(data, &root); err != nil {
			t.Fatalf("config is not valid JSON: %v", err)
		}
		if root["restoreOnStartup"] != false || root["paper"] == nil || root["general"] == nil || root["features"] == nil || root["playback"] == nil {
			t.Errorf("fresh config missing integration keys: %s", string(data))
		}
	})
}

func TestSupervisorUnloadSuppressesSpawn(t *testing.T) {
	binDir := t.TempDir()
	fake := filepath.Join(binDir, "skwd-walld")
	if err := os.WriteFile(fake, []byte("#!/bin/sh\nexec sleep 30\n"), 0755); err != nil {
		t.Fatalf("failed to write fake walld: %v", err)
	}
	t.Setenv("PATH", binDir)
	t.Setenv("XDG_CONFIG_HOME", t.TempDir())

	s := NewSupervisor()
	defer s.Stop()

	s.StopTemporarily()
	if !s.IsAvailable() {
		t.Fatal("binary should stay available after unload")
	}
	if err := s.EnsureRunning(false); err != nil {
		t.Fatalf("EnsureRunning while unloaded: %v", err)
	}
	if s.IsRunning() {
		t.Fatal("spawn not suppressed after StopTemporarily")
	}

	s.Resume()
	if err := s.EnsureRunning(false); err != nil {
		t.Fatalf("EnsureRunning after Resume: %v", err)
	}
	deadline := time.Now().Add(3 * time.Second)
	for !s.IsRunning() && time.Now().Before(deadline) {
		time.Sleep(20 * time.Millisecond)
	}
	if !s.IsRunning() {
		t.Fatal("walld not running after Resume")
	}

	// Unload again and resume within the 30s spawn cooldown: an intentional
	// resume bypasses the crash cooldown and must spawn immediately.
	s.StopTemporarily()
	s.Resume()
	if err := s.EnsureRunning(false); err != nil {
		t.Fatalf("EnsureRunning after in-cooldown Resume: %v", err)
	}
	deadline = time.Now().Add(3 * time.Second)
	for !s.IsRunning() && time.Now().Before(deadline) {
		time.Sleep(20 * time.Millisecond)
	}
	if !s.IsRunning() {
		t.Fatal("walld not respawned after Resume within spawn cooldown")
	}
}

// StopTemporarily on a running child must group-kill it and fully reap it:
// running clears promptly and the pid answers kill(pid,0) with ESRCH (a
// zombie would still answer nil).
func TestSupervisorStopTemporarilyKillsAndReapsChild(t *testing.T) {
	binDir := t.TempDir()
	fake := filepath.Join(binDir, "skwd-walld")
	if err := os.WriteFile(fake, []byte("#!/bin/sh\nexec sleep 30\n"), 0755); err != nil {
		t.Fatalf("failed to write fake walld: %v", err)
	}
	t.Setenv("PATH", binDir)
	t.Setenv("XDG_CONFIG_HOME", t.TempDir())

	s := NewSupervisor()
	defer s.Stop()

	if err := s.EnsureRunning(false); err != nil {
		t.Fatalf("EnsureRunning: %v", err)
	}
	deadline := time.Now().Add(3 * time.Second)
	for !s.IsRunning() && time.Now().Before(deadline) {
		time.Sleep(20 * time.Millisecond)
	}
	if !s.IsRunning() {
		t.Fatal("walld not running after spawn")
	}

	s.mu.Lock()
	pid := s.cmd.Process.Pid
	s.mu.Unlock()

	s.StopTemporarily()

	deadline = time.Now().Add(2 * time.Second)
	for s.IsRunning() && time.Now().Before(deadline) {
		time.Sleep(20 * time.Millisecond)
	}
	if s.IsRunning() {
		t.Fatal("child still marked running after StopTemporarily")
	}
	if err := syscall.Kill(pid, 0); !errors.Is(err, syscall.ESRCH) {
		t.Fatalf("child pid %d not reaped after unload: kill(pid,0) = %v (want ESRCH)", pid, err)
	}
}

// The post-spawn unload re-check is the fixed spawn/kill race: an unload that
// lands between Start() and the check must SIGTERM the raced child (group
// kill), never mark it running, and stay suppressed afterwards. The seam pins
// the window deterministically.
func TestSupervisorUnloadDuringSpawnRacesKill(t *testing.T) {
	binDir := t.TempDir()
	fake := filepath.Join(binDir, "skwd-walld")
	if err := os.WriteFile(fake, []byte("#!/bin/sh\nexec sleep 30\n"), 0755); err != nil {
		t.Fatalf("failed to write fake walld: %v", err)
	}
	t.Setenv("PATH", binDir)
	t.Setenv("XDG_CONFIG_HOME", t.TempDir())

	s := NewSupervisor()
	defer s.Stop()

	var racedPid int
	s.postSpawnHook = func(pid int) {
		racedPid = pid
		s.userStopped.Store(true)
	}

	if err := s.EnsureRunning(false); err != nil {
		t.Fatalf("EnsureRunning: %v", err)
	}
	if s.IsRunning() {
		t.Fatal("raced unload must not mark the supervisor running")
	}

	deadline := time.Now().Add(3 * time.Second)
	for time.Now().Before(deadline) {
		if err := syscall.Kill(racedPid, 0); errors.Is(err, syscall.ESRCH) {
			break
		}
		time.Sleep(20 * time.Millisecond)
	}
	if err := syscall.Kill(racedPid, 0); !errors.Is(err, syscall.ESRCH) {
		t.Fatalf("raced child pid %d still alive or unreaped: kill(pid,0) = %v", racedPid, err)
	}

	// The suppression stays armed: no respawn on the next EnsureRunning.
	if err := s.EnsureRunning(false); err != nil {
		t.Fatalf("EnsureRunning after raced unload: %v", err)
	}
	if s.IsRunning() {
		t.Fatal("spawn not suppressed after raced unload")
	}
}

func TestEnsureSkwdConfigIdempotent(t *testing.T) {
	t.Setenv("XDG_CONFIG_HOME", t.TempDir())

	EnsureSkwdConfig()
	cfgPath := filepath.Join(os.Getenv("XDG_CONFIG_HOME"), "skwd-wall-v2", "config.json")
	first, err := os.ReadFile(cfgPath)
	if err != nil {
		t.Fatalf("config missing after first run: %v", err)
	}

	EnsureSkwdConfig()
	second, err := os.ReadFile(cfgPath)
	if err != nil {
		t.Fatalf("config missing after second run: %v", err)
	}

	if !bytes.Equal(first, second) {
		t.Errorf("EnsureSkwdConfig is not idempotent:\nfirst:  %s\nsecond: %s", first, second)
	}
}
