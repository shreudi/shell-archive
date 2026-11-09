package skwd

import (
	"bytes"
	"encoding/json"
	"os"
	"os/exec"
	"path/filepath"
	"sync"
	"sync/atomic"
	"syscall"
	"time"

	"matus/internal/logger"
)

// Supervisor manages the child lifecycle of skwd-walld.
type Supervisor struct {
	walldPath   string
	cmd         *exec.Cmd
	waitDone    chan struct{}
	mu          sync.Mutex
	lastSpawn   time.Time
	running     atomic.Bool
	userStopped atomic.Bool
	connected   func() bool
	quit        chan struct{}
	closeOnce   sync.Once

	// postSpawnHook is a test seam
	postSpawnHook func(pid int)
}

// NewSupervisor checks for the skwd-walld binary and initializes supervision.
func NewSupervisor() *Supervisor {
	EnsureSkwdConfig()

	path, err := exec.LookPath("skwd-walld")
	if err != nil {
		logger.Debugf("SKWD", "skwd-walld binary is not available in PATH")
	} else {
		logger.Debugf("SKWD", "Discovered skwd-walld at %s", path)
	}

	return &Supervisor{
		walldPath: path,
		quit:      make(chan struct{}),
	}
}

// IsAvailable reports whether the skwd-walld binary was discovered.
func (s *Supervisor) IsAvailable() bool {
	s.mu.Lock()
	defer s.mu.Unlock()
	return s.walldPath != ""
}

// IsRunning reports whether our managed child process is currently active.
func (s *Supervisor) IsRunning() bool {
	return s.running.Load()
}

