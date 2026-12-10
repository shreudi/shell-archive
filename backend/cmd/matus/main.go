package main

import (
	"bufio"
	"encoding/json"
	"errors"
	"fmt"
	"net"
	"os"
	"os/exec"
	"os/signal"
	"path/filepath"
	"slices"
	"strconv"
	"strings"
	"syscall"
	"time"

	"matus/internal/cava"
	"matus/internal/clipboard"
	"matus/internal/display"
	"matus/internal/hyprland"
	"matus/internal/keyboard"
	"matus/internal/logger"
	"matus/internal/lyrics"
	"matus/internal/matugen"
	"matus/internal/metrics"
	"matus/internal/mpris"
	"matus/internal/nightlight"
	"matus/internal/power"
	"matus/internal/recorder"
	"matus/internal/screenshot"
	"matus/internal/server"
	"matus/internal/skwd"
	"matus/internal/supervisor"
	"matus/internal/weather"
)

const (
	version = "0.1.0"
)

func defaultSocketPath() string {
	if runtimeDir := os.Getenv("XDG_RUNTIME_DIR"); runtimeDir != "" {
		return filepath.Join(runtimeDir, "matus.sock")
	}
	return filepath.Join(os.TempDir(), "matus.sock")
}

// qsTargetArgs returns the quickshell flags identifying the matushell shell
// instance: first matching the active daemon's -p/-c flags from /proc, then
// the current working directory's quickshell/shell.qml, then the installed
// config path, and finally -c matushell.
func qsTargetArgs() []string {
	if pid, running := isDaemonRunning(); running {
		if target := qsTargetFromPid(pid); len(target) == 2 {
			return target
		}
	}
	if cwd, err := os.Getwd(); err == nil {
		shellPath := filepath.Join(cwd, "quickshell", "shell.qml")
		if _, err := os.Stat(shellPath); err == nil {
			return []string{"-p", shellPath}
		}
	}
	if configDir, err := os.UserConfigDir(); err == nil {
		for _, name := range []string{"matushell", "Matushell"} {
			shellPath := filepath.Join(configDir, "quickshell", name, "quickshell", "shell.qml")
			if _, err := os.Stat(shellPath); err == nil {
				return []string{"-p", shellPath}
			}
		}
	}
	// Last resort to $HOME/.config/quickshell/matushell/quickshell/shell.qml
	if home, err := os.UserHomeDir(); err == nil {
		shellPath := filepath.Join(home, ".config", "quickshell", "matushell", "quickshell", "shell.qml")
		if _, err := os.Stat(shellPath); err == nil {
			return []string{"-p", shellPath}
		}
	}
	return []string{"-c", "matushell"}
}

func qsTargetFromPid(pid int) []string {
	data, err := os.ReadFile(fmt.Sprintf("/proc/%d/cmdline", pid))
	if err != nil {
		return nil
	}
	args := strings.Split(string(data), "\x00")
	for i := 0; i < len(args)-1; i++ {
		if (args[i] == "-p" || args[i] == "-c") && args[i+1] != "" {
			return []string{args[i], args[i+1]}
		}
	}
	return nil
}

func getCacheDir() string {
	home, err := os.UserHomeDir()
	if err != nil {
		home = os.Getenv("HOME")
	}
	cacheDir := filepath.Join(home, ".cache", "matushell")
	_ = os.MkdirAll(cacheDir, 0755)
	return cacheDir
}

func getLogPath() string {
	return filepath.Join(getCacheDir(), "matus.log")
}

func getPidPath() string {
	return filepath.Join(getCacheDir(), "matus.pid")
}

func isMatusProcess(pid int) bool {
	if pid <= 0 {
		return false
	}
	comm, err := os.ReadFile(fmt.Sprintf("/proc/%d/comm", pid))
	if err == nil {
		name := strings.TrimSpace(string(comm))
		if name == "matus" || name == "main" {
			return true
		}
	}
	if cmdline, err := os.ReadFile(fmt.Sprintf("/proc/%d/cmdline", pid)); err == nil {
		first := strings.Split(string(cmdline), "\x00")[0]
		if filepath.Base(first) == "matus" || strings.Contains(first, "matus") {
			return true
		}
	}
	return false
}

func isDaemonRunning() (int, bool) {
	pidPath := getPidPath()
	data, err := os.ReadFile(pidPath)
	if err != nil {
		return 0, false
	}
	pid := 0
	if _, err := fmt.Sscanf(strings.TrimSpace(string(data)), "%d", &pid); err != nil || pid <= 0 {
		return 0, false
	}
	proc, err := os.FindProcess(pid)
	if err != nil {
		return 0, false
	}
	if err := proc.Signal(syscall.Signal(0)); err == nil {
		if isMatusProcess(pid) {
			return pid, true
		}
	}
	return 0, false
}

