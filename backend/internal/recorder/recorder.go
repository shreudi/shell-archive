package recorder

import (
	"encoding/json"
	"fmt"
	"io"
	"net"
	"os"
	"os/exec"
	"path/filepath"
	"strconv"
	"strings"
	"sync"
	"syscall"
	"time"

	"matus/internal/logger"
	"matus/internal/server"
)

var procDir = "/proc"

func getStageDir() string {
	if runtimeDir := os.Getenv("XDG_RUNTIME_DIR"); runtimeDir != "" {
		return filepath.Join(runtimeDir, "matushell", "record")
	}
	return filepath.Join(os.TempDir(), fmt.Sprintf("matushell-%d", os.Getuid()), "record")
}

// Service manages gpu-screen-recorder execution, elapsed timer, pause, and saving.
type Service struct {
	srv              *server.Server
	recording        bool
	stopping         bool
	paused           bool
	elapsedSeconds   int
	stageFile        string
	saveDir          string
	cmd              *exec.Cmd
	exited           chan struct{}
	externalPid      int
	externalStart    time.Time
	externalOutput   string
	externalPausedAt time.Time
	mu               sync.RWMutex
	quit             chan struct{}
	closeOnce        sync.Once
}

// New creates and initializes the Recorder Service.
func New(srv *server.Server) *Service {
	home, err := os.UserHomeDir()
	if err != nil {
		home = os.Getenv("HOME")
	}

	stageDir := getStageDir()
	saveDir := filepath.Join(home, "Videos", "Recordings")
	_ = os.MkdirAll(stageDir, 0700)
	_ = os.MkdirAll(saveDir, 0755)

	s := &Service{
		srv:       srv,
		stageFile: filepath.Join(stageDir, "recording.mp4"),
		saveDir:   saveDir,
		quit:      make(chan struct{}),
	}

	s.registerHandlers()
	go s.scanLoop()
	return s
}

// Close gracefully stops any ongoing recording.
func (s *Service) Close() {
	s.Stop()
	s.closeOnce.Do(func() {
		close(s.quit)
	})
}

func (s *Service) registerHandlers() {
	if s.srv == nil {
		return
	}

	s.srv.RegisterHandler("get_recorder", func(client net.Conn, raw []byte) error {
		return s.srv.Reply(client, "recorder", s.Data())
	})

	s.srv.RegisterHandler("record_start", func(client net.Conn, raw []byte) error {
		var req StartRequest
		if err := json.Unmarshal(raw, &req); err != nil {
			return err
		}
		s.Start(req)
		return nil
	})

	s.srv.RegisterHandler("record_stop", func(client net.Conn, raw []byte) error {
		s.Stop()
		return nil
	})

	s.srv.RegisterHandler("record_pause", func(client net.Conn, raw []byte) error {
		s.TogglePause()
		return nil
	})
}

// FormatElapsed converts seconds to HH:MM:SS or MM:SS string.
func FormatElapsed(total int) string {
	if total >= 3600 {
		return fmt.Sprintf("%02d:%02d:%02d", total/3600, (total%3600)/60, total%60)
	}
	return fmt.Sprintf("%02d:%02d", total/60, total%60)
}

// Data returns a snapshot of recorder status.
func (s *Service) Data() RecorderData {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return RecorderData{
		Recording:        s.recording,
		Paused:           s.paused,
		ElapsedSeconds:   s.elapsedSeconds,
		FormattedElapsed: FormatElapsed(s.elapsedSeconds),
	}
}

func (s *Service) broadcast() {
	if s.srv != nil {
		s.srv.Broadcast("recorder", s.Data())
	}
}

// scanLoop adopts gpu-screen-recorder sessions the daemon did not spawn.
func (s *Service) scanLoop() {
	ticker := time.NewTicker(time.Second)
	defer ticker.Stop()
	for {
		select {
		case <-s.quit:
			return
		case <-ticker.C:
			s.reconcile(procDir)
		}
	}
}