// EnsureSkwdConfig guarantees that ~/.config/skwd-wall-v2/config.json is configured
// for matushell integration: wallpaperLayer=background, notify=false, matugen=false, restoreOnStartup=false.
func EnsureSkwdConfig() {
	configDir := os.Getenv("XDG_CONFIG_HOME")
	if configDir == "" {
		home, err := os.UserHomeDir()
		if err != nil {
			home = os.Getenv("HOME")
		}
		configDir = filepath.Join(home, ".config")
	}
	cfgPath := filepath.Join(configDir, "skwd-wall-v2", "config.json")
	_ = os.MkdirAll(filepath.Dir(cfgPath), 0700)

	var root map[string]any
	data, err := os.ReadFile(cfgPath)
	if err == nil && len(bytes.TrimSpace(data)) > 0 {
		if err := json.Unmarshal(data, &root); err != nil {
			logger.Warnf("SKWD", "skwd-wall-v2 config is not valid JSON; skipping integration setup: %v", err)
			return
		}
	}
	if root == nil {
		root = make(map[string]any)
	}

	modified := false

	// 1. paper.wallpaperLayer = "background"
	paper, ok := root["paper"].(map[string]any)
	if !ok || paper == nil {
		paper = make(map[string]any)
		root["paper"] = paper
	}
	if paper["wallpaperLayer"] != "background" {
		paper["wallpaperLayer"] = "background"
		modified = true
	}

	// 2. general.notifyOnWallpaperChange = false
	general, ok := root["general"].(map[string]any)
	if !ok || general == nil {
		general = make(map[string]any)
		root["general"] = general
	}
	if notify, ok := general["notifyOnWallpaperChange"].(bool); !ok || notify {
		general["notifyOnWallpaperChange"] = false
		modified = true
	}

	// 3. features.matugen = false (matushell manages matugen internally)
	features, ok := root["features"].(map[string]any)
	if !ok || features == nil {
		features = make(map[string]any)
		root["features"] = features
	}
	if matugen, ok := features["matugen"].(bool); !ok || matugen {
		features["matugen"] = false
		modified = true
	}

	// 4. restoreOnStartup = false (matushell manage it instead)
	if restore, ok := root["restoreOnStartup"].(bool); !ok || restore {
		root["restoreOnStartup"] = false
		modified = true
	}

	// 5. playback.fullscreen = true
	playback, ok := root["playback"].(map[string]any)
	if !ok || playback == nil {
		playback = make(map[string]any)
		root["playback"] = playback
	}
	if fs, ok := playback["fullscreen"].(bool); !ok || !fs {
		playback["fullscreen"] = true
		modified = true
	}
	if scope, ok := playback["fullscreenScope"].(string); !ok || scope != "display" {
		playback["fullscreenScope"] = "display"
		modified = true
	}

	// 6. paths.steamWorkshop
	paths, ok := root["paths"].(map[string]any)
	if !ok || paths == nil {
		paths = make(map[string]any)
		root["paths"] = paths
	}
	wsDir := ""
	if cfg, err := readMatusConfig(); err == nil && cfg.Wallpaper.WeWorkshopDir != "" {
		if resolved, ok := ResolveWorkshopDir(cfg.Wallpaper.WeWorkshopDir); ok {
			wsDir = resolved
		}
	}
	currentWS, _ := paths["steamWorkshop"].(string)
	if wsDir != "" {
		if currentWS != wsDir {
			paths["steamWorkshop"] = wsDir
			modified = true
		}
	} else if currentWS == "" {
		paths["steamWorkshop"] = DefaultWorkshopDir()
		modified = true
	} else if _, ok := ResolveWorkshopDir(currentWS); !ok {
		defaultDir := DefaultWorkshopDir()
		if currentWS != defaultDir {
			paths["steamWorkshop"] = defaultDir
			modified = true
		}
	}

	// 7. library.folders = MatusConfig wallpaper directories. Without this,
	// files in extra matushell dirs are scan-invisible (watcher gates on the
	// library policy) and never get skwd thumbs.
	if cfg, err := readMatusConfig(); err == nil && len(cfg.Wallpaper.Directories) > 0 {
		folders := make([]string, 0, len(cfg.Wallpaper.Directories))
		seen := make(map[string]bool, len(cfg.Wallpaper.Directories))
		for _, d := range cfg.Wallpaper.Directories {
			clean := cleanPath(d)
			if clean == "" || seen[clean] {
				continue
			}
			seen[clean] = true
			folders = append(folders, clean)
		}
		if len(folders) > 0 {
			lib, ok := root["library"].(map[string]any)
			if !ok || lib == nil {
				lib = make(map[string]any)
				root["library"] = lib
			}
			current, _ := lib["folders"].([]any)
			same := len(current) == len(folders)
			if same {
				for i, f := range folders {
					if s, _ := current[i].(string); s != f {
						same = false
						break
					}
				}
			}
			if !same {
				lib["folders"] = folders
				modified = true
			}
		}
	}

	if modified {
		out, err := json.MarshalIndent(root, "", "  ")
		if err != nil {
			logger.Warnf("SKWD", "Failed to encode skwd-wall-v2 config: %v", err)
			return
		}
		// Atomic temp+rename so walld (or a crash) never observes a half-written file.
		tmp := cfgPath + ".tmp"
		if err := os.WriteFile(tmp, out, 0600); err != nil {
			logger.Warnf("SKWD", "Failed to write skwd-wall-v2 config: %v", err)
			return
		}
		if err := os.Rename(tmp, cfgPath); err != nil {
			logger.Warnf("SKWD", "Failed to finalize skwd-wall-v2 config: %v", err)
			_ = os.Remove(tmp)
			return
		}
		logger.Infof("SKWD", "Configured skwd-wall-v2 settings in %s", cfgPath)
	}
}