func resolveWallpaperPath(path string) string {
	trimmed := strings.TrimSpace(path)
	if strings.HasPrefix(trimmed, "we:") {
		return trimmed
	}
	if strings.HasPrefix(trimmed, "~/") || trimmed == "~" {
		home, err := os.UserHomeDir()
		if err == nil {
			trimmed = filepath.Join(home, trimmed[1:])
		}
	}
	if abs, err := filepath.Abs(trimmed); err == nil {
		return abs
	}
	return trimmed
}

func depVersion(bin string, args ...string) string {
	out, err := exec.Command(bin, args...).Output()
	if err != nil {
		return bin + " not found"
	}
	f := strings.Fields(strings.SplitN(string(out), "\n", 2)[0])
	if len(f) < 2 {
		return strings.TrimSpace(string(out))
	}
	return f[0] + " " + f[1]
}

func printVersion() {
	fmt.Printf("matus %s\n", version)
	fmt.Println(depVersion("qs", "--version"))
	fmt.Println(depVersion("hyprctl", "version"))
	fmt.Println(depVersion("matugen", "--version"))
}

func printUsage() {
	fmt.Printf(`matus %s — Matushell Go Daemon & CLI

Usage:
  matus <command> [options] [args...]

Commands:
  run          Start daemon and supervise Quickshell
  kill         Stop daemon and Quickshell instances
  logs         View or follow daemon logs
  shell        Invoke Quickshell IPC handlers directly
  overview     Toggle or control the workspace overview
  wallpaper    Set, preview, or toggle the wallpaper
  theme        Theme mode, Matugen schemes, recolor
  dnd          Do Not Disturb
  gamemode     Game Mode
  keepawake    Idle Inhibition (keep awake)
  cava         Cava Audio Visualiser
  screenshot   Capture fullscreen or region screenshot
  record       Start, stop, pause, or inspect screen recording
  skwd         Skwd-walld wallpaper daemon status and control
  version      Print version
  help         Help for matus or a command

Toggle targets (dnd, gamemode, keepawake, cava):
  matus <target> <enable|disable|toggle|status>
`, version)
}

var helpMessages = map[string]string{
	"run": `Usage:
  matus run [options] [-- qs-args...]

Start daemon socket server and supervise Quickshell.

Options:
  -d, --detach, --daemonize   Run daemon and Quickshell in the background (detached session)
  -v, --verbose, --debug      Enable verbose diagnostic logging
  -q, --quiet                 Quiet mode (log errors only)
      --log-times             Include microsecond timestamps in log output
  -s, --socket <path>         Custom Unix socket path (default: $XDG_RUNTIME_DIR/matus.sock)
      --no-qs                 Run daemon server only without launching Quickshell
`,
	"logs": `Usage:
  matus logs [options]

View or stream matus daemon log output.

Options:
  -f, --follow        Stream new log lines continuously (tail -f)
  -n, --lines <num>   Number of recent log lines to display (default: 50)
  -o, --old           View logs from the previous daemon session (matus.log.old)
  -c, --clear         Truncate and clear the log file
  -p, --path          Print absolute path to the log file
`,
	"kill": `Usage:
  matus kill [options]

Stop running matus daemon and Quickshell processes.

Options:
  -f, --force         Send SIGKILL if process does not exit gracefully
`,
	"shell": `Usage:
  matus shell                              List registered IPC targets
  matus shell <target> <method> [args...]  Invoke an IPC method directly

Targets:
  wallpaper                        set <path>, current, random, preview <path>, stopPreview,
                                   toggle, enable, disable, status
  theme                            see 'matus theme --help'
  dnd, gamemode, keepawake, cava   enable, disable, toggle, status
`,
	"wallpaper": `Usage:
  matus wallpaper <command> [args...]

Commands:
  set <path>        Apply wallpaper and recolor shell (alias: apply)
  random            Apply a random wallpaper (folder + Wallpaper Engine)
  current           Print active wallpaper path (alias: get)
  preview <path>    Live in-memory preview, no apply
  stop-preview      Cancel active preview
  pause             Pause live wallpaper playback
  resume            Resume live wallpaper playback
  toggle-pause      Toggle live wallpaper pause state
  toggle            Toggle wallpaper rendering
  enable / disable  Enable or disable wallpaper background
  status            Print enabled state

An image path alone is a shortcut for set:
  matus wallpaper ~/Pictures/wall.png
`,
	"theme": `Usage:
  matus theme <command> [args...]

Commands:
  mode [dark|light|smart]   Get or set theme mode (bare 'dark'/'light'/'smart' also works)
  scheme [type]             Get or set Matugen scheme type ('scheme-' prefix optional)
  schemes                   List supported scheme types
  toggle                    Switch between dark and light
  recolor                   Regenerate the shell palette
  status                    Print current mode and scheme

Examples:
  matus theme dark               # shortcut for 'mode dark'
  matus theme scheme expressive  # 'scheme-expressive' also works
`,
	"screenshot": `Usage:
  matus screenshot [-r|--region]

Capture a screenshot. Uses the shell AreaPicker when Matushell is active,
or falls back to slurp + native Wayland screencopy when inactive.

Options:
  -r, --region    Select a region (AreaPicker when active, slurp when inactive)
`,
	"record": `Usage:
  matus record [-r|--region | stop | pause | status]

Control screen recording via gpu-screen-recorder. Uses the shell AreaPicker
when Matushell is active, or falls back to slurp + detached gpu-screen-recorder
with settings from config.json when inactive.

Commands & Options:
  (no args)       Toggle fullscreen recording on the focused monitor
  -r, --region    Select a region to record (or stop if already recording)
  stop            Stop active recording
  pause           Toggle pause on active recording
  status          Print current recording status
`,
	"skwd": `Usage:
  matus skwd [command] [args...]

Control and inspect the skwd-walld wallpaper daemon via the matus daemon.

Commands:
  status                   Query walld supervision, socket connection, and output status
  pause                    Pause animated wallpaper playback on all outputs
  resume                   Resume animated wallpaper playback on all outputs
  apply <path> [-o OUT]    Apply wallpaper (still/GIF/video) to an output (default: all)
  stop                     Unload skwd-walld entirely (frees renderer VRAM; respawns suppressed)
  start                    Respawn skwd-walld after a stop (reconciliation re-applies the wallpaper)
`,
}

