package supervisor

import (
	"fmt"
	"os"
	"os/exec"
	"os/signal"
	"strings"
	"syscall"
	"time"

	"matus/internal/logger"
)

// Supervisor runs and manages the Quickshell child process.
type Supervisor struct {
	Verbose   bool
	ShellArgs []string
}

// New creates a new Supervisor instance.
func New(verbose bool, shellArgs []string) *Supervisor {
	return &Supervisor{
		Verbose:   verbose,
		ShellArgs: shellArgs,
	}
}

// return with a custom QT_LOGGING_RULES
func childEnvWithLoggingRule(base []string, rule string) []string {
	for i, entry := range base {
		if strings.HasPrefix(entry, "QT_LOGGING_RULES=") {
			base[i] = entry + ";" + rule
			return base
		}
	}
	return append(base, "QT_LOGGING_RULES="+rule)
}

// Common mimalloc shared library paths on Linux
var mimallocCandidates = []string{
	"/usr/lib/libmimalloc.so",
	"/usr/lib/libmimalloc.so.2",
	"/usr/lib64/libmimalloc.so",
	"/usr/local/lib/libmimalloc.so",
}

func detectMimalloc() string {
	for _, p := range mimallocCandidates {
		if _, err := os.Stat(p); err == nil {
			return p
		}
	}
	return ""
}

func childEnvWithPreload(base []string, lib string) []string {
	if lib == "" {
		return base
	}
	for i, entry := range base {
		if strings.HasPrefix(entry, "LD_PRELOAD=") {
			if !strings.Contains(entry, lib) {
				base[i] = entry + ":" + lib
			}
			return base
		}
	}
	return append(base, "LD_PRELOAD="+lib)
}

func childEnvWithDefault(base []string, key, defaultValue string) []string {
	prefix := key + "="
	for _, entry := range base {
		if strings.HasPrefix(entry, prefix) {
			return base
		}
	}
	return append(base, prefix+defaultValue)
}

// prepareChildEnv prepares the child environment with logging suppressions and memory allocator tuning.
func prepareChildEnv(base []string) []string {
	// ignore qt.qpa.wayland.textinput.warning messages to reduce log noise
	env := childEnvWithLoggingRule(base, "qt.qpa.wayland.textinput.warning=false")

	if mimalloc := detectMimalloc(); mimalloc != "" {
		logger.Infof("Supervisor", "Preloading mimalloc allocator: %s", mimalloc)
		env = childEnvWithPreload(env, mimalloc)
	} else {
		// Tune glibc malloc to aggressively trim free heap pages back to OS and cap thread arenas
		env = childEnvWithDefault(env, "MALLOC_TRIM_THRESHOLD_", "131072")
		env = childEnvWithDefault(env, "MALLOC_ARENA_MAX", "4")
	}

	return env
}

// Run executes the quickshell process with optimal environment flags and supervises its lifecycle.
func (s *Supervisor) Run() error {
	qsBin, err := exec.LookPath("qs")
	if err != nil {
		return fmt.Errorf("qs executable not found in PATH: %w", err)
	}

	cmd := exec.Command(qsBin, s.ShellArgs...)
	cmd.Stdin = os.Stdin
	cmd.Stdout = os.Stdout
	cmd.Stderr = os.Stderr

	cmd.Env = prepareChildEnv(os.Environ())

	if s.Verbose {
		logger.Debugf("Supervisor", "Starting Quickshell: %s %v", qsBin, s.ShellArgs)
	}

	if err := cmd.Start(); err != nil {
		return fmt.Errorf("failed to start quickshell: %w", err)
	}

	// Capture OS signals and forward to child process
	sigChan := make(chan os.Signal, 1)
	signal.Notify(sigChan, os.Interrupt, syscall.SIGTERM, syscall.SIGHUP)

	done := make(chan error, 1)
	go func() {
		done <- cmd.Wait()
	}()

	select {
	case sig := <-sigChan:
		logger.Infof("Supervisor", "Received signal %v, shutting down Quickshell...", sig)
		if cmd.Process != nil {
			_ = cmd.Process.Signal(sig)

			// Wait briefly for graceful exit, then force kill if necessary
			select {
			case err = <-done:
				return err
			case <-time.After(3 * time.Second):
				logger.Warnf("Supervisor", "Quickshell did not exit in time; killing process...")
				_ = cmd.Process.Kill()
				return <-done
			}
		}
	case err = <-done:
		if err != nil {
			logger.Errorf("Supervisor", "Quickshell exited with error: %v", err)
			return err
		}
		logger.Infof("Supervisor", "Quickshell exited cleanly")
	}

	return nil
}
