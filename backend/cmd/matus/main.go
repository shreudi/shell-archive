package main

import (
	"fmt"
	"log"
	"os"
	"os/exec"
	"os/signal"
	"syscall"
	"time"

	"matus/internal/cava"
	"matus/internal/clipboard"
	"matus/internal/display"
	"matus/internal/lyrics"
	"matus/internal/matugen"
	"matus/internal/metrics"
	"matus/internal/nightlight"
	"matus/internal/power"
	"matus/internal/recorder"
	"matus/internal/server"
	"matus/internal/supervisor"
	"matus/internal/weather"
)

const (
	version       = "0.1.0"
	defaultSocket = "/tmp/matus.sock"
)

func printUsage() {
	fmt.Printf(`matus %s — Matushell Go Backend Daemon & CLI

Usage:
  matus run [options] [-- qs-args...]    Start daemon server and supervise Quickshell
  matus shell <target> <method> [args]   Forward command to Quickshell native IPC
  matus version                          Print version
  matus help                             Show this help message

Options for 'run':
  -v, --verbose     Enable verbose logging
  -s, --socket      Custom Unix socket path (default: /tmp/matus.sock)
  --no-qs           Run daemon server only without launching Quickshell
`, version)
}

func main() {
	if len(os.Args) < 2 {
		printUsage()
		os.Exit(1)
	}

	command := os.Args[1]

	switch command {
	case "run":
		handleRun(os.Args[2:])
	case "clipnotify":
		clipboard.HandleClipNotify()
	case "shell":
		handleShell(os.Args[2:])
	case "version", "-v", "--version":
		fmt.Printf("matus %s\n", version)
	case "help", "-h", "--help":
		printUsage()
	default:
		fmt.Fprintf(os.Stderr, "Unknown command: %s\n\n", command)
		printUsage()
		os.Exit(1)
	}
}

func handleRun(args []string) {
	var verbose bool
	socketPath := defaultSocket
	var noQs bool
	var qsArgs []string

	// Parse matus-specific flags and forward all other arguments directly to quickshell
	for i := 0; i < len(args); i++ {
		arg := args[i]
		if arg == "--" {
			qsArgs = append(qsArgs, args[i+1:]...)
			break
		} else if arg == "-v" || arg == "--verbose" {
			verbose = true
		} else if arg == "--no-qs" {
			noQs = true
		} else if arg == "-s" || arg == "--socket" {
			if i+1 < len(args) {
				socketPath = args[i+1]
				i++
			}
		} else {
			qsArgs = append(qsArgs, arg)
		}
	}

	// If no explicit config or path flag is supplied, default to '-c matushell'
	hasExplicitTarget := false
	for _, arg := range qsArgs {
		if arg == "-c" || arg == "--config" || arg == "-p" || arg == "--path" || arg == "-d" || arg == "--dir" {
			hasExplicitTarget = true
			break
		}
	}
	if !hasExplicitTarget {
		qsArgs = append([]string{"-c", "matushell"}, qsArgs...)
	}

	if verbose {
		log.Printf("[Main] Initializing matus daemon %s (socket: %s, qs-args: %v)", version, socketPath, qsArgs)
	}

	// 1. Initialize and start Unix domain socket server
	srv := server.New(socketPath)
	if err := srv.Start(); err != nil {
		log.Fatalf("[Main] Failed to start socket server: %v", err)
	}
	defer func() {
		_ = srv.Close()
	}()

	// 2. Initialize and start background metric collectors
	metricsCollector := metrics.New(srv, 2000*time.Millisecond)
	metricsCollector.Start()
	defer metricsCollector.Stop()

	// 3. Initialize Matugen & Thumbnail service
	matugenService := matugen.New(srv)
	defer matugenService.Close()

	// 4. Initialize Weather & Lyrics network services
	weatherService := weather.New(srv)
	defer weatherService.Close()

	lyricsService := lyrics.New(srv)
	defer lyricsService.Close()

	// 5. Initialize Hardware & Process Supervision services
	displayService := display.New(srv)
	defer displayService.Close()

	powerService := power.New(srv)
	defer powerService.Close()

	nightlightService := nightlight.New(srv)
	defer nightlightService.Close()

	recorderService := recorder.New(srv)
	defer recorderService.Close()

	cavaService := cava.New(srv)
	defer cavaService.Close()

	clipboardService := clipboard.New(srv)
	defer clipboardService.Close()

	// 6. Setup graceful shutdown for daemon
	sigChan := make(chan os.Signal, 1)
	signal.Notify(sigChan, os.Interrupt, syscall.SIGTERM, syscall.SIGHUP)

	// 7. If --no-qs, block on signal; otherwise launch supervisor
	if noQs {
		log.Printf("[Main] Daemon running in standalone mode (PID %d)", os.Getpid())
		sig := <-sigChan
		log.Printf("[Main] Received signal %v, exiting...", sig)
		return
	}

	// Launch Quickshell supervisor
	sup := supervisor.New(verbose, qsArgs)
	if err := sup.Run(); err != nil {
		log.Printf("[Main] Supervisor finished with error: %v", err)
	}
}

func handleShell(args []string) {
	if len(args) < 2 {
		fmt.Fprintf(os.Stderr, "Usage: matus shell <target> <method> [args...]\n")
		os.Exit(1)
	}

	target := args[0]
	method := args[1]
	extraArgs := args[2:]

	qsBin, err := exec.LookPath("quickshell")
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error: quickshell binary not found in PATH: %v\n", err)
		os.Exit(1)
	}

	cmdArgs := append([]string{"-c", "matushell", "ipc", "call", target, method}, extraArgs...)
	cmd := exec.Command(qsBin, cmdArgs...)
	cmd.Stdin = os.Stdin
	cmd.Stdout = os.Stdout
	cmd.Stderr = os.Stderr

	if err := cmd.Run(); err != nil {
		if exitErr, ok := err.(*exec.ExitError); ok {
			os.Exit(exitErr.ExitCode())
		}
		fmt.Fprintf(os.Stderr, "Error executing quickshell ipc call: %v\n", err)
		os.Exit(1)
	}
}