// reconcile merges an external gpu-screen-recorder session into the shared
// state, the scan runs outside the lock so IPC queries are never blocked.
func (s *Service) reconcile(dir string) {
	pid, started, output := findExternal(dir)

	s.mu.Lock()
	// Skip only for an own child.
	if s.cmd != nil {
		s.mu.Unlock()
		return
	}

	if s.stopping {
		if s.externalPid != 0 && pid == s.externalPid {
			// External process is still finalizing after Stop()
			s.mu.Unlock()
			return
		}
		// External process has exited after Stop()
		endedOutput := s.externalOutput
		s.externalPid = 0
		s.externalOutput = ""
		s.stopping = false
		s.mu.Unlock()

		if endedOutput != "" {
			if _, err := os.Stat(endedOutput); err == nil {
				notifySavedFn(endedOutput, filepath.Dir(endedOutput))
			} else {
				logger.Warnf("Recorder", "External recording output not found: %s", endedOutput)
			}
		}
		return
	}

	changed := false
	endedOutput := ""
	switch {
	case pid == 0 && s.externalPid == 0:
	case pid == 0:
		logger.Infof("Recorder", "External gpu-screen-recorder session ended")
		endedOutput = s.externalOutput
		s.recording = false
		s.externalPid = 0
		s.externalOutput = ""
		s.paused = false
		s.elapsedSeconds = 0
		changed = true
	case pid != s.externalPid:
		if output != "" {
			logger.Infof("Recorder", "Adopting external gpu-screen-recorder session (pid %d, output %s)", pid, output)
		} else {
			logger.Infof("Recorder", "Adopting external gpu-screen-recorder session (pid %d)", pid)
		}
		s.recording = true
		s.externalPid = pid
		s.externalStart = started
		s.externalOutput = output
		s.elapsedSeconds = int(time.Since(started).Seconds())
		s.paused = false
		changed = true
	case !s.paused:
		s.elapsedSeconds = int(time.Since(s.externalStart).Seconds())
		changed = true
	}
	s.mu.Unlock()

	if changed {
		s.broadcast()
	}

	// gsr finalizes before exiting, so the file is complete once the pid is gone.
	if endedOutput != "" {
		if _, err := os.Stat(endedOutput); err == nil {
			notifySavedFn(endedOutput, filepath.Dir(endedOutput))
		} else {
			logger.Warnf("Recorder", "External recording output not found: %s", endedOutput)
		}
	}
}

// findExternal finds a running gpu-screen-recorder process: pid, start time,
// and -o output path.
func findExternal(dir string) (int, time.Time, string) {
	entries, err := os.ReadDir(dir)
	if err != nil {
		return 0, time.Time{}, ""
	}
	currentUid := uint32(os.Getuid())
	for _, entry := range entries {
		pid, err := strconv.Atoi(entry.Name())
		if err != nil {
			continue
		}
		procPath := filepath.Join(dir, entry.Name())
		info, err := os.Stat(procPath)
		if err != nil {
			continue
		}
		if stat, ok := info.Sys().(*syscall.Stat_t); ok {
			if stat.Uid != currentUid {
				continue
			}
		}
		cmdline, err := os.ReadFile(filepath.Join(procPath, "cmdline"))
		if err != nil {
			continue
		}
		argv0, _, _ := strings.Cut(string(cmdline), "\x00")
		if filepath.Base(argv0) != "gpu-screen-recorder" {
			continue
		}
		// /proc/<pid> mtime is the process start time.
		return pid, info.ModTime(), parseOutput(procPath, string(cmdline))
	}
	return 0, time.Time{}, ""
}

// extracts the -o output file from a gpu-screen-recorder cmdline.
func parseOutput(procEntry string, cmdline string) string {
	args := strings.Split(cmdline, "\x00")
	for i, arg := range args {
		if arg == "-o" && i+1 < len(args) && args[i+1] != "" {
			out := args[i+1]
			if filepath.IsAbs(out) {
				return out
			}
			if cwd, err := os.Readlink(filepath.Join(procEntry, "cwd")); err == nil {
				return filepath.Join(cwd, out)
			}
			return ""
		}
	}
	return ""
}

