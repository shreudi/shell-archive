package keyboard

import (
	"encoding/binary"
	"net"
	"os"
	"path/filepath"
	"strings"
	"sync"
	"syscall"
	"time"
	"unsafe"

	"golang.org/x/sys/unix"

	"matus/internal/logger"
	"matus/internal/server"
)

const (
	evKeyType     = 0x01
	evLedType     = 0x11
	keyCapslock   = 58
	keyNumlock    = 69
	ledNumLock    = 0x00
	ledCaps       = 0x01
	keyStatePress = 1

	// some delay so it doesnt detect multiple presses from the same physical keypress on multiple devices
	toggleDedupeWindow = 80 * time.Millisecond

	// Linux ioctl constants for evdev
	ioctlEvBit0      = 0x80044520 // EVIOCGBIT(0, 4)
	ioctlLedBit      = 0x80014519 // EVIOCGLED(1)
	ioctlLedBitQuery = 0x80014531 // EVIOCGBIT(EV_LED, 1)
)

func ioctl(fd int, req uint, arg unsafe.Pointer) error {
	_, _, errno := syscall.Syscall(syscall.SYS_IOCTL, uintptr(fd), uintptr(req), uintptr(arg))
	if errno != 0 {
		return errno
	}
	return nil
}

// Service monitors hardware keyboard lock states via evdev and sysfs inotify.
type Service struct {
	srv         *server.Server
	sysfsPath   string
	available   bool
	capsLock    bool
	numLock     bool
	devices     map[string]*os.File
	devicePaths map[string]bool
	lastToggle  map[uint16]time.Time
	stopFd      int
	mu          sync.RWMutex
	quit        chan struct{}
	closeOnce   sync.Once
	wg          sync.WaitGroup
}

// New creates and starts the Keyboard Lock Service.
func New(srv *server.Server) *Service {
	stopFd, err := unix.Eventfd(0, unix.EFD_NONBLOCK|unix.EFD_CLOEXEC)
	if err != nil {
		logger.Warnf("Keyboard", "Failed to create stop eventfd: %v", err)
		stopFd = -1
	}

	s := &Service{
		srv:         srv,
		sysfsPath:   "/sys/class/leds",
		devices:     make(map[string]*os.File),
		devicePaths: make(map[string]bool),
		lastToggle:  make(map[uint16]time.Time),
		stopFd:      stopFd,
		quit:        make(chan struct{}),
	}

	s.registerHandlers()
	s.init()

	return s
}

// Close stops all device listeners and inotify watchers cleanly.
func (s *Service) Close() {
	s.closeOnce.Do(func() {
		close(s.quit)

		// Wake up all polling goroutines via stopFd
		if s.stopFd >= 0 {
			var b [8]byte
			binary.LittleEndian.PutUint64(b[:], 1)
			_, _ = unix.Write(s.stopFd, b[:])
		}

		s.wg.Wait()

		if s.stopFd >= 0 {
			_ = unix.Close(s.stopFd)
		}
	})
}

func (s *Service) registerHandlers() {
	if s.srv == nil {
		return
	}

	s.srv.RegisterHandler("get_keyboard_locks", func(client net.Conn, raw []byte) error {
		return s.srv.Reply(client, "keyboard_locks", s.Data())
	})
}

// Data returns a snapshot of current keyboard lock states.
func (s *Service) Data() KeyboardLocksData {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return KeyboardLocksData{
		Available: s.available,
		CapsLock:  s.capsLock,
		NumLock:   s.numLock,
	}
}

func (s *Service) broadcast() {
	if s.srv != nil {
		s.srv.Broadcast("keyboard_locks", s.Data())
	}
}

func (s *Service) updateLocks(caps, num bool) {
	s.mu.Lock()
	changed := (s.capsLock != caps) || (s.numLock != num) || !s.available
	s.capsLock = caps
	s.numLock = num
	s.available = true
	s.mu.Unlock()

	if changed {
		logger.Infof("Keyboard", "Lock states updated: CapsLock=%v, NumLock=%v", caps, num)
		s.broadcast()
	}
}

func (s *Service) updateCapsLock(caps bool) {
	s.mu.Lock()
	changed := (s.capsLock != caps) || !s.available
	s.capsLock = caps
	s.available = true
	num := s.numLock
	s.mu.Unlock()

	if changed {
		logger.Infof("Keyboard", "Lock states updated: CapsLock=%v, NumLock=%v", caps, num)
		s.broadcast()
	}
}

func (s *Service) updateNumLock(num bool) {
	s.mu.Lock()
	changed := (s.numLock != num) || !s.available
	s.numLock = num
	s.available = true
	caps := s.capsLock
	s.mu.Unlock()

	if changed {
		logger.Infof("Keyboard", "Lock states updated: CapsLock=%v, NumLock=%v", caps, num)
		s.broadcast()
	}
}