func printHelp(topic string) {
	switch topic {
	case "wp":
		topic = "wallpaper"
	case "log":
		topic = "logs"
	case "stop":
		topic = "kill"
	case "ipc":
		topic = "shell"
	case "dnd", "gamemode", "keepawake", "cava":
		fmt.Printf("Usage:\n  matus %s <enable|disable|toggle|status>\n", topic)
		return
	}
	if msg, ok := helpMessages[topic]; ok {
		fmt.Print(msg)
	} else {
		printUsage()
	}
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
	case "kill", "stop":
		handleKill(os.Args[2:])
	case "logs", "log":
		handleLogs(os.Args[2:])
	case "clipnotify":
		clipboard.HandleClipNotify()
	case "shell", "ipc":
		handleShell(os.Args[2:])
	case "overview":
		handleOverview(os.Args[2:])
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
	case "screenshot":
		handleScreenshot(os.Args[2:])
	case "record":
		handleRecord(os.Args[2:])
	case "skwd":
		handleSkwd(os.Args[2:])
	case "version", "-v", "--version":
		printVersion()
	case "help", "-h", "--help":
		if len(os.Args) > 2 {
			printHelp(os.Args[2])
		} else {
			printUsage()
		}
	default:
		fmt.Fprintf(os.Stderr, "Unknown command: %s\n\n", command)
		printUsage()
		os.Exit(1)
	}
}

