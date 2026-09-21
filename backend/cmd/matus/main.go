package main

import (
	"fmt"
	"os"
	"os/exec"
	"os/signal"
	"strings"
	"syscall"
	"time"

	"matus/internal/cava"
	"matus/internal/clipboard"
	"matus/internal/display"
	"matus/internal/logger"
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
  matus shell [target] [method] [args]   Inspect or call Quickshell native IPC handlers
  matus wallpaper <command> [args...]    Manage desktop wallpaper and previews
  matus theme <command> [args...]        Manage color themes, modes, and Matugen schemes
  matus dnd <command>                    Control Do Not Disturb (enable/disable/toggle/status)
  matus gamemode <command>               Control Game Mode (enable/disable/toggle/status)
  matus keepawake <command>              Control Idle Inhibition (enable/disable/toggle/status)
  matus cava <command>                   Control Cava Visualiser (enable/disable/toggle/status)
  matus version                          Print version
  matus help                             Show this help message

Options for 'run':
  -d, --detach, --daemonize   Run daemon and Quickshell in the background (detached session)
  -v, --verbose, --debug      Enable verbose / debug diagnostic logging
  -q, --quiet                 Quiet mode (log errors only)
      --log-times             Include microsecond timestamps in log output
  -s, --socket <path>         Custom Unix socket path (default: /tmp/matus.sock)
      --no-qs                 Run daemon server only without launching Quickshell

Shell & IPC Commands:
  matus shell                         Show all registered IPC targets and methods
  matus shell show [target]           Show detailed IPC signatures from running Quickshell
  matus shell <target> <method> [args]Call an IPC method directly

Wallpaper Commands:
  matus wallpaper set <path>          Apply new wallpaper image and recolor shell
  matus wallpaper current             Print path of current active wallpaper
  matus wallpaper toggle              Toggle wallpaper rendering on/off
  matus wallpaper preview <path>      Start live in-memory wallpaper preview
  matus wallpaper stop-preview        Cancel active wallpaper preview

Theme Commands:
  matus theme mode [dark|light|smart] Get or set active theme mode
  matus theme toggle                  Toggle between dark and light themes
  matus theme scheme [type]           Get or set active Matugen scheme type
  matus theme list-schemes            List all supported Matugen scheme types
  matus theme recolor                 Trigger full shell palette regeneration
  matus theme status                  Print current theme mode and scheme status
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
	case "shell", "ipc":
		handleShell(os.Args[2:])
	case "wallpaper", "wp":
		handleWallpaper(os.Args[2:])
	case "theme":
		handleTheme(os.Args[2:])
	case "dnd":
		handleToggleTarget("dnd", os.Args[2:])
	case "gamemode":
		handleToggleTarget("gamemode", os.Args[2:])
	case "keepawake":
		handleToggleTarget("keepawake", os.Args[2:])
	case "cava":
		handleToggleTarget("cava", os.Args[2:])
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
	var quiet bool
	var logTimes bool
	var detach bool
	var noQs bool
	socketPath := defaultSocket
	var qsArgs []string

	// Parse matus-specific flags and forward all other arguments directly to quickshell
	for i := 0; i < len(args); i++ {
		arg := args[i]
		if arg == "--" {
			qsArgs = append(qsArgs, args[i+1:]...)
			break
		} else if arg == "-v" || arg == "--verbose" || arg == "--debug" {
			verbose = true
		} else if arg == "-q" || arg == "--quiet" {
			quiet = true
		} else if arg == "--log-times" {
			logTimes = true
		} else if arg == "-d" || arg == "--detach" || arg == "--daemonize" {
			detach = true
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

	// 1. Handle background detachment (-d / --detach / --daemonize)
	if detach && os.Getenv("MATUS_DETACHED") != "1" {
		exe, err := os.Executable()
		if err != nil {
			exe = os.Args[0]
		}

		var childArgs []string
		for _, a := range os.Args[1:] {
			if a != "-d" && a != "--detach" && a != "--daemonize" {
				childArgs = append(childArgs, a)
			}
		}

		cmd := exec.Command(exe, childArgs...)
		cmd.Env = append(os.Environ(), "MATUS_DETACHED=1")
		cmd.Stdin = nil
		cmd.Stdout = nil
		cmd.Stderr = nil
		cmd.SysProcAttr = &syscall.SysProcAttr{
			Setsid: true,
		}

		if err := cmd.Start(); err != nil {
			fmt.Fprintf(os.Stderr, "Failed to detach matus daemon: %v\n", err)
			os.Exit(1)
		}

		fmt.Printf("matus daemon started in background (PID %d)\n", cmd.Process.Pid)
		os.Exit(0)
	}

	// 2. Configure logger level
	if quiet {
		logger.SetLevel(logger.LevelQuiet)
	} else if verbose {
		logger.SetLevel(logger.LevelDebug)
	} else {
		logger.SetLevel(logger.LevelInfo)
	}
	logger.SetLogTimes(logTimes)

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

	logger.Debugf("Main", "Initializing matus daemon %s (socket: %s, qs-args: %v)", version, socketPath, qsArgs)

	// 3. Initialize and start Unix domain socket server
	srv := server.New(socketPath)
	if err := srv.Start(); err != nil {
		logger.Errorf("Main", "Failed to start socket server: %v", err)
		os.Exit(1)
	}
	defer func() {
		_ = srv.Close()
	}()

	// 4. Initialize and start background metric collectors
	metricsCollector := metrics.New(srv, 2000*time.Millisecond)
	metricsCollector.Start()
	defer metricsCollector.Stop()

	// 5. Initialize Matugen & Thumbnail service
	matugenService := matugen.New(srv)
	defer matugenService.Close()

	// 6. Initialize Weather & Lyrics network services
	weatherService := weather.New(srv)
	defer weatherService.Close()

	lyricsService := lyrics.New(srv)
	defer lyricsService.Close()

	// 7. Initialize Hardware & Process Supervision services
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

	// 8. Setup graceful shutdown for daemon
	sigChan := make(chan os.Signal, 1)
	signal.Notify(sigChan, os.Interrupt, syscall.SIGTERM, syscall.SIGHUP)

	// 9. If --no-qs, block on signal; otherwise launch supervisor
	if noQs {
		logger.Infof("Main", "Daemon running in standalone mode (PID %d)", os.Getpid())
		sig := <-sigChan
		logger.Infof("Main", "Received signal %v, exiting...", sig)
		return
	}

	// Launch Quickshell supervisor
	sup := supervisor.New(verbose, qsArgs)
	if err := sup.Run(); err != nil {
		logger.Errorf("Main", "Supervisor finished with error: %v", err)
	}
}

func execIpcCall(target, method string, extraArgs ...string) error {
	qsBin, err := exec.LookPath("quickshell")
	if err != nil {
		return fmt.Errorf("quickshell binary not found in PATH: %w", err)
	}

	cmdArgs := append([]string{"-c", "matushell", "ipc", "call", target, method}, extraArgs...)
	cmd := exec.Command(qsBin, cmdArgs...)
	cmd.Stdin = os.Stdin
	cmd.Stdout = os.Stdout
	cmd.Stderr = os.Stderr

	return cmd.Run()
}

func handleShell(args []string) {
	if len(args) == 0 || args[0] == "show" || args[0] == "list" || args[0] == "help" {
		qsBin, err := exec.LookPath("quickshell")
		if err == nil {
			showArgs := []string{"-c", "matushell", "ipc", "show"}
			if len(args) > 1 && args[0] == "show" {
				showArgs = append(showArgs, args[1:]...)
			}
			cmd := exec.Command(qsBin, showArgs...)
			cmd.Stdin = os.Stdin
			cmd.Stdout = os.Stdout
			cmd.Stderr = os.Stderr
			if err := cmd.Run(); err == nil {
				return
			}
		}

		// Fallback static guide if Quickshell is not running
		fmt.Printf(`Matushell IPC Directory (target: matushell):

Available Targets & Methods:
  • wallpaper
      apply <path>        Set wallpaper image & trigger full recolor
      set <path>          Alias for apply
      current             Print active wallpaper path
      enable / disable    Enable or disable wallpaper background
      toggle              Toggle wallpaper background rendering
      preview <path>      Start live carousel preview
      stopPreview         Cancel live carousel preview
      status              Print current enabled status

  • theme
      getMode             Get active theme mode (dark / light)
      setMode <mode>      Set theme mode (dark, light, or smart)
      toggle              Toggle between dark and light themes
      getSchemeType       Get active Matugen scheme type
      setSchemeType <t>   Set active scheme type (e.g. scheme-expressive)
      getSchemeTypes      List all supported Matugen scheme types
      recolor             Trigger shell palette regeneration
      status              Print mode and scheme details

  • gamemode
      enable / disable    Enable or disable Game Mode overrides
      toggle / status     Toggle or inspect Game Mode

  • dnd
      enable / disable    Enable or disable Do Not Disturb
      toggle / status     Toggle or inspect DND state

  • keepawake
      enable / disable    Enable or disable display sleep inhibitor
      toggle / status     Toggle or inspect keep awake state

  • cava
      enable / disable    Enable or disable Cava visualiser
      toggle / status     Toggle or inspect Cava state

Usage:
  matus shell <target> <method> [args...]
  matus shell show [target]
`)
		return
	}

	if len(args) < 2 {
		fmt.Fprintf(os.Stderr, "Usage: matus shell <target> <method> [args...]\n")
		os.Exit(1)
	}

	target := args[0]
	method := args[1]
	extraArgs := args[2:]

	if err := execIpcCall(target, method, extraArgs...); err != nil {
		if exitErr, ok := err.(*exec.ExitError); ok {
			os.Exit(exitErr.ExitCode())
		}
		fmt.Fprintf(os.Stderr, "Error executing quickshell ipc call: %v\n", err)
		os.Exit(1)
	}
}

func handleWallpaper(args []string) {
	if len(args) == 0 {
		_ = execIpcCall("wallpaper", "current")
		return
	}

	sub := args[0]
	switch sub {
	case "set", "apply":
		if len(args) < 2 {
			fmt.Fprintf(os.Stderr, "Usage: matus wallpaper set <path-to-image>\n")
			os.Exit(1)
		}
		_ = execIpcCall("wallpaper", "apply", args[1])
	case "get", "current":
		_ = execIpcCall("wallpaper", "current")
	case "toggle":
		_ = execIpcCall("wallpaper", "toggle")
	case "enable":
		_ = execIpcCall("wallpaper", "enable")
	case "disable":
		_ = execIpcCall("wallpaper", "disable")
	case "preview":
		if len(args) < 2 {
			fmt.Fprintf(os.Stderr, "Usage: matus wallpaper preview <path-to-image>\n")
			os.Exit(1)
		}
		_ = execIpcCall("wallpaper", "preview", args[1])
	case "stop-preview", "stoppreview":
		_ = execIpcCall("wallpaper", "stopPreview")
	case "status":
		_ = execIpcCall("wallpaper", "status")
	default:
		// If argument looks like an image file path, default to set
		if strings.HasPrefix(sub, "/") || strings.HasPrefix(sub, "~") || strings.HasPrefix(sub, ".") {
			_ = execIpcCall("wallpaper", "apply", sub)
		} else {
			fmt.Fprintf(os.Stderr, "Unknown wallpaper action: %s\nUsage: matus wallpaper <set|current|toggle|enable|disable|preview|stop-preview>\n", sub)
			os.Exit(1)
		}
	}
}

func handleTheme(args []string) {
	if len(args) == 0 {
		_ = execIpcCall("theme", "status")
		return
	}

	sub := args[0]
	switch sub {
	case "mode":
		if len(args) >= 2 {
			_ = execIpcCall("theme", "setMode", args[1])
		} else {
			_ = execIpcCall("theme", "getMode")
		}
	case "toggle":
		_ = execIpcCall("theme", "toggle")
	case "scheme":
		if len(args) >= 2 {
			_ = execIpcCall("theme", "setSchemeType", args[1])
		} else {
			_ = execIpcCall("theme", "getSchemeType")
		}
	case "schemes", "list-schemes":
		_ = execIpcCall("theme", "getSchemeTypes")
	case "recolor":
		_ = execIpcCall("theme", "recolor")
	case "status":
		_ = execIpcCall("theme", "status")
	default:
		fmt.Fprintf(os.Stderr, "Unknown theme action: %s\nUsage: matus theme <mode|toggle|scheme|list-schemes|recolor|status>\n", sub)
		os.Exit(1)
	}
}

func handleToggleTarget(target string, args []string) {
	action := "status"
	if len(args) > 0 {
		action = args[0]
	}

	switch action {
	case "enable", "on", "1", "true":
		_ = execIpcCall(target, "enable")
	case "disable", "off", "0", "false":
		_ = execIpcCall(target, "disable")
	case "toggle":
		_ = execIpcCall(target, "toggle")
	case "status", "get":
		_ = execIpcCall(target, "status")
	default:
		fmt.Fprintf(os.Stderr, "Usage: matus %s <enable|disable|toggle|status>\n", target)
		os.Exit(1)
	}
}