func (s *Service) init() {
	// 1. Initial query from evdev or sysfs
	caps, num, ok := s.probeInitialState()
	if ok {
		s.mu.Lock()
		s.available = true
		s.capsLock = caps
		s.numLock = num
		s.mu.Unlock()
		logger.Infof("Keyboard", "Initial lock state: CapsLock=%v, NumLock=%v", caps, num)
		s.broadcast()
	}

	// 2. Scan and monitor evdev devices
	s.scanAndMonitorEvdev()

	// 3. Start inotify watcher for device hotplug & sysfs fallback poller
	s.wg.Add(1)
	go s.watchHotplugAndSysfs()
}

// claimToggle admits one optimistic toggle per lock key within the dedupe
// window so the same physical press can arrive on several evdev nodes at once.
func (s *Service) claimToggle(code uint16) bool {
	s.mu.Lock()
	defer s.mu.Unlock()
	now := time.Now()
	if now.Sub(s.lastToggle[code]) < toggleDedupeWindow {
		return false
	}
	s.lastToggle[code] = now
	return true
}

func (s *Service) probeCurrentState() (caps, num, ok bool) {
	// 1. Try reading LED state from open evdev devices
	s.mu.RLock()
	defer s.mu.RUnlock()

	for _, f := range s.devices {
		// Only trust nodes that actually expose the caps/num LED bits, otherwise a
		// random LED-less device (map order) reports false state every probe.
		var ledBits byte
		if err := ioctl(int(f.Fd()), ioctlLedBitQuery, unsafe.Pointer(&ledBits)); err != nil {
			continue
		}
		if ledBits&(1<<ledCaps) == 0 && ledBits&(1<<ledNumLock) == 0 {
			continue
		}
		var ledByte byte
		if err := ioctl(int(f.Fd()), ioctlLedBit, unsafe.Pointer(&ledByte)); err == nil {
			return (ledByte & (1 << ledCaps)) != 0, (ledByte & (1 << ledNumLock)) != 0, true
		}
	}

	// 2. Fallback to sysfs
	return s.readSysfsState()
}

func (s *Service) probeInitialState() (caps, num, ok bool) {
	return s.probeCurrentState()
}

func (s *Service) readSysfsState() (caps, num, ok bool) {
	basePath := s.sysfsPath
	if basePath == "" {
		basePath = "/sys/class/leds"
	}
	found := false
	capsMatches, _ := filepath.Glob(filepath.Join(basePath, "*::capslock/brightness"))
	for _, p := range capsMatches {
		if data, err := os.ReadFile(p); err == nil {
			found = true
			if strings.TrimSpace(string(data)) == "1" {
				caps = true
				break
			}
		}
	}

	numMatches, _ := filepath.Glob(filepath.Join(basePath, "*::numlock/brightness"))
	for _, p := range numMatches {
		if data, err := os.ReadFile(p); err == nil {
			found = true
			if strings.TrimSpace(string(data)) == "1" {
				num = true
				break
			}
		}
	}

	return caps, num, found
}

func (s *Service) scanAndMonitorEvdev() {
	select {
	case <-s.quit:
		return
	default:
	}

	matches, err := filepath.Glob("/dev/input/event*")
	if err != nil {
		return
	}

	for _, devPath := range matches {
		select {
		case <-s.quit:
			return
		default:
		}

		s.mu.Lock()
		if s.devicePaths[devPath] {
			s.mu.Unlock()
			continue
		}
		s.devicePaths[devPath] = true
		s.mu.Unlock()

		f, err := os.Open(devPath)
		if err != nil {
			s.mu.Lock()
			delete(s.devicePaths, devPath)
			s.mu.Unlock()
			continue
		}

		var evBits uint32
		if err := ioctl(int(f.Fd()), ioctlEvBit0, unsafe.Pointer(&evBits)); err != nil {
			_ = f.Close()
			s.mu.Lock()
			delete(s.devicePaths, devPath)
			s.mu.Unlock()
			continue
		}

		hasKey := (evBits & (1 << evKeyType)) != 0
		if !hasKey {
			_ = f.Close()
			s.mu.Lock()
			delete(s.devicePaths, devPath)
			s.mu.Unlock()
			continue
		}

		fd := int(f.Fd())
		if err := unix.SetNonblock(fd, true); err != nil {
			_ = f.Close()
			s.mu.Lock()
			delete(s.devicePaths, devPath)
			s.mu.Unlock()
			continue
		}

		s.mu.Lock()
		select {
		case <-s.quit:
			s.mu.Unlock()
			_ = f.Close()
			return
		default:
		}
		s.devices[devPath] = f
		s.wg.Add(1)
		s.mu.Unlock()

		go s.monitorDevice(devPath, f, fd)
	}
}