// Start launches gpu-screen-recorder with the requested parameters.
func (s *Service) Start(req StartRequest) {
	s.mu.Lock()
	if s.recording || s.stopping {
		s.mu.Unlock()
		return
	}

	// Refuse if an external session exists that the scanner has not adopted yet.
	if pid, _, _ := findExternal(procDir); pid != 0 {
		s.mu.Unlock()
		logger.Warnf("Recorder", "Refusing to start: external gpu-screen-recorder already running (pid %d)", pid)
		return
	}

	_ = os.Remove(s.stageFile)

	args := []string{}
	if req.Mode == "region" && req.Region != "" {
		args = append(args, "-w", "region", "-region", req.Region)
	} else if req.Monitor != "" {
		args = append(args, "-w", req.Monitor)
	} else {
		args = append(args, "-w", "screen")
	}

	fps := req.FPS
	if fps <= 0 {
		fps = 60
	}
	args = append(args, "-f", strconv.Itoa(fps))

	if req.Bitrate > 0 {
		args = append(args, "-bm", "cbr", "-q", strconv.Itoa(req.Bitrate*1000))
	} else {
		q := req.Quality
		if q == "" {
			q = "very_high"
		}
		args = append(args, "-q", q)
	}

	tune := req.Tune
	if tune == "" {
		tune = "quality"
	}
	args = append(args, "-tune", tune)

	audio := req.Audio
	if audio == "" {
		audio = "default_output"
	}
	if audio != "none" {
		args = append(args, "-a", audio)
	}

	args = append(args, "-c", "mp4", "-o", s.stageFile)

	cmd := exec.Command("gpu-screen-recorder", args...)
	if err := cmd.Start(); err != nil {
		s.mu.Unlock()
		logger.Errorf("Recorder", "Failed to start gpu-screen-recorder: %v", err)
		return
	}

	s.cmd = cmd
	s.recording = true
	s.paused = false
	s.elapsedSeconds = 0

	exited := make(chan struct{})
	s.exited = exited
	s.mu.Unlock()

	logger.Infof("Recorder", "Started recording (%v)", args)
	s.broadcast()
	go func() {
		_ = exec.Command("notify-send", "-a", "ScreenRecorder", "-t", "4000", "Recording started", "Recording...").Run()
	}()

	// exits when the process exit is observed (stop or crash).
	ticker := time.NewTicker(1 * time.Second)
	go func() {
		for {
			select {
			case <-exited:
				return
			case <-ticker.C:
				s.mu.RLock()
				rec := s.recording
				p := s.paused
				s.mu.RUnlock()

				if rec && !p {
					s.mu.Lock()
					s.elapsedSeconds++
					s.mu.Unlock()
					s.broadcast()
				}
			}
		}
	}()

	// Sole owner of cmd.Wait() an unexpected exit resets state and saves
	// the partial recording instead of leaving "recording" stuck on.
	go func() {
		err := cmd.Wait()

		s.mu.Lock()
		crashed := s.recording && s.cmd == cmd
		if crashed {
			s.recording = false
			s.paused = false
			s.stopping = true
		}
		s.mu.Unlock()
		ticker.Stop()
		close(exited)

		if !crashed {
			return
		}
		logger.Warnf("Recorder", "gpu-screen-recorder exited unexpectedly: %v", err)
		s.finalize()

		s.mu.Lock()
		s.stopping = false
		s.cmd = nil
		s.mu.Unlock()

		s.broadcast()
	}()
}

// TogglePause flips recording pause state via SIGUSR2.
func (s *Service) TogglePause() {
	s.mu.Lock()
	// External session: SIGUSR2 toggles pause
	if s.recording && s.cmd == nil && s.externalPid != 0 {
		pid := s.externalPid
		s.paused = !s.paused
		if s.paused {
			s.externalPausedAt = time.Now()
		} else if !s.externalPausedAt.IsZero() {
			s.externalStart = s.externalStart.Add(time.Since(s.externalPausedAt))
			s.externalPausedAt = time.Time{}
			s.elapsedSeconds = int(time.Since(s.externalStart).Seconds())
		}
		s.mu.Unlock()

		s.broadcast()
		_ = syscall.Kill(pid, syscall.SIGUSR2)
		return
	}

	if !s.recording || s.cmd == nil || s.cmd.Process == nil {
		s.mu.Unlock()
		return
	}
	_ = s.cmd.Process.Signal(syscall.SIGUSR2)
	s.paused = !s.paused
	s.mu.Unlock()

	s.broadcast()
}

