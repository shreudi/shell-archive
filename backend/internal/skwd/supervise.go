package skwd

import (
	"errors"
	"os/exec"
	"sync"
	"sync/atomic"
	"syscall"
	"time"

	"matus/internal/logger"
)

var (
	// ErrWalldNotFound is returned when skwd-walld executable is not found in PATH.
	ErrWalldNotFound = errors.New("skwd-walld binary not found in PATH")
)

const minRespawnCooldown = 30 * time.Second

// Supervisor manages the child lifecycle of skwd-walld.
type Supervisor struct {
	walldPath string
	cmd       *exec.Cmd
	mu        sync.Mutex
	lastSpawn time.Time
	running   atomic.Bool
	quit      chan struct{}
	closeOnce sync.Once
}

// NewSupervisor checks for the skwd-walld binary and initializes supervision.
func NewSupervisor() *Supervisor {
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

// EnsureRunning starts skwd-walld if it is not already running and rate limits respawns.
func (s *Supervisor) EnsureRunning(alreadyConnected bool) error {
	s.mu.Lock()
	defer s.mu.Unlock()

	if s.walldPath == "" {
		return ErrWalldNotFound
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
	// Run in its own process group
	cmd.SysProcAttr = &syscall.SysProcAttr{Setpgid: true}

	if err := cmd.Start(); err != nil {
		logger.Errorf("SKWD", "Failed to start skwd-walld: %v", err)
		return err
	}

	s.cmd = cmd
	s.running.Store(true)
	logger.Infof("SKWD", "Spawned skwd-walld (PID %d)", cmd.Process.Pid)

	go func(c *exec.Cmd) {
		err := c.Wait()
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
	}(cmd)

	return nil
}

// Stop terminates the supervised child process.
func (s *Supervisor) Stop() {
	s.closeOnce.Do(func() {
		close(s.quit)
		s.mu.Lock()
		defer s.mu.Unlock()

		if s.cmd != nil && s.cmd.Process != nil && s.running.Load() {
			logger.Infof("SKWD", "Stopping skwd-walld (PID %d)", s.cmd.Process.Pid)
			_ = s.cmd.Process.Signal(syscall.SIGTERM)

			// Wait up to 2 seconds before force killing
			done := make(chan struct{})
			go func(c *exec.Cmd) {
				_ = c.Wait()
				close(done)
			}(s.cmd)

			select {
			case <-done:
			case <-time.After(2 * time.Second):
				logger.Warnf("SKWD", "skwd-walld did not exit in time; killing")
				_ = s.cmd.Process.Kill()
			}
			s.cmd = nil
			s.running.Store(false)
		}
	})
}
