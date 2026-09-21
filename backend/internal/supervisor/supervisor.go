package supervisor

import (
	"fmt"
	"os"
	"os/exec"
	"os/signal"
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

// FindMimalloc scans standard system library directories for libmimalloc.so.
func FindMimalloc() string {
	candidates := []string{
		"/usr/lib/libmimalloc.so",
		"/usr/lib64/libmimalloc.so",
		"/usr/lib/x86_64-linux-gnu/libmimalloc.so",
		"/usr/local/lib/libmimalloc.so",
		"/usr/local/lib64/libmimalloc.so",
	}

	for _, path := range candidates {
		if info, err := os.Stat(path); err == nil && !info.IsDir() {
			return path
		}
	}
	return ""
}

// Run executes the quickshell process with optimal environment flags and supervises its lifecycle.
func (s *Supervisor) Run() error {
	qsBin, err := exec.LookPath("quickshell")
	if err != nil {
		return fmt.Errorf("quickshell executable not found in PATH: %w", err)
	}

	cmd := exec.Command(qsBin, s.ShellArgs...)
	cmd.Stdin = os.Stdin
	cmd.Stdout = os.Stdout
	cmd.Stderr = os.Stderr

	// Inherit environment and optionally inject libmimalloc
	env := os.Environ()
	mimallocPath := FindMimalloc()
	if mimallocPath != "" {
		if s.Verbose {
			logger.Debugf("Supervisor", "Preloading mimalloc: %s", mimallocPath)
		}
		env = append(env, "LD_PRELOAD="+mimallocPath)
	} else if s.Verbose {
		logger.Debugf("Supervisor", "libmimalloc.so not found; running with default memory allocator")
	}

	cmd.Env = env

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
