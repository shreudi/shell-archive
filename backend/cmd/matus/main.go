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
	fmt.Printf(`matus %s — Matushell Go Daemon & CLI

Usage:
  matus <command> [options] [args...]

Commands:
  run          Start daemon server and supervise Quickshell
  shell        Inspect or invoke Quickshell native IPC handlers
  wallpaper    Manage desktop wallpaper and previews
  theme        Manage color themes, modes, and Matugen schemes
  dnd          Control Do Not Disturb (enable/disable/toggle/status)
  gamemode     Control Game Mode (enable/disable/toggle/status)
  keepawake    Control Idle Inhibition (enable/disable/toggle/status)
  cava         Control Cava Visualiser (enable/disable/toggle/status)
  version      Print version
  help         Show help for matus or a specific command

Run 'matus <command> --help' for details on a specific command.
`, version)
}

func printRunHelp() {
	fmt.Print(`Usage:
  matus run [options] [-- qs-args...]

Start daemon socket server and supervise Quickshell.

Options:
  -d, --detach, --daemonize   Run daemon and Quickshell in the background (detached session)
  -v, --verbose, --debug      Enable verbose diagnostic logging
  -q, --quiet                 Quiet mode (log errors only)
      --log-times             Include microsecond timestamps in log output
  -s, --socket <path>         Custom Unix socket path (default: /tmp/matus.sock)
      --no-qs                 Run daemon server only without launching Quickshell
`)
}

func printShellHelp() {
	fmt.Print(`Usage:
  matus shell                         List registered IPC targets from running Quickshell
  matus shell <target> <method> [args]Invoke an IPC method directly

Available IPC Targets:
  • wallpaper   set <path>, current, enable, disable, toggle, preview <path>, stopPreview, status
  • theme       getMode, setMode <dark|light|smart>, toggle, getSchemeType, setSchemeType <t>, getSchemeTypes, recolor, status
  • gamemode    enable, disable, toggle, status, isEnabled
  • dnd         enable, disable, toggle, status, isEnabled
  • keepawake   enable, disable, toggle, status, isEnabled
  • cava        enable, disable, toggle, status, isEnabled
`)
}

func printWallpaperHelp() {
	fmt.Print(`Usage:
  matus wallpaper <command> [args...]

Commands:
  set <path>          Apply new wallpaper image and recolor shell (alias: apply)
  current             Print path of current active wallpaper (alias: get)
  toggle              Toggle wallpaper background rendering
  enable / disable    Enable or disable wallpaper background
  preview <path>      Start live in-memory wallpaper preview
  stop-preview        Cancel active wallpaper preview
  status              Print current wallpaper enabled state
`)
}

func printThemeHelp() {
	fmt.Print(`Usage:
  matus theme <command> [args...]

Commands:
  mode [dark|light|smart]  Get or set active theme mode
  toggle                   Toggle between dark and light themes
  scheme [type]            Get or set active Matugen scheme type
  schemes, list-schemes    List all supported Matugen scheme types
  recolor                  Trigger shell palette regeneration
  status                   Print current theme mode and scheme status
`)
}

func printToggleHelp(target string) {
	fmt.Printf(`Usage:
  matus %s <enable|disable|toggle|status>
`, target)
}

func isHelpFlag(arg string) bool {
	return arg == "-h" || arg == "--help" || arg == "help"
}

func main() {
	if len(os.Args) < 2 {
		printUsage()
		os.Exit(0)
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
		if len(os.Args) > 2 {
			dispatchHelp(os.Args[2])
		} else {
			printUsage()
		}
	default:
		fmt.Fprintf(os.Stderr, "Unknown command: %s\n\n", command)
		printUsage()
		os.Exit(1)
	}
}

func dispatchHelp(subcmd string) {
	switch subcmd {
	case "run":
		printRunHelp()
	case "shell", "ipc":
		printShellHelp()
	case "wallpaper", "wp":
		printWallpaperHelp()
	case "theme":
		printThemeHelp()
	case "dnd", "gamemode", "keepawake", "cava":
		printToggleHelp(subcmd)
	default:
		printUsage()
	}
}

func handleRun(args []string) {
	if len(args) > 0 && isHelpFlag(args[0]) {
		printRunHelp()
		return
	}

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
		} else if isHelpFlag(arg) {
			printRunHelp()
			return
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

func runQuickshellIpc(subcmd string, extraArgs ...string) ([]byte, error) {
	qsBin, err := exec.LookPath("quickshell")
	if err != nil {
		return nil, fmt.Errorf("quickshell binary not found in PATH: %w", err)
	}

	cmdArgs := append([]string{"-c", "matushell", "ipc", subcmd}, extraArgs...)
	cmd := exec.Command(qsBin, cmdArgs...)
	cmd.Stdin = os.Stdin

	out, err := cmd.CombinedOutput()
	if err != nil {
		outStr := string(out)
		if strings.Contains(outStr, "No running instances") {
			return nil, fmt.Errorf("quickshell is not currently running")
		}
		return nil, fmt.Errorf("%s", strings.TrimSpace(outStr))
	}
	return out, nil
}

func execIpcCall(target, method string, extraArgs ...string) error {
	callArgs := append([]string{target, method}, extraArgs...)
	out, err := runQuickshellIpc("call", callArgs...)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error: %v\n", err)
		return err
	}
	if len(out) > 0 {
		fmt.Print(string(out))
	}
	return nil
}

func handleShell(args []string) {
	if len(args) == 0 {
		out, err := runQuickshellIpc("show")
		if err != nil {
			fmt.Printf("Quickshell is not currently running.\n\n")
			printShellHelp()
			return
		}
		fmt.Print(string(out))
		return
	}

	if isHelpFlag(args[0]) {
		printShellHelp()
		return
	}

	if args[0] == "show" || args[0] == "list" {
		out, err := runQuickshellIpc("show")
		if err != nil {
			fmt.Fprintf(os.Stderr, "Error: %v\n", err)
			os.Exit(1)
		}
		fmt.Print(string(out))
		return
	}

	if len(args) < 2 {
		fmt.Fprintf(os.Stderr, "Usage: matus shell <target> <method> [args...]\nRun 'matus shell --help' for details.\n")
		os.Exit(1)
	}

	target := args[0]
	method := args[1]
	extraArgs := args[2:]

	if err := execIpcCall(target, method, extraArgs...); err != nil {
		os.Exit(1)
	}
}

func handleWallpaper(args []string) {
	if len(args) > 0 && isHelpFlag(args[0]) {
		printWallpaperHelp()
		return
	}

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
			fmt.Fprintf(os.Stderr, "Unknown wallpaper action: %s\nRun 'matus wallpaper --help' for usage.\n", sub)
			os.Exit(1)
		}
	}
}

func handleTheme(args []string) {
	if len(args) > 0 && isHelpFlag(args[0]) {
		printThemeHelp()
		return
	}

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
		fmt.Fprintf(os.Stderr, "Unknown theme action: %s\nRun 'matus theme --help' for usage.\n", sub)
		os.Exit(1)
	}
}

func handleToggleTarget(target string, args []string) {
	if len(args) > 0 && isHelpFlag(args[0]) {
		printToggleHelp(target)
		return
	}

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