// Stop terminates recording gracefully with SIGINT and moves finalized file.
func (s *Service) Stop() {
	s.mu.Lock()
	// External session: SIGINT the foreign pid; the scanner confirms the exit.
	if s.recording && s.cmd == nil && s.externalPid != 0 {
		pid := s.externalPid
		s.recording = false
		s.stopping = true
		s.paused = false
		s.elapsedSeconds = 0
		s.mu.Unlock()

		s.broadcast()
		logger.Infof("Recorder", "Stopping external gpu-screen-recorder (pid %d)", pid)
		_ = syscall.Kill(pid, syscall.SIGINT)
		return
	}

	if !s.recording || s.stopping || s.cmd == nil || s.cmd.Process == nil {
		s.mu.Unlock()
		return
	}

	cmd := s.cmd
	exited := s.exited
	s.recording = false
	s.stopping = true
	s.paused = false
	s.mu.Unlock()

	s.broadcast()

	logger.Infof("Recorder", "Stopping recording and waiting for container finalization...")

	// Send SIGINT for clean mp4 moov flush; the exit watcher reaps the process.
	_ = cmd.Process.Signal(syscall.SIGINT)

	select {
	case <-exited:
		logger.Infof("Recorder", "gpu-screen-recorder exited cleanly")
	case <-time.After(10 * time.Second):
		logger.Warnf("Recorder", "Timed out waiting for moov flush, force killing")
		_ = cmd.Process.Kill()
		<-exited
	}

	s.finalize()

	s.mu.Lock()
	s.stopping = false
	s.cmd = nil
	s.mu.Unlock()
}

// finalize moves the staged recording to its final destination, if any.
func (s *Service) finalize() {
	info, err := os.Stat(s.stageFile)
	if err != nil || info.Size() == 0 {
		logger.Warnf("Recorder", "No valid recording found at %s (stat err: %v)", s.stageFile, err)
		return
	}

	timestamp := time.Now().Format("2006-01-02_15.04.05")
	fileName := fmt.Sprintf("recording_%s.mp4", timestamp)
	finalPath := filepath.Join(s.saveDir, fileName)

	if err := moveFile(s.stageFile, finalPath); err != nil {
		logger.Errorf("Recorder", "Failed to save recording %s -> %s: %v", s.stageFile, finalPath, err)
		go func() {
			_ = exec.Command("notify-send", "-a", "ScreenRecorder", "-u", "critical", "-t", "6000", "Recording failed to save", err.Error()).Run()
		}()
		return
	}

	logger.Infof("Recorder", "Saved recording to %s", finalPath)
	notifySavedFn(finalPath, s.saveDir)
}

// Test seam over notifySaved (view/folder toast).
var notifySavedFn = notifySaved

func notifySaved(path, folder string) {
	go func() {
		cmd := exec.Command("notify-send",
			"-a", "ScreenRecorder",
			"-t", "8000",
			"-A", "view=View",
			"-A", "folder=Folder",
			"Recording saved",
			filepath.Base(path),
		)
		out, err := cmd.Output()
		if err != nil {
			return
		}
		switch strings.TrimSpace(string(out)) {
		case "view":
			_ = exec.Command("xdg-open", path).Run()
		case "folder":
			_ = exec.Command("xdg-open", folder).Run()
		}
	}()
}

// moveFile moves a file from src to dst, handling cross-filesystem boundaries.
func moveFile(src, dst string) error {
	if err := os.MkdirAll(filepath.Dir(dst), 0755); err != nil {
		return err
	}

	// Try atomic rename first (works on same filesystem)
	if err := os.Rename(src, dst); err == nil {
		return nil
	}

	// Fallback to copy + remove across filesystem boundaries
	in, err := os.Open(src)
	if err != nil {
		return err
	}
	defer in.Close()

	out, err := os.Create(dst)
	if err != nil {
		return err
	}
	defer out.Close()

	if _, err := io.Copy(out, in); err != nil {
		_ = os.Remove(dst)
		return err
	}

	if err := out.Sync(); err != nil {
		_ = os.Remove(dst)
		return err
	}

	_ = in.Close()
	_ = out.Close()

	return os.Remove(src)
}
