package nightlight

import (
	"encoding/json"
	"net"
	"os/exec"
	"strconv"
	"sync"
	"time"

	"matus/internal/logger"
	"matus/internal/server"
)

const (
	maxCrashRetries = 5
)

// Service supervises the hyprsunset child process and manages temperature states.
type Service struct {
	srv         *server.Server
	available   bool
	enabled     bool
	currentTemp int
	currentMode string
	cmd         *exec.Cmd
	crashCount  int
	mu          sync.RWMutex
	quit        chan struct{}
}

// New creates and initializes the NightLight Service.
func New(srv *server.Server) *Service {
	_, err := exec.LookPath("hyprsunset")
	available := err == nil

	s := &Service{
		srv:         srv,
		available:   available,
		enabled:     false,
		currentTemp: 4500,
		currentMode: "night",
		quit:        make(chan struct{}),
	}

	s.registerHandlers()

	if available {
		logger.Debugf("NightLight", "hyprsunset available")
		// Clean up existing unmanaged hyprsunset instances
		_ = exec.Command("pkill", "-x", "hyprsunset").Run()
	} else {
		logger.Infof("NightLight", "hyprsunset not found in PATH")
	}

	return s
}

// Close terminates hyprsunset process on shutdown.
func (s *Service) Close() {
	s.mu.Lock()
	if s.cmd != nil && s.cmd.Process != nil {
		_ = s.cmd.Process.Kill()
	}
	s.mu.Unlock()
	close(s.quit)
}

func (s *Service) registerHandlers() {
	if s.srv == nil {
		return
	}

	s.srv.RegisterHandler("get_nightlight", func(client net.Conn, raw []byte) error {
		return s.srv.Reply(client, "nightlight", s.Data())
	})

	s.srv.RegisterHandler("set_nightlight", func(client net.Conn, raw []byte) error {
		var req SetNightLightRequest
		if err := json.Unmarshal(raw, &req); err != nil {
			return err
		}
		s.Apply(req)
		return nil
	})

	s.srv.RegisterHandler("toggle_nightlight", func(client net.Conn, raw []byte) error {
		s.Toggle()
		return nil
	})
}

// Data returns a snapshot of current night light state.
func (s *Service) Data() NightLightData {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return NightLightData{
		Available:   s.available,
		Enabled:     s.enabled,
		CurrentTemp: s.currentTemp,
		CurrentMode: s.currentMode,
	}
}

func (s *Service) broadcast() {
	if s.srv != nil {
		s.srv.Broadcast("nightlight", s.Data())
	}
}

// Toggle inverts night light enabled state.
func (s *Service) Toggle() {
	s.mu.Lock()
	if !s.available {
		s.mu.Unlock()
		return
	}
	s.enabled = !s.enabled
	enabled := s.enabled
	s.mu.Unlock()

	logger.Debugf("NightLight", "Toggled enabled: %v", enabled)
	if enabled {
		s.startProcess()
	} else {
		s.stopProcess()
	}
	s.broadcast()
}

// Apply updates configuration fields and restarts hyprsunset if needed.
func (s *Service) Apply(req SetNightLightRequest) {
	s.mu.Lock()
	if !s.available {
		s.mu.Unlock()
		return
	}

	stateChanged := false
	tempChanged := false

	if req.Enabled != nil && *req.Enabled != s.enabled {
		s.enabled = *req.Enabled
		stateChanged = true
	}
	if req.CurrentTemp > 0 && req.CurrentTemp != s.currentTemp {
		s.currentTemp = req.CurrentTemp
		tempChanged = true
	}
	if req.CurrentMode != "" {
		s.currentMode = req.CurrentMode
	}

	enabled := s.enabled
	s.mu.Unlock()

	if stateChanged {
		if enabled {
			s.startProcess()
		} else {
			s.stopProcess()
		}
	} else if enabled && tempChanged {
		s.startProcess()
	}

	s.broadcast()
}

func (s *Service) startProcess() {
	s.mu.Lock()
	defer s.mu.Unlock()

	if !s.available || !s.enabled {
		return
	}

	if s.cmd != nil && s.cmd.Process != nil {
		_ = s.cmd.Process.Kill()
		s.cmd = nil
	}

	tempStr := strconv.Itoa(s.currentTemp)
	cmd := exec.Command("hyprsunset", "--temperature", tempStr)
	s.cmd = cmd
	startedAt := time.Now()

	if err := cmd.Start(); err != nil {
		logger.Errorf("NightLight", "Failed to start hyprsunset: %v", err)
		return
	}

	logger.Infof("NightLight", "Started hyprsunset at %sK (mode: %s)", tempStr, s.currentMode)

	go func(runningCmd *exec.Cmd) {
		err := runningCmd.Wait()
		s.mu.Lock()
		defer s.mu.Unlock()

		// If this is no longer the active command, ignore exit
		if s.cmd != runningCmd {
			return
		}

		if s.enabled {
			// Only a stable run (30s uptime) clears the crash counter —
			// resetting on every respawn made the retry cap unreachable.
			if time.Since(startedAt) >= 30*time.Second {
				s.crashCount = 0
			}
			s.crashCount++
			if s.crashCount >= maxCrashRetries {
				logger.Errorf("NightLight", "hyprsunset crashed %d times, disabling", s.crashCount)
				s.enabled = false
				s.broadcast()
				return
			}
			logger.Warnf("NightLight", "hyprsunset exited (%v), restarting (attempt %d/%d)", err, s.crashCount, maxCrashRetries)
			time.AfterFunc(1*time.Second, func() {
				select {
				case <-s.quit:
					return
				default:
				}
				s.startProcess()
			})
		}
	}(cmd)
}

func (s *Service) stopProcess() {
	s.mu.Lock()
	defer s.mu.Unlock()

	if s.cmd != nil && s.cmd.Process != nil {
		_ = s.cmd.Process.Kill()
		s.cmd = nil
	}
	logger.Infof("NightLight", "Stopped hyprsunset")
}
