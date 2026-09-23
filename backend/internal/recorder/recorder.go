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

func getStageDir() string {
	if runtimeDir := os.Getenv("XDG_RUNTIME_DIR"); runtimeDir != "" {
		return filepath.Join(runtimeDir, "matushell", "record")
	}
	return filepath.Join(os.TempDir(), fmt.Sprintf("matushell-%d", os.Getuid()), "record")
}

// Service manages gpu-screen-recorder execution, elapsed timer, pause, and saving.
type Service struct {
	srv            *server.Server
	recording      bool
	stopping       bool
	paused         bool
	elapsedSeconds int
	stageFile      string
	saveDir        string
	cmd            *exec.Cmd
	exited         chan struct{}
	mu             sync.RWMutex
	quit           chan struct{}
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
	return s
}

// Close gracefully stops any ongoing recording.
func (s *Service) Close() {
	s.Stop()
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
	hrs := total / 3600
	mins := (total % 3600) / 60
	secs := total % 60
	if hrs > 0 {
		return fmt.Sprintf("%02d:%02d:%02d", hrs, mins, secs)
	}
	return fmt.Sprintf("%02d:%02d", mins, secs)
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

// Start launches gpu-screen-recorder with the requested parameters.
func (s *Service) Start(req StartRequest) {
	s.mu.Lock()
	if s.recording || s.stopping {
		s.mu.Unlock()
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
	s.cmd = cmd
	s.recording = true
	s.paused = false
	s.elapsedSeconds = 0

	exited := make(chan struct{})
	s.exited = exited
	s.mu.Unlock()

	if err := cmd.Start(); err != nil {
		logger.Errorf("Recorder", "Failed to start gpu-screen-recorder: %v", err)
		s.mu.Lock()
		s.recording = false
		s.mu.Unlock()
		s.broadcast()
		return
	}

	logger.Infof("Recorder", "Started recording (%v)", args)
	s.broadcast()
	_ = exec.Command("notify-send", "-a", "ScreenRecorder", "-t", "4000", "Recording started", "Recording...").Start()

	// Elapsed ticker; exits when the process exit is observed (stop or crash).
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

	// Sole owner of cmd.Wait(); an unexpected exit resets state and saves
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
		_ = exec.Command("notify-send", "-a", "ScreenRecorder", "-u", "critical", "-t", "6000", "Recording failed to save", err.Error()).Start()
		return
	}

	logger.Infof("Recorder", "Saved recording to %s", finalPath)

	go func() {
		cmd := exec.Command("notify-send",
			"-a", "ScreenRecorder",
			"-t", "8000",
			"-A", "view=View",
			"-A", "folder=Folder",
			"Recording saved",
			fileName,
		)
		out, err := cmd.Output()
		if err != nil {
			return
		}
		switch strings.TrimSpace(string(out)) {
		case "view":
			_ = exec.Command("xdg-open", finalPath).Start()
		case "folder":
			_ = exec.Command("xdg-open", s.saveDir).Start()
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