// EnsureRunning starts skwd-walld if it is not already running and rate limits respawns.
func (s *Supervisor) EnsureRunning(alreadyConnected bool) error {
	s.mu.Lock()
	defer s.mu.Unlock()

	// A Stop that lands before we take the lock must win: spawning after
	// Stop's killChild completed would orphan walld with no supervisor.
	select {
	case <-s.quit:
		return nil
	default:
	}

	EnsureSkwdConfig()

	if s.walldPath == "" {
		return ErrWalldNotFound
	}

	if s.userStopped.Load() {
		logger.Debugf("SKWD", "walld spawn suppressed: unloaded by shell")
		return nil
	}

	if alreadyConnected || s.running.Load() {
		return nil
	}

	now := time.Now()
	if !s.lastSpawn.IsZero() && now.Sub(s.lastSpawn) < minRespawnCooldown {
		logger.Warnf("SKWD", "Spawn rate-limited (last spawn was %v ago)", now.Sub(s.lastSpawn))
		return nil
	}

	s.lastSpawn = now
	cmd := exec.Command(s.walldPath, "--wait-for-session")
	cmd.Env = append(os.Environ(), "SKWD_VK_LAYER=background")
	// Run in its own process group
	cmd.SysProcAttr = &syscall.SysProcAttr{Setpgid: true}

	if err := cmd.Start(); err != nil {
		logger.Errorf("SKWD", "Failed to start skwd-walld: %v", err)
		return err
	}

	// A shutdown may have raced the spawn; honor it immediately.
	if s.postSpawnHook != nil {
		s.postSpawnHook(cmd.Process.Pid)
	}
	if s.userStopped.Load() {
		_ = syscall.Kill(-cmd.Process.Pid, syscall.SIGTERM)
		logger.Infof("SKWD", "Spawned skwd-walld (PID %d); unload requested, stopping", cmd.Process.Pid)
		go func(c *exec.Cmd) {
			_ = c.Wait()
		}(cmd)
		return nil
	}

	s.cmd = cmd
	s.running.Store(true)
	waitDone := make(chan struct{})
	s.waitDone = waitDone
	logger.Infof("SKWD", "Spawned skwd-walld (PID %d)", cmd.Process.Pid)

	go func(c *exec.Cmd) {
		err := c.Wait()
		// Single Wait owner (os/exec forbids concurrent Wait on one Cmd):
		// signal completion before taking mu so killChild's select can observe
		// it while still holding the lock.
		close(waitDone)
		s.mu.Lock()
		if s.cmd == c {
			s.cmd = nil
			s.running.Store(false)
		}
		s.mu.Unlock()

		if err != nil {
			logger.Warnf("SKWD", "skwd-walld exited: %v", err)
		} else {
			logger.Infof("SKWD", "skwd-walld exited cleanly")
		}

		// Auto-respawn after the cooldown so a mid-session crash cannot leave
		// the animated wallpaper dead until the next manual apply
		select {
		case <-s.quit:
			return
		case <-time.After(minRespawnCooldown):
		}
		select {
		case <-s.quit:
			return
		default:
		}
		if s.connected != nil && s.connected() {
			return // another walld instance is already serving the socket
		}
		_ = s.EnsureRunning(false)
	}(cmd)

	return nil
}

// Stop terminates the supervised child process for good (daemon shutdown).
func (s *Supervisor) Stop() {
	s.closeOnce.Do(func() {
		close(s.quit)
		s.killChild()
	})
}

// StopTemporarily kills the supervised walld and suppresses respawns until
// Resume
func (s *Supervisor) StopTemporarily() {
	s.userStopped.Store(true)
	s.killChild()
}

// Resume clears a StopTemporarily so EnsureRunning can spawn again
func (s *Supervisor) Resume() {
	s.userStopped.Store(false)
	s.mu.Lock()
	s.lastSpawn = time.Time{}
	s.mu.Unlock()
}

// killChild terminates the running child's process group, escalating to
// SIGKILL after 2 seconds
func (s *Supervisor) killChild() {
	s.mu.Lock()
	defer s.mu.Unlock()

	if s.cmd == nil || s.cmd.Process == nil || !s.running.Load() {
		return
	}

	logger.Infof("SKWD", "Stopping skwd-walld (PID %d)", s.cmd.Process.Pid)
	_ = syscall.Kill(-s.cmd.Process.Pid, syscall.SIGTERM)

	waitDone := s.waitDone
	if waitDone != nil {
		select {
		case <-waitDone:
		case <-time.After(2 * time.Second):
			logger.Warnf("SKWD", "skwd-walld did not exit in time; killing")
			_ = syscall.Kill(-s.cmd.Process.Pid, syscall.SIGKILL)
		}
	}
	s.cmd = nil
	s.running.Store(false)
}