func (s *Service) monitorDevice(devPath string, f *os.File, fd int) {
	defer func() {
		_ = f.Close()
		s.mu.Lock()
		delete(s.devices, devPath)
		delete(s.devicePaths, devPath)
		s.mu.Unlock()
		s.wg.Done()
	}()

	// Event struct sizing: 24 bytes on 64-bit, 16 bytes on 32-bit
	var timeVal syscall.Timeval
	eventSize := int(unsafe.Sizeof(timeVal)) + 2 + 2 + 4
	buf := make([]byte, eventSize*16)

	pollFds := []unix.PollFd{
		{Fd: int32(fd), Events: unix.POLLIN},
	}
	if s.stopFd >= 0 {
		pollFds = append(pollFds, unix.PollFd{Fd: int32(s.stopFd), Events: unix.POLLIN})
	}

	for {
		select {
		case <-s.quit:
			return
		default:
		}

		nEvents, err := unix.Poll(pollFds, -1)
		if err != nil {
			if err == unix.EINTR {
				continue
			}
			return
		}

		if nEvents == 0 {
			continue
		}

		// Check stop notification
		if len(pollFds) > 1 && (pollFds[1].Revents&unix.POLLIN) != 0 {
			return
		}

		if (pollFds[0].Revents & (unix.POLLERR | unix.POLLHUP | unix.POLLNVAL)) != 0 {
			return
		}

		if (pollFds[0].Revents & unix.POLLIN) == 0 {
			continue
		}

		n, err := unix.Read(fd, buf)
		if err != nil {
			if err == unix.EAGAIN || err == unix.EWOULDBLOCK || err == unix.EINTR {
				continue
			}
			return
		}

		for i := 0; i+eventSize <= n; i += eventSize {
			offset := i + int(unsafe.Sizeof(timeVal))
			evType := binary.LittleEndian.Uint16(buf[offset : offset+2])
			evCode := binary.LittleEndian.Uint16(buf[offset+2 : offset+4])
			evVal := int32(binary.LittleEndian.Uint32(buf[offset+4 : offset+8]))

			if evType == evKeyType && evVal == keyStatePress {
				switch evCode {
				case keyCapslock:
					if !s.claimToggle(evCode) {
						continue
					}
					// Immediate optimistic toggle for 0ms latency; Do NOT reconcile
					// with a delayed probe: with several LED-capable keyboards the
					// probe can read the wrong device's LED and flip the state back.
					s.mu.RLock()
					next := !s.capsLock
					s.mu.RUnlock()
					s.updateCapsLock(next)
				case keyNumlock:
					if !s.claimToggle(evCode) {
						continue
					}
					s.mu.RLock()
					next := !s.numLock
					s.mu.RUnlock()
					s.updateNumLock(next)
				}
			} else if evType == evLedType {
				switch evCode {
				case ledCaps:
					s.updateCapsLock(evVal != 0)
				case ledNumLock:
					s.updateNumLock(evVal != 0)
				}
			}
		}
	}
}

func (s *Service) watchHotplugAndSysfs() {
	defer s.wg.Done()

	inotifyFd, err := unix.InotifyInit1(unix.IN_CLOEXEC | unix.IN_NONBLOCK)
	if err != nil {
		logger.Warnf("Keyboard", "Failed to initialize inotify: %v", err)
		inotifyFd = -1
	} else {
		defer func() {
			_ = unix.Close(inotifyFd)
		}()
		// Watch /dev/input for hotplug
		_, _ = unix.InotifyAddWatch(inotifyFd, "/dev/input", unix.IN_CREATE|unix.IN_DELETE)
	}

	pollFds := []unix.PollFd{}
	if inotifyFd >= 0 {
		pollFds = append(pollFds, unix.PollFd{Fd: int32(inotifyFd), Events: unix.POLLIN})
	}
	if s.stopFd >= 0 {
		pollFds = append(pollFds, unix.PollFd{Fd: int32(s.stopFd), Events: unix.POLLIN})
	}

	buf := make([]byte, 4096)
	ticker := time.NewTicker(50 * time.Millisecond)
	defer ticker.Stop()

	for {
		select {
		case <-s.quit:
			return
		case <-ticker.C:
			// If no evdev devices are currently open (e.g. unprivileged user), poll sysfs fallback
			s.mu.RLock()
			hasDevices := len(s.devices) > 0
			s.mu.RUnlock()

			if !hasDevices {
				if caps, num, ok := s.readSysfsState(); ok {
					s.updateLocks(caps, num)
				}
			}
		default:
		}

		// Wait up to 50ms on inotify / stopFd
		nEvents, err := unix.Poll(pollFds, 50)
		if err != nil {
			if err == unix.EINTR {
				continue
			}
			return
		}

		if nEvents == 0 {
			continue
		}

		// Check stop notification
		if s.stopFd >= 0 {
			for _, p := range pollFds {
				if p.Fd == int32(s.stopFd) && (p.Revents&unix.POLLIN) != 0 {
					return
				}
			}
		}

		if inotifyFd >= 0 {
			for _, p := range pollFds {
				if p.Fd == int32(inotifyFd) && (p.Revents&unix.POLLIN) != 0 {
					n, err := unix.Read(inotifyFd, buf)
					if err == nil && n > 0 {
						s.scanAndMonitorEvdev()
						if caps, num, ok := s.readSysfsState(); ok {
							s.updateLocks(caps, num)
						}
					}
				}
			}
		}
	}
}
