package display

import (
	"bytes"
	"encoding/json"
	"fmt"
	"math"
	"net"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"strconv"
	"strings"
	"sync"
	"time"

	"matus/internal/logger"
	"matus/internal/server"
)

var (
	i2cBusRegex = regexp.MustCompile(`I2C bus:\s*/dev/i2c-([0-9]+)`)
)

// Service coordinates display brightness probing, debounced DDC writes, and state broadcast.
type Service struct {
	srv             *server.Server
	backend         string
	available       bool
	brightness      int
	backlightDevice string
	backlightMax    int
	ddcBus          string
	mu              sync.RWMutex
	ddcQueue        chan int
	quit            chan struct{}
	wg              sync.WaitGroup
}

// New creates and initializes the Display Service.
func New(srv *server.Server) *Service {
	s := &Service{
		srv:      srv,
		backend:  "none",
		ddcQueue: make(chan int, 10),
		quit:     make(chan struct{}),
	}

	s.registerHandlers()
	s.startDDCWorker()

	// Probe hardware asynchronously so daemon boot is never delayed
	go s.probe()

	return s
}

// Close terminates background workers.
func (s *Service) Close() {
	close(s.quit)
	s.wg.Wait()
}

func (s *Service) registerHandlers() {
	if s.srv == nil {
		return
	}

	s.srv.RegisterHandler("get_display", func(client net.Conn, raw []byte) error {
		return s.srv.Reply(client, "display", s.Data())
	})

	s.srv.RegisterHandler("set_brightness", func(client net.Conn, raw []byte) error {
		var req SetBrightnessRequest
		if err := json.Unmarshal(raw, &req); err != nil {
			return err
		}
		s.SetBrightness(req.Percent)
		return nil
	})
}

// Data returns a snapshot of current display state.
func (s *Service) Data() DisplayData {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return DisplayData{
		Available:  s.available,
		Backend:    s.backend,
		Brightness: s.brightness,
	}
}

func (s *Service) broadcast() {
	if s.srv != nil {
		s.srv.Broadcast("display", s.Data())
	}
}

func (s *Service) probe() {
	// 1. Try asdbctl (Apple Studio Display)
	if out, err := exec.Command("asdbctl", "get").Output(); err == nil {
		trimmed := strings.TrimSpace(string(out))
		if val, err := strconv.Atoi(trimmed); err == nil && val >= 0 {
			pct := int(math.Round(float64(val) * 100.0 / 101.0))
			s.mu.Lock()
			s.backend = "asdbctl"
			s.available = true
			s.brightness = pct
			s.mu.Unlock()
			logger.Infof("Display", "Probed backend: asdbctl (brightness: %d%%)", pct)
			s.broadcast()
			return
		}
	}

	// 2. Try ddcutil (external DDC/CI monitor)
	if out, err := exec.Command("ddcutil", "detect", "--brief").Output(); err == nil {
		matches := i2cBusRegex.FindSubmatch(out)
		if len(matches) > 1 {
			bus := string(matches[1])
			s.mu.Lock()
			s.backend = "ddcutil"
			s.ddcBus = bus
			s.mu.Unlock()

			// Read current brightness
			if vcpOut, err := exec.Command("ddcutil", "-b", bus, "getvcp", "10", "--brief").Output(); err == nil {
				fields := strings.Fields(string(vcpOut))
				if len(fields) >= 5 {
					cur, _ := strconv.Atoi(fields[3])
					max, _ := strconv.Atoi(fields[4])
					if max > 0 {
						pct := int(math.Round(float64(cur) / float64(max) * 100.0))
						s.mu.Lock()
						s.available = true
						s.brightness = pct
						s.mu.Unlock()
						logger.Infof("Display", "Probed backend: ddcutil (bus %s, brightness: %d%%)", bus, pct)
						s.broadcast()
						return
					}
				}
			}
		}
	}

	// 3. Try sysfs backlight (laptops / internal displays)
	backlightDir := "/sys/class/backlight"
	if entries, err := os.ReadDir(backlightDir); err == nil && len(entries) > 0 {
		device := entries[0].Name()
		devPath := filepath.Join(backlightDir, device)
		maxData, errMax := os.ReadFile(filepath.Join(devPath, "max_brightness"))
		curData, errCur := os.ReadFile(filepath.Join(devPath, "brightness"))
		if errMax == nil && errCur == nil {
			maxVal, _ := strconv.Atoi(strings.TrimSpace(string(maxData)))
			curVal, _ := strconv.Atoi(strings.TrimSpace(string(curData)))
			if maxVal > 0 {
				pct := int(math.Round(float64(curVal) / float64(maxVal) * 100.0))
				s.mu.Lock()
				s.backend = "backlight"
				s.backlightDevice = device
				s.backlightMax = maxVal
				s.brightness = pct
				s.available = true
				s.mu.Unlock()
				logger.Infof("Display", "Probed backend: backlight (dev %s, brightness: %d%%)", device, pct)
				s.broadcast()
				return
			}
		}
	}

	s.mu.Lock()
	s.backend = "none"
	s.available = false
	s.brightness = 0
	s.mu.Unlock()
	logger.Infof("Display", "No supported brightness backend found")
	s.broadcast()
}

func (s *Service) startDDCWorker() {
	s.wg.Add(1)
	go func() {
		defer s.wg.Done()
		lastQueued := -1
		ticker := time.NewTicker(400 * time.Millisecond)
		defer ticker.Stop()

		for {
			select {
			case val := <-s.ddcQueue:
				lastQueued = val
			case <-ticker.C:
				if lastQueued >= 0 {
					s.mu.RLock()
					bus := s.ddcBus
					s.mu.RUnlock()
					if bus != "" {
						_ = exec.Command("ddcutil", "-b", bus, "setvcp", "10", strconv.Itoa(lastQueued)).Run()
					}
					lastQueued = -1
				}
			case <-s.quit:
				return
			}
		}
	}()
}

// SetBrightness updates brightness and issues commands to the appropriate backend.
func (s *Service) SetBrightness(percent int) {
	if percent < 1 {
		percent = 1
	} else if percent > 100 {
		percent = 100
	}

	s.mu.Lock()
	if s.brightness == percent || !s.available {
		s.mu.Unlock()
		return
	}
	s.brightness = percent
	backend := s.backend
	s.mu.Unlock()

	s.broadcast()

	switch backend {
	case "asdbctl":
		go func() {
			_ = exec.Command("asdbctl", "set", strconv.Itoa(percent)).Run()
		}()
	case "ddcutil":
		select {
		case s.ddcQueue <- percent:
		default:
			// Drain old item and update with newest
			select {
			case <-s.ddcQueue:
			default:
			}
			s.ddcQueue <- percent
		}
	case "backlight":
		go func() {
			_ = exec.Command("brightnessctl", "s", fmt.Sprintf("%d%%", percent)).Run()
		}()
	}
}

// ParseDDCDetectBus extracts the I2C bus number from ddcutil detect brief output.
func ParseDDCDetectBus(output []byte) string {
	matches := i2cBusRegex.FindSubmatch(output)
	if len(matches) > 1 {
		return string(matches[1])
	}
	return ""
}

// ParseDDCBrightness extracts current and max values from ddcutil getvcp brief output.
func ParseDDCBrightness(output []byte) (cur, max int, ok bool) {
	fields := bytes.Fields(output)
	if len(fields) >= 5 {
		c, errC := strconv.Atoi(string(fields[3]))
		m, errM := strconv.Atoi(string(fields[4]))
		if errC == nil && errM == nil && m > 0 {
			return c, m, true
		}
	}
	return 0, 0, false
}