func handleRun(args []string) {
	if len(args) > 0 && isHelpFlag(args[0]) {
		printHelp("run")
		return
	}

	if pid, running := isDaemonRunning(); running && pid != os.Getpid() {
		fmt.Fprintf(os.Stderr, "matus daemon is already running (PID %d)\n", pid)
		os.Exit(1)
	}

	var verbose bool
	var quiet bool
	var logTimes bool
	var detach bool
	var noQs bool
	socketPath := defaultSocketPath()
	var qsArgs []string

	// Parse matus-specific flags and forward all other arguments directly to quickshell
	for i := 0; i < len(args); i++ {
		arg := args[i]
		if arg == "--" {
			qsArgs = append(qsArgs, args[i+1:]...)
			break
		} else if isHelpFlag(arg) {
			printHelp("run")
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

	logPath := getLogPath()

	// Handle background detachment (-d / --detach / --daemonize)
	if detach && os.Getenv("MATUS_DETACHED") != "1" {
		exe, err := os.Executable()
		if err != nil {
			exe = os.Args[0]
		}

		// Keep child args clean: remove -d/--detach/--daemonize from daemon flags only,
		// while preserving pass-through arguments after --
		var childArgs []string
		afterDoubleDash := false
		for _, a := range os.Args[1:] {
			if afterDoubleDash {
				childArgs = append(childArgs, a)
			} else if a == "--" {
				afterDoubleDash = true
				childArgs = append(childArgs, a)
			} else if a != "-d" && a != "--detach" && a != "--daemonize" {
				childArgs = append(childArgs, a)
			}
		}

		// Rotate previous log file so current session starts clean while preserving history
		if info, err := os.Stat(logPath); err == nil && info.Size() > 0 {
			_ = os.Rename(logPath, logPath+".old")
		}

		logFile, err := os.OpenFile(logPath, os.O_CREATE|os.O_WRONLY|os.O_TRUNC, 0644)
		if err != nil {
			fmt.Fprintf(os.Stderr, "Failed to open log file %s: %v\n", logPath, err)
			os.Exit(1)
		}

		cmd := exec.Command(exe, childArgs...)
		cmd.Env = append(os.Environ(), "MATUS_DETACHED=1")
		cmd.Stdout = logFile
		cmd.Stderr = logFile
		cmd.SysProcAttr = &syscall.SysProcAttr{
			Setsid: true,
		}

		if err := cmd.Start(); err != nil {
			fmt.Fprintf(os.Stderr, "Failed to detach matus daemon: %v\n", err)
			os.Exit(1)
		}

		_ = os.WriteFile(getPidPath(), []byte(strconv.Itoa(cmd.Process.Pid)), 0644)
		fmt.Printf("matus daemon started in background (PID %d)\nLogs: %s\n", cmd.Process.Pid, logPath)
		os.Exit(0)
	}

	// Configure logger level and destination
	if os.Getenv("MATUS_DETACHED") == "1" {
		if logFile, err := os.OpenFile(logPath, os.O_CREATE|os.O_WRONLY|os.O_APPEND, 0644); err == nil {
			logger.SetOutput(logFile)
		}
	}

	if quiet {
		logger.SetLevel(logger.LevelQuiet)
	} else if verbose {
		logger.SetLevel(logger.LevelDebug)
	} else {
		logger.SetLevel(logger.LevelInfo)
	}
	logger.SetLogTimes(logTimes)

	// Save PID file
	_ = os.WriteFile(getPidPath(), []byte(strconv.Itoa(os.Getpid())), 0644)
	defer func() {
		_ = os.Remove(getPidPath())
	}()

	// If no explicit config or path flag is supplied, default to the entry shell.qml
	hasExplicitTarget := false
	for _, arg := range qsArgs {
		if arg == "-c" || arg == "--config" || arg == "-p" || arg == "--path" {
			hasExplicitTarget = true
			break
		}
	}
	if !hasExplicitTarget {
		qsArgs = append(qsTargetArgs(), qsArgs...)
	}

	logger.Debugf("Main", "Initializing matus daemon %s (socket: %s, qs-args: %v)", version, socketPath, qsArgs)

	// Initialise and start Unix domain socket server
	srv := server.New(socketPath)
	if err := srv.Start(); err != nil {
		logger.Errorf("Main", "Failed to start socket server: %v", err)
		os.Exit(1)
	}
	defer func() {
		_ = srv.Close()
	}()

	// Initialise services
	metricsCollector := metrics.New(srv, 2000*time.Millisecond)
	metricsCollector.Start()
	defer metricsCollector.Stop()

	matugenService := matugen.New(srv)
	defer matugenService.Close()

	weatherService := weather.New(srv)
	defer weatherService.Close()

	lyricsService := lyrics.New(srv)
	defer lyricsService.Close()

	mprisService := mpris.New(srv)
	defer mprisService.Close()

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

	keyboardService := keyboard.New(srv)
	defer keyboardService.Close()

	screenshotService := screenshot.New(srv)
	defer screenshotService.Close()

	skwdService := skwd.New(srv)
	defer skwdService.Close()

	hyprlandService := hyprland.New(srv)
	defer hyprlandService.Close()

	// Setup graceful shutdown for daemon
	sigChan := make(chan os.Signal, 1)
	signal.Notify(sigChan, os.Interrupt, syscall.SIGTERM, syscall.SIGHUP)

	// If --no-qs, block on signal, otherwise launch supervisor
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

func handleLogs(args []string) {
	if len(args) > 0 && isHelpFlag(args[0]) {
		printHelp("logs")
		return
	}

	logPath := getLogPath()
	var follow bool
	var clear bool
	var showPath bool
	var showOld bool
	linesCount := 50

	for i := 0; i < len(args); i++ {
		arg := args[i]
		switch arg {
		case "-f", "--follow":
			follow = true
		case "-c", "--clear":
			clear = true
		case "-o", "--old":
			showOld = true
		case "-p", "--path":
			showPath = true
		case "-n", "--lines":
			if i+1 < len(args) {
				if n, err := strconv.Atoi(args[i+1]); err == nil && n > 0 {
					linesCount = n
					i++
				}
			}
		}
	}

	if showOld {
		logPath = logPath + ".old"
	}

	if showPath {
		fmt.Println(logPath)
		return
	}

	if clear {
		if err := os.Truncate(getLogPath(), 0); err != nil && !os.IsNotExist(err) {
			fmt.Fprintf(os.Stderr, "Error clearing log file: %v\n", err)
			os.Exit(1)
		}
		_ = os.Remove(getLogPath() + ".old")
		fmt.Println("matus log files cleared")
		return
	}

	if _, err := os.Stat(logPath); os.IsNotExist(err) {
		if showOld {
			fmt.Fprintf(os.Stderr, "No previous session log file found at %s\n", logPath)
		} else {
			fmt.Fprintf(os.Stderr, "No log file found at %s\n", logPath)
		}
		return
	}

	if follow {
		if tailBin, err := exec.LookPath("tail"); err == nil {
			cmd := exec.Command(tailBin, "-n", strconv.Itoa(linesCount), "-f", logPath)
			cmd.Stdout = os.Stdout
			cmd.Stderr = os.Stderr
			cmd.Stdin = os.Stdin
			_ = cmd.Run()
			return
		}

		file, err := os.Open(logPath)
		if err != nil {
			fmt.Fprintf(os.Stderr, "Error opening log file: %v\n", err)
			return
		}
		defer file.Close()

		scanner := bufio.NewScanner(file)
		for scanner.Scan() {
			fmt.Println(scanner.Text())
		}
		for {
			for scanner.Scan() {
				fmt.Println(scanner.Text())
			}
			time.Sleep(200 * time.Millisecond)
		}
	} else {
		data, err := os.ReadFile(logPath)
		if err != nil {
			fmt.Fprintf(os.Stderr, "Error reading log file: %v\n", err)
			return
		}
		trimmed := strings.TrimRight(string(data), "\n")
		if len(trimmed) == 0 {
			fmt.Println("(log file is empty)")
			return
		}
		allLines := strings.Split(trimmed, "\n")
		start := 0
		if len(allLines) > linesCount {
			start = len(allLines) - linesCount
		}
		for _, l := range allLines[start:] {
			fmt.Println(l)
		}
	}
}

func handleKill(args []string) {
	if len(args) > 0 && isHelpFlag(args[0]) {
		printHelp("kill")
		return
	}

	var force bool
	for _, a := range args {
		if a == "-f" || a == "--force" {
			force = true
		}
	}

	pidPath := getPidPath()
	socketPath := defaultSocketPath()

	pidData, err := os.ReadFile(pidPath)
	pid := 0
	if err == nil {
		_, _ = fmt.Sscanf(strings.TrimSpace(string(pidData)), "%d", &pid)
	}

	killedDaemon := false
	if pid > 0 {
		proc, err := os.FindProcess(pid)
		if err == nil && isMatusProcess(pid) {
			if err := proc.Signal(syscall.Signal(0)); err == nil {
				sig := syscall.SIGTERM
				if force {
					sig = syscall.SIGKILL
				}
				_ = proc.Signal(sig)

				for i := 0; i < 25; i++ {
					time.Sleep(100 * time.Millisecond)
					if err := proc.Signal(syscall.Signal(0)); err != nil {
						killedDaemon = true
						break
					}
				}

				if !killedDaemon && force {
					_ = proc.Signal(syscall.SIGKILL)
					killedDaemon = true
				}
			}
		}
	}

	// Also kill running quickshell instance if any
	qsBin, errQs := exec.LookPath("qs")
	if errQs == nil {
		_ = exec.Command(qsBin, append(qsTargetArgs(), "kill")...).Run()
	}

	// Clean up stale pid and socket
	_ = os.Remove(pidPath)
	_ = os.Remove(socketPath)

	if killedDaemon {
		fmt.Printf("matus daemon (PID %d) stopped\n", pid)
	} else if pid > 0 {
		fmt.Printf("matus daemon (PID %d) was not running; cleaned up stale state\n", pid)
	} else {
		fmt.Println("matus is not running")
	}
}

func runQuickshellIpc(subcmd string, extraArgs ...string) ([]byte, error) {
	qsBin, err := exec.LookPath("qs")
	if err != nil {
		return nil, fmt.Errorf("qs binary not found in PATH: %w", err)
	}

	cmdArgs := append(qsTargetArgs(), "ipc", subcmd)
	cmdArgs = append(cmdArgs, extraArgs...)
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

	trimmed := strings.TrimSpace(string(out))
	if strings.HasPrefix(trimmed, "error:") || strings.Contains(trimmed, "Function not found") || strings.Contains(trimmed, "Target not found") {
		return nil, fmt.Errorf("%s", trimmed)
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
			printHelp("shell")
			return
		}
		fmt.Print(string(out))
		return
	}

	if isHelpFlag(args[0]) {
		printHelp("shell")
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

func handleOverview(args []string) {
	action := "toggle"
	if len(args) > 0 {
		action = args[0]
	}

	switch action {
	case "toggle", "open", "close":
		if err := execIpcCall("overview", action); err != nil {
			os.Exit(1)
		}
	case "help", "-h", "--help":
		fmt.Println("Usage: matus overview [toggle|open|close]")
	default:
		fmt.Fprintf(os.Stderr, "Unknown overview action: %s\nRun 'matus overview --help' for usage.\n", action)
		os.Exit(1)
	}
}

func handleWallpaper(args []string) {
	if len(args) > 0 && isHelpFlag(args[0]) {
		printHelp("wallpaper")
		return
	}

	if len(args) == 0 {
		if err := execIpcCall("wallpaper", "current"); err != nil {
			os.Exit(1)
		}
		return
	}

	sub := args[0]
	switch sub {
	case "set", "apply":
		if len(args) < 2 {
			fmt.Fprintf(os.Stderr, "Usage: matus wallpaper set <path-to-image>\n")
			os.Exit(1)
		}
		target := resolveWallpaperPath(args[1])
		if err := execIpcCall("wallpaper", "apply", target); err != nil {
			os.Exit(1)
		}
	case "random":
		if err := execIpcCall("wallpaper", "random"); err != nil {
			os.Exit(1)
		}
	case "get", "current":
		if err := execIpcCall("wallpaper", "current"); err != nil {
			os.Exit(1)
		}
	case "toggle":
		if err := execIpcCall("wallpaper", "toggle"); err != nil {
			os.Exit(1)
		}
	case "enable":
		if err := execIpcCall("wallpaper", "enable"); err != nil {
			os.Exit(1)
		}
	case "disable":
		if err := execIpcCall("wallpaper", "disable"); err != nil {
			os.Exit(1)
		}
	case "preview":
		if len(args) < 2 {
			fmt.Fprintf(os.Stderr, "Usage: matus wallpaper preview <path-to-image>\n")
			os.Exit(1)
		}
		target := resolveWallpaperPath(args[1])
		if err := execIpcCall("wallpaper", "preview", target); err != nil {
			os.Exit(1)
		}
	case "stop-preview", "stoppreview":
		if err := execIpcCall("wallpaper", "stopPreview"); err != nil {
			os.Exit(1)
		}
	case "pause":
		if err := execIpcCall("wallpaper", "pause"); err != nil {
			os.Exit(1)
		}
	case "resume":
		if err := execIpcCall("wallpaper", "resume"); err != nil {
			os.Exit(1)
		}
	case "toggle-pause", "togglepause":
		if err := execIpcCall("wallpaper", "togglePause"); err != nil {
			os.Exit(1)
		}
	case "status":
		if err := execIpcCall("wallpaper", "status"); err != nil {
			os.Exit(1)
		}
	default:
		target := resolveWallpaperPath(sub)
		if _, err := os.Stat(target); err == nil || strings.HasPrefix(sub, "/") || strings.HasPrefix(sub, "~") || strings.HasPrefix(sub, ".") || strings.HasPrefix(sub, "we:") {
			if err := execIpcCall("wallpaper", "apply", target); err != nil {
				os.Exit(1)
			}
		} else {
			fmt.Fprintf(os.Stderr, "Unknown wallpaper action: %s\nRun 'matus wallpaper --help' for usage.\n", sub)
			os.Exit(1)
		}
	}
}

func handleTheme(args []string) {
	if len(args) > 0 && isHelpFlag(args[0]) {
		printHelp("theme")
		return
	}

	if len(args) == 0 {
		if err := execIpcCall("theme", "status"); err != nil {
			os.Exit(1)
		}
		return
	}

	sub := strings.ToLower(args[0])
	switch sub {
	case "dark", "light", "smart":
		if err := execIpcCall("theme", "setMode", sub); err != nil {
			os.Exit(1)
		}
	case "mode", "set-mode", "setmode", "set_mode":
		var err error
		if len(args) >= 2 {
			err = execIpcCall("theme", "setMode", args[1])
		} else {
			err = execIpcCall("theme", "getMode")
		}
		if err != nil {
			os.Exit(1)
		}
	case "get-mode", "getmode":
		if err := execIpcCall("theme", "getMode"); err != nil {
			os.Exit(1)
		}
	case "toggle":
		if err := execIpcCall("theme", "toggle"); err != nil {
			os.Exit(1)
		}
	case "scheme", "set-scheme", "setscheme", "set_scheme":
		var err error
		if len(args) >= 2 {
			err = execIpcCall("theme", "setSchemeType", args[1])
		} else {
			err = execIpcCall("theme", "getSchemeType")
		}
		if err != nil {
			os.Exit(1)
		}
	case "get-scheme", "getscheme":
		if err := execIpcCall("theme", "getSchemeType"); err != nil {
			os.Exit(1)
		}
	case "schemes", "list-schemes", "listschemes", "get-schemes", "getschemes":
		if err := execIpcCall("theme", "getSchemeTypes"); err != nil {
			os.Exit(1)
		}
	case "recolor", "generate":
		if err := execIpcCall("theme", "recolor"); err != nil {
			os.Exit(1)
		}
	case "status", "info":
		if err := execIpcCall("theme", "status"); err != nil {
			os.Exit(1)
		}
	default:
		// Check if the argument is a known scheme type directly (e.g. matus theme expressive / matus theme scheme-expressive / matus theme smart)
		cleanScheme := sub
		if !strings.HasPrefix(cleanScheme, "scheme-") {
			cleanScheme = "scheme-" + cleanScheme
		}
		if slices.Contains(matugen.SchemeTypes, cleanScheme) {
			if err := execIpcCall("theme", "setSchemeType", sub); err != nil {
				os.Exit(1)
			}
			return
		}
		fmt.Fprintf(os.Stderr, "Unknown theme action: %s\nRun 'matus theme --help' for usage.\n", args[0])
		os.Exit(1)
	}
}

func handleToggleTarget(target string, args []string) {
	if len(args) > 0 && isHelpFlag(args[0]) {
		printHelp(target)
		return
	}

	action := "status"
	if len(args) > 0 {
		action = args[0]
	}

	var err error
	switch action {
	case "enable", "on", "1", "true":
		err = execIpcCall(target, "enable")
	case "disable", "off", "0", "false":
		err = execIpcCall(target, "disable")
	case "toggle":
		err = execIpcCall(target, "toggle")
	case "status", "get":
		err = execIpcCall(target, "status")
	default:
		fmt.Fprintf(os.Stderr, "Usage: matus %s <enable|disable|toggle|status>\n", target)
		os.Exit(1)
	}
	if err != nil {
		os.Exit(1)
	}
}

func sendDaemonAction(action string, params map[string]any) ([]byte, error) {
	return sendDaemonActionTimeout(action, params, 5*time.Second)
}

// sendDaemonActionTimeout is sendDaemonAction with an explicit reply deadline.
// skwd_apply waits out walld's cold boot (spawn + waitConnected plus the
// wall.apply call), so its reply can legitimately exceed the default 5s —
// a too-short deadline would print an error while the apply still succeeds.
func sendDaemonActionTimeout(action string, params map[string]any, timeout time.Duration) ([]byte, error) {
	sockPath := defaultSocketPath()
	conn, err := net.Dial("unix", sockPath)
	if err != nil {
		return nil, fmt.Errorf("daemon is not running (%w)", err)
	}
	defer func() { _ = conn.Close() }()

	payload := map[string]any{"action": action}
	for k, v := range params {
		payload[k] = v
	}
	data, err := json.Marshal(payload)
	if err != nil {
		return nil, err
	}
	data = append(data, '\n')
	_ = conn.SetDeadline(time.Now().Add(timeout))
	if _, err := conn.Write(data); err != nil {
		return nil, err
	}
	reader := bufio.NewReader(conn)
	for {
		line, err := reader.ReadBytes('\n')
		if err != nil {
			return nil, err
		}
		var msg struct {
			Type string `json:"type"`
		}
		if err := json.Unmarshal(line, &msg); err == nil && msg.Type != "" {
			if msg.Type == action || msg.Type == action+"_reply" || strings.HasPrefix(msg.Type, action) {
				return line, nil
			}
			// Skip unsolicited broadcast frames (e.g. cava, metrics, etc.)
			continue
		}
		return line, nil
	}
}

func handleSkwd(args []string) {
	if len(args) > 0 && isHelpFlag(args[0]) {
		printHelp("skwd")
		return
	}

	action := "status"
	if len(args) > 0 {
		action = args[0]
	}

	switch action {
	case "status":
		resp, err := sendDaemonAction("skwd_status", nil)
		if err != nil {
			fmt.Fprintf(os.Stderr, "Error: %v\n", err)
			os.Exit(1)
		}
		var msg server.OutgoingMessage
		_ = json.Unmarshal(resp, &msg)
		pretty, _ := json.MarshalIndent(msg.Data, "", "  ")
		fmt.Println(string(pretty))

	case "pause":
		resp, err := sendDaemonAction("skwd_set_paused", map[string]any{"paused": true})
		if err != nil {
			fmt.Fprintf(os.Stderr, "Error: %v\n", err)
			os.Exit(1)
		}
		fmt.Printf("skwd-walld paused: %s\n", strings.TrimSpace(string(resp)))

	case "resume":
		resp, err := sendDaemonAction("skwd_set_paused", map[string]any{"paused": false})
		if err != nil {
			fmt.Fprintf(os.Stderr, "Error: %v\n", err)
			os.Exit(1)
		}
		fmt.Printf("skwd-walld resumed: %s\n", strings.TrimSpace(string(resp)))

	case "apply":
		if len(args) < 2 {
			fmt.Fprintf(os.Stderr, "Usage: matus skwd apply <path> [-o <output>]\n")
			os.Exit(1)
		}
		path := resolveWallpaperPath(args[1])
		output := "*"
		for i := 2; i < len(args); i++ {
			if (args[i] == "-o" || args[i] == "--output") && i+1 < len(args) {
				output = args[i+1]
				i++
			}
		}
		resp, err := sendDaemonActionTimeout("skwd_apply", map[string]any{
			"path":   path,
			"output": output,
		}, 15*time.Second)
		if err != nil {
			fmt.Fprintf(os.Stderr, "Error: %v\n", err)
			os.Exit(1)
		}
		fmt.Printf("skwd apply: %s\n", strings.TrimSpace(string(resp)))

	case "stop":
		// Full unload (skwd_shutdown): walld and its renderers are killed and
		// respawns suppressed — unlike the playback pause/resume verbs above,
		// this frees the renderer's VRAM until 'matus skwd start'.
		resp, err := sendDaemonAction("skwd_shutdown", nil)
		if err != nil {
			fmt.Fprintf(os.Stderr, "Error: %v\n", err)
			os.Exit(1)
		}
		fmt.Printf("skwd-walld unloaded (VRAM reclaimed): %s\n", strings.TrimSpace(string(resp)))

	case "start":
		resp, err := sendDaemonAction("skwd_resume", nil)
		if err != nil {
			fmt.Fprintf(os.Stderr, "Error: %v\n", err)
			os.Exit(1)
		}
		fmt.Printf("skwd-walld respawned: %s\n", strings.TrimSpace(string(resp)))

	default:
		fmt.Fprintf(os.Stderr, "Unknown skwd action: %s\nRun 'matus skwd --help' for usage.\n", action)
		os.Exit(1)
	}
}

func handleScreenshot(args []string) {
	region := false
	for _, arg := range args {
		switch {
		case isHelpFlag(arg):
			printHelp("screenshot")
			return
		case arg == "-r" || arg == "--region":
			region = true
		default:
			fmt.Fprintf(os.Stderr, "Unknown screenshot option: %s\nRun 'matus screenshot --help' for usage.\n", arg)
			os.Exit(1)
		}
	}

	method := "fullscreen"
	if region {
		method = "region"
	}
	if _, err := runQuickshellIpc("call", "screenshot", method); err == nil {
		return
	}

	// Shell is inactive: capture directly via wlr_screencopy (+ slurp for -r).
	var (
		data *screenshot.SnipDoneData
		err  error
	)
	if region {
		x, y, w, h, sErr := screenshot.RunSlurp()
		if sErr != nil {
			if errors.Is(sErr, screenshot.ErrCancelled) {
				return
			}
			fmt.Fprintf(os.Stderr, "Error: %v\n", sErr)
			os.Exit(1)
		}
		data, err = screenshot.CaptureRegionStandalone(x, y, w, h, "")
	} else {
		data, err = screenshot.CaptureFullscreenStandalone("")
	}
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error: %v\n", err)
		os.Exit(1)
	}

	fmt.Println(data.Path)
	if swappyBin, err := exec.LookPath("swappy"); err == nil {
		_ = screenshot.EnsureSwappyConfig("")
		cmd := exec.Command(swappyBin, "-f", data.Path)
		cmd.SysProcAttr = &syscall.SysProcAttr{Setsid: true}
		_ = cmd.Start()
	} else {
		_ = exec.Command("notify-send", "-a", "ScreenSnip", "-i", "file://"+data.Path, "-t", "5000", "Screenshot ready", data.Path).Start()
	}
}

func handleRecord(args []string) {
	region := false
	action := ""
	for _, arg := range args {
		switch {
		case isHelpFlag(arg):
			printHelp("record")
			return
		case arg == "-r" || arg == "--region":
			region = true
		case arg == "stop" || arg == "pause" || arg == "status":
			action = arg
		default:
			fmt.Fprintf(os.Stderr, "Unknown record argument: %s\nRun 'matus record --help' for usage.\n", arg)
			os.Exit(1)
		}
	}

	if action != "" {
		if out, err := runQuickshellIpc("call", "record", action); err == nil {
			if len(out) > 0 {
				fmt.Print(string(out))
			}
			return
		}
		switch action {
		case "stop":
			stopped, err := recorder.StopRunning()
			if err != nil {
				fmt.Fprintf(os.Stderr, "Error stopping recording: %v\n", err)
				os.Exit(1)
			}
			if stopped {
				fmt.Println("stopped")
			} else {
				fmt.Println("idle")
			}
		case "pause":
			toggled, err := recorder.TogglePauseRunning()
			if err != nil {
				fmt.Fprintf(os.Stderr, "Error toggling pause: %v\n", err)
				os.Exit(1)
			}
			if toggled {
				fmt.Println("toggled")
			} else {
				fmt.Println("idle")
			}
		case "status":
			pid, started, outPath := recorder.FindRunning()
			if pid == 0 {
				fmt.Println("idle")
				return
			}
			elapsed := recorder.FormatElapsed(int(time.Since(started).Seconds()))
			if outPath != "" {
				fmt.Printf("recording %s (pid %d) -> %s\n", elapsed, pid, outPath)
			} else {
				fmt.Printf("recording %s (pid %d)\n", elapsed, pid)
			}
		}
		return
	}

	method := "fullscreen"
	if region {
		method = "region"
	}
	if _, err := runQuickshellIpc("call", "record", method); err == nil {
		return
	}

	// Shell is inactive: toggle off if already recording, otherwise launch detached gpu-screen-recorder.
	if pid, _, _ := recorder.FindRunning(); pid != 0 {
		if _, err := recorder.StopRunning(); err != nil {
			fmt.Fprintf(os.Stderr, "Error stopping recording: %v\n", err)
			os.Exit(1)
		}
		fmt.Println("stopped")
		return
	}

	req := recorder.LoadRecordingConfig("")
	if region {
		x, y, w, h, err := screenshot.RunSlurp()
		if err != nil {
			if errors.Is(err, screenshot.ErrCancelled) {
				return
			}
			fmt.Fprintf(os.Stderr, "Error: %v\n", err)
			os.Exit(1)
		}
		evenW := max(2, (w/2)*2)
		evenH := max(2, (h/2)*2)
		req.Mode = "region"
		req.Region = fmt.Sprintf("%dx%d+%d+%d", evenW, evenH, x, y)
	} else {
		req.Mode = "fullscreen"
		if monitors, err := screenshot.QueryHyprlandMonitors(); err == nil {
			req.Monitor = screenshot.FocusedMonitorName(monitors)
		}
	}

	_, outPath, err := recorder.StartDetached(req, "")
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error starting recording: %v\n", err)
		os.Exit(1)
	}
	fmt.Println(outPath)
	_ = exec.Command("notify-send", "-a", "ScreenRecorder", "-t", "4000", "Recording started", filepath.Base(outPath)).Start()
}
