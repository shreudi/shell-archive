package clipboard

import (
	"crypto/md5"
	"encoding/hex"
	"fmt"
	"io"
	"os"
	"os/exec"
	"path/filepath"
	"sort"
	"strings"
	"sync"
	"time"

	"matus/internal/logger"
	"matus/internal/server"
)

const (
	clipDir      = "/tmp/matushell/clipboard-notif"
	lastHashFile = "/tmp/matushell/clipboard-notif/.last_hash"
	lockFile     = "/tmp/matushell-snip/.suppress_clipboard_notif"
	maxClips     = 10
)

// Service supervises the Wayland clipboard image watcher.
type Service struct {
	srv  *server.Server
	cmd  *exec.Cmd
	mu   sync.Mutex
	quit chan struct{}
}

// New creates and starts the clipboard image watcher service.
func New(srv *server.Server) *Service {
	s := &Service{
		srv:  srv,
		quit: make(chan struct{}),
	}

	if _, err := exec.LookPath("wl-paste"); err != nil {
		logger.Infof("Clipboard", "wl-paste not found in PATH, image watcher disabled")
		return s
	}

	_ = os.MkdirAll(clipDir, 0755)

	s.seedInitialHash()
	s.startWatcher()

	return s
}

// Close stops the clipboard watcher child process.
func (s *Service) Close() {
	s.mu.Lock()
	defer s.mu.Unlock()

	if s.cmd != nil && s.cmd.Process != nil {
		_ = s.cmd.Process.Kill()
		s.cmd = nil
	}
}

func (s *Service) seedInitialHash() {
	// Check if clipboard contains an image at startup
	typesCmd := exec.Command("wl-paste", "-l")
	out, err := typesCmd.Output()
	if err != nil {
		return
	}

	hasImage := false
	for _, line := range strings.Split(string(out), "\n") {
		if strings.HasPrefix(strings.TrimSpace(line), "image/") {
			hasImage = true
			break
		}
	}

	if !hasImage {
		return
	}

	imgCmd := exec.Command("wl-paste", "--type", "image")
	imgBytes, err := imgCmd.Output()
	if err != nil || len(imgBytes) == 0 {
		return
	}

	h := md5.Sum(imgBytes)
	hashStr := hex.EncodeToString(h[:])
	_ = os.WriteFile(lastHashFile, []byte(hashStr), 0644)
}

func (s *Service) startWatcher() {
	exe, err := os.Executable()
	if err != nil {
		exe = "matus"
	}

	cmd := exec.Command("wl-paste", "--type", "image", "--watch", exe, "clipnotify")
	if err := cmd.Start(); err != nil {
		logger.Errorf("Clipboard", "Failed to start wl-paste watcher: %v", err)
		return
	}

	s.mu.Lock()
	s.cmd = cmd
	s.mu.Unlock()

	logger.Infof("Clipboard", "Clipboard image watcher started (PID %d)", cmd.Process.Pid)

	go func() {
		_ = cmd.Wait()
		s.mu.Lock()
		if s.cmd == cmd {
			s.cmd = nil
		}
		s.mu.Unlock()
	}()
}

// HandleClipNotify processes image bytes piped via stdin from wl-paste --watch.
func HandleClipNotify() {
	if IsSuppressed(lockFile, 3*time.Second) {
		return
	}

	data, err := io.ReadAll(os.Stdin)
	if err != nil || len(data) == 0 {
		return
	}

	h := md5.Sum(data)
	hashStr := hex.EncodeToString(h[:])

	if lastHash, err := os.ReadFile(lastHashFile); err == nil {
		if strings.TrimSpace(string(lastHash)) == hashStr {
			return
		}
	}

	_ = os.MkdirAll(clipDir, 0755)
	_ = os.WriteFile(lastHashFile, []byte(hashStr), 0644)

	outPath := filepath.Join(clipDir, fmt.Sprintf("clip_%d.png", time.Now().UnixNano()))
	if err := os.WriteFile(outPath, data, 0644); err != nil {
		return
	}

	_ = exec.Command("notify-send", "-a", "Clipboard", "-i", "file://"+outPath,
		"-h", "string:image-path:file://"+outPath, "-t", "4000",
		"Image copied", "Image copied to clipboard").Run()

	PruneOldClips(clipDir, maxClips)
}

// IsSuppressed checks whether the lock file exists and was modified within threshold.
func IsSuppressed(path string, threshold time.Duration) bool {
	info, err := os.Stat(path)
	if err != nil {
		return false
	}
	return time.Since(info.ModTime()) < threshold
}

// PruneOldClips deletes all but the N most recent clip_*.png files in the target directory.
func PruneOldClips(dir string, keepCount int) {
	entries, err := os.ReadDir(dir)
	if err != nil {
		return
	}

	type fileWithTime struct {
		name    string
		modTime time.Time
	}

	var clips []fileWithTime
	for _, entry := range entries {
		if entry.IsDir() || !strings.HasPrefix(entry.Name(), "clip_") || !strings.HasSuffix(entry.Name(), ".png") {
			continue
		}
		info, err := entry.Info()
		if err != nil {
			continue
		}
		clips = append(clips, fileWithTime{name: entry.Name(), modTime: info.ModTime()})
	}

	if len(clips) <= keepCount {
		return
	}

	// Sort newest first
	sort.Slice(clips, func(i, j int) bool {
		return clips[i].modTime.After(clips[j].modTime)
	})

	for _, old := range clips[keepCount:] {
		_ = os.Remove(filepath.Join(dir, old.name))
	}
}
