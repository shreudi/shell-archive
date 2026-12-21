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
	"sort"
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

func handleVersion(args []string) {
	if len(args) > 0 {
		usageError("version", "unknown argument %q", args[0])
	}
	printVersion()
}

func handleClipnotify(args []string) {
	if len(args) > 0 {
		usageError("clipnotify", "unknown argument %q", args[0])
	}
	clipboard.HandleClipNotify()
}

func printVersion() {
	fmt.Printf("matus %s\n", version)
	fmt.Println(depVersion("qs", "--version"))
	fmt.Println(depVersion("hyprctl", "version"))
	fmt.Println(depVersion("matugen", "--version"))
	fmt.Println(depVersion("skwd-walld", "--version"))
}

type command struct {
	name  string
	group string // root-help section; short == "" hides the command from root help
	short string
	help  string
	run   func([]string)
}

const runHelp = `Usage:
  matus run [options] [-- qs-args...]

Start daemon socket server and supervise Quickshell. Arguments after
-- are passed verbatim to Quickshell.

Options:
  -d, --detach        Run daemon and Quickshell in the background (detached session)
  -v, --verbose       Enable verbose diagnostic logging
  -q, --quiet         Quiet mode (log errors only)
      --log-times     Include microsecond timestamps in log output
  -s, --socket <path> Custom Unix socket path (or --socket=<path>;
                        default: $XDG_RUNTIME_DIR/matus.sock)
      --no-qs         Run daemon server only without launching Quickshell
`

const killHelp = `Usage:
  matus kill [options]

Stop the whole matus unit: daemon(s), Quickshell, and their subprocesses
(including orphans left by previous instances). Sends SIGTERM to the
daemon(s), waits up to 3s, then SIGKILLs any survivors. Detached
recordings are not touched.

Options:
  -f, --force         Skip the grace period and SIGKILL immediately
`

const restartHelp = `Usage:
  matus restart [options] [-- qs-args...]

Stop the running matus unit (daemon, Quickshell, and subprocesses) and
start a fresh detached session (equivalent to 'matus kill && matus run -d').

If no run options or Quickshell args are passed, the previous daemon's
flags and Quickshell target are preserved.

Options:
  -f, --force         Skip the kill grace period and SIGKILL immediately
  -v, --verbose       Enable verbose diagnostic logging
  -q, --quiet         Quiet mode (log errors only)
      --log-times     Include microsecond timestamps in log output
  -s, --socket <path> Custom Unix socket path (or --socket=<path>;
                        default: $XDG_RUNTIME_DIR/matus.sock)
      --no-qs         Run daemon server only without launching Quickshell
`

const doctorHelp = `Usage:
  matus doctor [options]

Check Arch Linux dependencies, fonts, compiled shaders, permissions,
Wayland/Hyprland session environment, and daemon runtime health.

Options:
      --json          Output check results as JSON
      --no-color      Disable ANSI color output
`

const logsHelp = `Usage:
  matus logs [options]

View or stream matus daemon log output.

Options:
  -f, --follow        Stream new log lines continuously (tail -f)
  -n, --lines <num>   Number of recent log lines to display (default: 50)
  -o, --old           View logs from the previous daemon session (matus.log.old)
  -c, --clear         Truncate and clear the log file
  -p, --path          Print absolute path to the log file
`

const screenshotHelp = `Usage:
  matus screenshot [-r|--region]

Capture a screenshot. Uses the shell AreaPicker when Matushell is active,
or falls back to slurp + native Wayland screencopy when inactive.

Options:
  -r, --region    Select a region (AreaPicker when active, slurp when inactive)
`

const recordHelp = `Usage:
  matus record [options|command]

Control screen recording via gpu-screen-recorder. Uses the shell AreaPicker
when Matushell is active, or falls back to slurp + detached gpu-screen-recorder
with settings from config.json when inactive.

Commands:
  (no args)       Toggle fullscreen recording on the focused monitor
  -r, --region    Select a region to record (toggles off if already recording)
  stop            Stop active recording
  pause           Toggle pause on active recording
  status          Print current recording status
`

const shellHelp = `Usage:
  matus shell                              List registered IPC targets and methods
  matus shell <target> <method> [args...]  Invoke an IPC method directly

Targets:
  wallpaper   set <path>, apply <path>, current, random, preview <path>,
              stop-preview, pause, resume, toggle-pause, toggle,
              enable, disable, status
  theme       get-mode, set-mode <dark|light|smart>, toggle,
              get-scheme-type, set-scheme-type <type>, get-scheme-types,
              recolor, status
  dnd         enable, disable, toggle, status
  gamemode    enable, disable, toggle, status
  keepawake   enable, disable, toggle, status
  cava        enable, disable, toggle, status
  lock        lock, status
  nightlight  enable, disable, toggle, set-enabled, status
  overview    toggle, open, close
  screenshot  fullscreen, region
  record      fullscreen, region, stop, pause, status
`

const versionHelp = `Usage:
  matus version

Print the matus version and the versions of its hard dependencies
(qs, hyprctl, matugen, skwd-walld).
`

const helpHelp = `Usage:
  matus help [command]

Print root help, or help for a command.
`

const skwdHelp = `Usage:
  matus skwd [command] [args...]

Control and inspect the skwd-walld wallpaper daemon via the matus daemon.

Commands:
  status                   Query walld supervision, socket connection, and output status
  pause                    Pause animated wallpaper playback on all outputs
  resume                   Resume animated wallpaper playback on all outputs
  apply <path> [-o OUT]    Apply wallpaper (still/GIF/video) to an output (default: all)
  stop                     Unload skwd-walld entirely (frees renderer VRAM; respawns suppressed)
  start                    Respawn skwd-walld after a stop (reconciliation re-applies the wallpaper)
`

const clipnotifyHelp = `Usage:
  matus clipnotify

Internal hook run by 'wl-paste --watch' for clipboard notifications.
Not an interactive command.
`

func commandList() []command {
	return []command{
		{name: "run", group: "Daemon", short: "Start daemon and supervise Quickshell", help: runHelp, run: handleRun},
		{name: "restart", group: "Daemon", short: "Stop and restart daemon and Quickshell in background", help: restartHelp, run: handleRestart},
		{name: "kill", group: "Daemon", short: "Stop daemon and Quickshell", help: killHelp, run: handleKill},
		{name: "doctor", group: "Daemon", short: "Check Arch dependencies, fonts, shaders, and runtime health", help: doctorHelp, run: handleDoctor},
		{name: "logs", group: "Daemon", short: "View or follow daemon logs", help: logsHelp, run: handleLogs},
		{name: "screenshot", group: "Capture", short: "Capture fullscreen or region screenshot", help: screenshotHelp, run: handleScreenshot},
		{name: "record", group: "Capture", short: "Start, stop, pause, or inspect screen recording", help: recordHelp, run: handleRecord},
		{name: "shell", group: "Shell", short: "Invoke a shell IPC target: matus shell <target> <method> [args...]", help: shellHelp, run: handleShell},
		{name: "version", short: "Print version", help: versionHelp, run: handleVersion},
		{name: "help", short: "Help for matus or a command", help: helpHelp, run: runHelpCommand},
		{name: "skwd", help: skwdHelp, run: handleSkwd},
		{name: "clipnotify", help: clipnotifyHelp, run: handleClipnotify},
	}
}

func findCommand(name string) *command {
	list := commandList()
	for i := range list {
		if list[i].name == name {
			return &list[i]
		}
	}
	return nil
}

func printUsage() {
	fmt.Printf("matus %s — Matushell Go Daemon & CLI\n\nUsage:\n  matus <command> [args...]\n", version)
	for _, group := range []string{"Daemon", "Capture", "Shell", ""} {
		var entries []command
		for _, cmd := range commandList() {
			if cmd.group == group && cmd.short != "" {
				entries = append(entries, cmd)
			}
		}
		if len(entries) == 0 {
			continue
		}
		if group != "" {
			fmt.Printf("\n%s:\n", group)
		}
		for _, cmd := range entries {
			fmt.Printf("  %-12s %s\n", cmd.name, cmd.short)
		}
	}
}

func printHelp(topic string) {
	if cmd := findCommand(topic); cmd != nil {
		fmt.Print(cmd.help)
		return
	}
	printUsage()
}

func runHelpCommand(args []string) {
	if len(args) > 1 {
		usageError("help", "usage: matus help [command]")
	}
	if len(args) == 1 {
		if findCommand(args[0]) == nil {
			unknownCommand(args[0])
		}
		printHelp(args[0])
		return
	}
	printUsage()
}

func isHelpFlag(arg string) bool {
	return arg == "-h" || arg == "--help" || arg == "help"
}

// usageError reports a command-line usage mistake and exits 2.
func usageError(command, format string, args ...any) {
	fmt.Fprintf(os.Stderr, "matus %s: %s\nRun 'matus %s --help' for usage.\n", command, fmt.Sprintf(format, args...), command)
	os.Exit(2)
}

func unknownCommand(arg string) {
	fmt.Fprintf(os.Stderr, "matus: unknown command %q\n", arg)
	if suggestion := closestCommand(arg); suggestion != "" {
		fmt.Fprintf(os.Stderr, "\nDid you mean %q?\n", suggestion)
	}
	fmt.Fprintln(os.Stderr, "\nRun 'matus --help' for usage.")
	os.Exit(2)
}

func closestCommand(arg string) string {
	best := ""
	bestDist := 3 // distances >= 3 never suggest
	for _, cmd := range commandList() {
		d := levenshtein(arg, cmd.name)
		if strings.HasPrefix(cmd.name, arg) || strings.HasPrefix(arg, cmd.name) {
			d = min(d, 1)
		}
		if d < bestDist {
			best, bestDist = cmd.name, d
		}
	}
	return best
}

func levenshtein(a, b string) int {
	prev := make([]int, len(b)+1)
	for j := range prev {
		prev[j] = j
	}
	for i := 1; i <= len(a); i++ {
		cur := make([]int, len(b)+1)
		cur[0] = i
		for j := 1; j <= len(b); j++ {
			cost := 1
			if a[i-1] == b[j-1] {
				cost = 0
			}
			cur[j] = min(prev[j]+1, min(cur[j-1]+1, prev[j-1]+cost))
		}
		prev = cur
	}
	return prev[len(b)]
}

// kebabToCamel converts a kebab-case IPC method name to the camelCase
// identifier Quickshell handlers register (stop-preview -> stopPreview).
// Names without hyphens pass through unchanged.
func kebabToCamel(s string) string {
	if !strings.Contains(s, "-") {
		return s
	}
	parts := strings.Split(s, "-")
	var b strings.Builder
	b.WriteString(parts[0])
	for _, p := range parts[1:] {
		if p == "" {
			continue
		}
		b.WriteString(strings.ToUpper(p[:1]) + p[1:])
	}
	return b.String()
}

func main() {
	if len(os.Args) < 2 {
		printUsage()
		return
	}

	arg := os.Args[1]
	switch arg {
	case "-h", "--help":
		if len(os.Args) > 3 {
			usageError("help", "usage: matus --help [command]")
		}
		if len(os.Args) > 2 {
			if findCommand(os.Args[2]) == nil {
				unknownCommand(os.Args[2])
			}
			printHelp(os.Args[2])
		} else {
			printUsage()
		}
		return
	case "-v", "--version":
		if len(os.Args) > 2 {
			usageError("version", "unknown argument %q", os.Args[2])
		}
		printVersion()
		return
	}

	cmd := findCommand(arg)
	if cmd == nil {
		unknownCommand(arg)
	}

	args := os.Args[2:]
	if len(args) > 0 && isHelpFlag(args[0]) {
		fmt.Print(cmd.help)
		return
	}
	cmd.run(args)
}

type runOptions struct {
	verbose       bool
	quiet         bool
	logTimes      bool
	detach        bool
	noQs          bool
	force         bool
	socketPath    string
	explicitFlags []string
	qsArgs        []string
	hasDoubleDash bool
}

// parseRunFlags parses daemon flags for `matus run` (allowForce=false) and
// `matus restart` (allowForce=true) up to "--"; everything after "--" is
// preserved verbatim in qsArgs.
func parseRunFlags(args []string, allowForce bool) (runOptions, error) {
	opts := runOptions{
		socketPath: defaultSocketPath(),
	}

	for i := 0; i < len(args); i++ {
		arg := args[i]
		switch {
		case arg == "--":
			opts.hasDoubleDash = true
			opts.qsArgs = append(opts.qsArgs, args[i+1:]...)
			return opts, nil
		case allowForce && (arg == "-f" || arg == "--force"):
			opts.force = true
		case arg == "-v" || arg == "--verbose":
			opts.verbose = true
			opts.explicitFlags = append(opts.explicitFlags, arg)
		case arg == "-q" || arg == "--quiet":
			opts.quiet = true
			opts.explicitFlags = append(opts.explicitFlags, arg)
		case arg == "--log-times":
			opts.logTimes = true
			opts.explicitFlags = append(opts.explicitFlags, arg)
		case arg == "-d" || arg == "--detach":
			opts.detach = true
		case arg == "--no-qs":
			opts.noQs = true
			opts.explicitFlags = append(opts.explicitFlags, arg)
		case arg == "-s" || arg == "--socket":
			if i+1 >= len(args) || args[i+1] == "" {
				return opts, fmt.Errorf("%s requires a path", arg)
			}
			opts.socketPath = args[i+1]
			opts.explicitFlags = append(opts.explicitFlags, arg, args[i+1])
			i++
		case strings.HasPrefix(arg, "--socket="):
			opts.socketPath = strings.TrimPrefix(arg, "--socket=")
			if opts.socketPath == "" {
				return opts, fmt.Errorf("--socket requires a path")
			}
			opts.explicitFlags = append(opts.explicitFlags, arg)
		default:
			return opts, fmt.Errorf("unknown flag %q (Quickshell args go after --)", arg)
		}
	}

	return opts, nil
}

func handleRun(args []string) {

	if pid, running := isDaemonRunning(); running && pid != os.Getpid() {
		fmt.Fprintf(os.Stderr, "matus daemon is already running (PID %d)\n", pid)
		os.Exit(1)
	}

	opts, err := parseRunFlags(args, false)
	if err != nil {
		usageError("run", "%s", err)
	}

	verbose := opts.verbose
	quiet := opts.quiet
	logTimes := opts.logTimes
	detach := opts.detach
	noQs := opts.noQs
	socketPath := opts.socketPath
	qsArgs := opts.qsArgs

	logPath := getLogPath()

	// Handle background detachment (-d / --detach / --daemonize)
	if detach && os.Getenv("MATUS_DETACHED") != "1" {
		exe, err := os.Executable()
		if err != nil {
			exe = os.Args[0]
		}

		// Keep child args clean: remove -d/--detach from daemon flags only,
		// while preserving pass-through arguments after --
		childArgs := buildDetachedRunArgs(args)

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

	skwdService := skwd.New(srv)
	defer skwdService.Close()

	matugenService := matugen.New(srv, skwdService.ResolveImage)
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
			if i+1 >= len(args) {
				usageError("logs", "%s requires a number", arg)
			}
			n, err := strconv.Atoi(args[i+1])
			if err != nil || n <= 0 {
				usageError("logs", "invalid lines count %q", args[i+1])
			}
			linesCount = n
			i++
		default:
			usageError("logs", "unknown flag %q", arg)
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

type procInfo struct {
	comm  string
	state string
	ppid  int
	sid   int
	argv  []string
}

// parseProcStat extracts state/ppid/session from /proc/<pid>/stat contents.
// comm may contain spaces and parens, so fields are taken after the last ')'.
func parseProcStat(s string) (state string, ppid, sid int) {
	i := strings.LastIndex(s, ")")
	if i < 0 {
		return "", 0, 0
	}
	f := strings.Fields(s[i+1:])
	if len(f) < 4 {
		return "", 0, 0
	}
	ppid, _ = strconv.Atoi(f[1])
	sid, _ = strconv.Atoi(f[3])
	return f[0], ppid, sid
}

// readProcTable snapshots /proc: pid -> procInfo for every readable process.
func readProcTable() map[int]*procInfo {
	entries, err := os.ReadDir("/proc")
	if err != nil {
		return nil
	}
	table := map[int]*procInfo{}
	for _, e := range entries {
		pid, err := strconv.Atoi(e.Name())
		if err != nil {
			continue
		}
		info := &procInfo{}
		if data, err := os.ReadFile(fmt.Sprintf("/proc/%d/stat", pid)); err == nil {
			info.state, info.ppid, info.sid = parseProcStat(string(data))
		}
		if data, err := os.ReadFile(fmt.Sprintf("/proc/%d/comm", pid)); err == nil {
			info.comm = strings.TrimSpace(string(data))
		}
		if data, err := os.ReadFile(fmt.Sprintf("/proc/%d/cmdline", pid)); err == nil {
			for _, a := range strings.Split(string(data), "\x00") {
				if a != "" {
					info.argv = append(info.argv, a)
				}
			}
		}
		table[pid] = info
	}
	return table
}

// descendantsOf returns every descendant of root, skipping subtrees rooted
// at session leaders (sid == pid) — e.g. the detached gpu-screen-recorder,
// which must survive daemon/shell death by design.
func descendantsOf(root int, table map[int]*procInfo) []int {
	children := map[int][]int{}
	for pid, info := range table {
		children[info.ppid] = append(children[info.ppid], pid)
	}
	var out []int
	var walk func(pid int)
	walk = func(pid int) {
		for _, child := range children[pid] {
			if table[child].sid == child {
				continue
			}
			out = append(out, child)
			walk(child)
		}
	}
	walk(root)
	return out
}

func isDaemonArgv(argv []string) bool {
	if len(argv) < 2 || argv[1] != "run" {
		return false
	}
	base := filepath.Base(argv[0])
	return base == "matus"
}

// isLeftover reports whether a parentless (ppid == 1) process carries an
// unambiguous matus-unit signature: an orphaned Quickshell for matushell,
// skwd-walld/paper, or a wl-paste watcher invoking matus clipnotify.
func isLeftover(info *procInfo) bool {
	if info.ppid != 1 || len(info.argv) == 0 {
		return false
	}
	base := filepath.Base(info.argv[0])
	switch {
	case info.comm == "skwd-walld" || base == "skwd-walld" || base == "skwd-paper":
		return true
	case base == "wl-paste" && slices.Contains(info.argv, "clipnotify"):
		return true
	case (base == "qs" || info.comm == "qs") && strings.Contains(strings.Join(info.argv, " "), "matushell"):
		return true
	}
	return false
}

func socketFromArgv(argv []string) string {
	for i, a := range argv {
		if (a == "-s" || a == "--socket") && i+1 < len(argv) {
			return argv[i+1]
		}
		if strings.HasPrefix(a, "--socket=") {
			return strings.TrimPrefix(a, "--socket=")
		}
	}
	return ""
}

// liveSurvivors filters survivors against a fresh proc table: pids that
// exited, turned zombie, or were recycled (comm changed) since enumeration
// count as gone and must never be signalled.
func liveSurvivors(survivors []int, unit, table map[int]*procInfo) []int {
	var out []int
	for _, pid := range survivors {
		snap, ok := unit[pid]
		if !ok {
			continue
		}
		if info, ok := table[pid]; ok && info.state != "Z" && info.comm == snap.comm {
			out = append(out, pid)
		}
	}
	return out
}

// handleKill stops the whole matus unit as one thing: every `matus run`
// daemon (found by /proc scan, pidfile as hint), its descendants, and
// parentless leftovers from previous instances. SIGTERM to the daemon(s)
// first (supervisor + service cleanup chain), grace period, then SIGKILL
// to any survivors. Session leaders (detached recorder) are never touched.
func handleKill(args []string) {
	var force bool
	for _, a := range args {
		switch a {
		case "-f", "--force":
			force = true
		default:
			usageError("kill", "unknown flag %q", a)
		}
	}

	if err := killUnit(force); err != nil {
		fmt.Fprintf(os.Stderr, "matus kill: %v\n", err)
		os.Exit(1)
	}
}

// splitRunArgs splits daemon args around "--", stripping -d/--detach from the
// daemon flags while preserving everything after "--" verbatim.
func splitRunArgs(args []string) (runFlags []string, qsArgs []string, hasDoubleDash bool) {
	for _, a := range args {
		if hasDoubleDash {
			qsArgs = append(qsArgs, a)
			continue
		}
		if a == "--" {
			hasDoubleDash = true
			continue
		}
		if a == "-d" || a == "--detach" {
			continue
		}
		runFlags = append(runFlags, a)
	}
	return runFlags, qsArgs, hasDoubleDash
}

// buildDetachedRunArgs constructs the argv for the detached child `matus run`
// process from handleRun's args, stripping -d/--detach before "--" while
// keeping everything after "--" verbatim.
func buildDetachedRunArgs(args []string) []string {
	runFlags, qsArgs, hasDoubleDash := splitRunArgs(args)
	childArgs := make([]string, 0, 1+len(runFlags)+1+len(qsArgs))
	childArgs = append(childArgs, "run")
	childArgs = append(childArgs, runFlags...)
	if hasDoubleDash {
		childArgs = append(childArgs, "--")
		childArgs = append(childArgs, qsArgs...)
	}
	return childArgs
}

// extractRunArgs splits a previously running `matus run ...` argv into its
// daemon flags (minus -d/--detach) and pass-through Quickshell args after "--".
func extractRunArgs(argv []string) (runFlags []string, qsArgs []string) {
	if !isDaemonArgv(argv) {
		return nil, nil
	}
	runFlags, qsArgs, _ = splitRunArgs(argv[2:])
	return runFlags, qsArgs
}

// findRunningDaemonArgv returns the argv of the currently active `matus run`
// daemon (preferring the pidfile PID when alive, otherwise the lowest PID
// matching isDaemonArgv).
func findRunningDaemonArgv(table map[int]*procInfo) []string {
	if pid, running := isDaemonRunning(); running {
		if info, ok := table[pid]; ok && isDaemonArgv(info.argv) {
			return info.argv
		}
	}
	var daemons []int
	for pid, info := range table {
		if pid != os.Getpid() && isDaemonArgv(info.argv) {
			daemons = append(daemons, pid)
		}
	}
	if len(daemons) == 0 {
		return nil
	}
	sort.Ints(daemons)
	return table[daemons[0]].argv
}

// buildRestartRunArgs merges explicit restart flags/qs-args with the previous
// daemon's argv (if any) and always includes "-d" for detached startup.
func buildRestartRunArgs(explicitFlags, explicitQsArgs []string, hasExplicitQs bool, prevArgv []string) []string {
	prevFlags, prevQs := extractRunArgs(prevArgv)

	flags := explicitFlags
	if len(flags) == 0 {
		flags = prevFlags
	}
	qs := explicitQsArgs
	if !hasExplicitQs {
		qs = prevQs
	}

	out := make([]string, 0, 1+len(flags)+1+len(qs))
	out = append(out, "-d")
	out = append(out, flags...)
	if len(qs) > 0 {
		out = append(out, "--")
		out = append(out, qs...)
	}
	return out
}

func handleRestart(args []string) {
	opts, err := parseRunFlags(args, true)
	if err != nil {
		usageError("restart", "%s", err)
	}

	// Snapshot previous daemon argv before killing it so flags and -p/-c target
	// are preserved when the user runs bare `matus restart`.
	prevArgv := findRunningDaemonArgv(readProcTable())

	if err := killUnit(opts.force); err != nil {
		fmt.Fprintf(os.Stderr, "matus restart: %v\n", err)
		os.Exit(1)
	}

	runArgs := buildRestartRunArgs(opts.explicitFlags, opts.qsArgs, opts.hasDoubleDash, prevArgv)
	handleRun(runArgs)
}

func killUnit(force bool) error {

	table := readProcTable()
	unit := map[int]*procInfo{}
	add := func(pid int) {
		if pid != os.Getpid() {
			if info, ok := table[pid]; ok {
				unit[pid] = info
			}
		}
	}

	var daemons []int
	for pid, info := range table {
		if isDaemonArgv(info.argv) {
			daemons = append(daemons, pid)
		}
	}
	pidfilePid := 0
	if data, err := os.ReadFile(getPidPath()); err == nil {
		_, _ = fmt.Sscanf(strings.TrimSpace(string(data)), "%d", &pidfilePid)
	}
	if pidfilePid > 0 && isMatusProcess(pidfilePid) && !slices.Contains(daemons, pidfilePid) {
		daemons = append(daemons, pidfilePid)
	}
	sort.Ints(daemons)
	for _, d := range daemons {
		add(d)
		for _, p := range descendantsOf(d, table) {
			add(p)
		}
	}
	for pid, info := range table {
		if _, inUnit := unit[pid]; inUnit || info.sid == pid {
			continue
		}
		if isLeftover(info) {
			add(pid)
			for _, p := range descendantsOf(pid, table) {
				add(p)
			}
		}
	}

	if len(unit) == 0 {
		_ = os.Remove(getPidPath())
		_ = os.Remove(defaultSocketPath())
		if pidfilePid > 0 {
			fmt.Printf("matus daemon (PID %d) was not running; cleaned up stale state\n", pidfilePid)
		} else {
			fmt.Println("matus is not running")
		}
		return nil
	}

	// alive lists unit pids still running; zombies and pids whose comm no
	// longer matches the snapshot (recycled) count as gone.
	alive := func() []int {
		t := readProcTable()
		var out []int
		for pid, snap := range unit {
			if info, ok := t[pid]; ok && info.state != "Z" && info.comm == snap.comm {
				out = append(out, pid)
			}
		}
		sort.Ints(out)
		return out
	}
	waitGone := func(d time.Duration) {
		deadline := time.Now().Add(d)
		for time.Now().Before(deadline) && len(alive()) > 0 {
			time.Sleep(100 * time.Millisecond)
		}
	}

	if !force {
		for _, d := range daemons {
			_ = syscall.Kill(d, syscall.SIGTERM)
		}
		waitGone(3 * time.Second)
	}

	var killed []string
	if survivors := alive(); len(survivors) > 0 {
		t := readProcTable()
		for _, pid := range liveSurvivors(survivors, unit, t) {
			info := t[pid]
			_ = syscall.Kill(pid, syscall.SIGKILL)
			if info.comm == "skwd-walld" {
				_ = syscall.Kill(-pid, syscall.SIGKILL) // renderer shares walld's pgid
			}
			killed = append(killed, fmt.Sprintf("%s (%d)", info.comm, pid))
		}
		waitGone(2 * time.Second)
	}

	remaining := alive()
	daemonGone := func(pid int) bool { return !slices.Contains(remaining, pid) }

	if len(remaining) == 0 {
		_ = os.Remove(getPidPath())
		_ = os.Remove(defaultSocketPath())
		for _, d := range daemons {
			if unit[d] != nil {
				if s := socketFromArgv(unit[d].argv); s != "" {
					_ = os.Remove(s)
				}
			}
		}
	}

	for _, d := range daemons {
		if daemonGone(d) {
			fmt.Printf("matus daemon (PID %d) stopped\n", d)
		}
	}
	if len(killed) > 0 {
		fmt.Printf("sent SIGKILL to survivors: %s\n", strings.Join(killed, ", "))
	}
	if len(remaining) > 0 {
		var names []string
		for _, pid := range remaining {
			names = append(names, fmt.Sprintf("%s (%d)", unit[pid].comm, pid))
		}
		return fmt.Errorf("still running: %s", strings.Join(names, ", "))
	}
	return nil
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
			fmt.Print(shellHelp)
			return
		}
		fmt.Print(string(out))
		return
	}

	if len(args) < 2 {
		usageError("shell", "usage: matus shell <target> <method> [args...]")
	}

	if err := execIpcCall(args[0], kebabToCamel(args[1]), args[2:]...); err != nil {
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

	action := "status"
	if len(args) > 0 {
		action = args[0]
	}
	if action != "apply" && len(args) > 1 {
		usageError("skwd", "%s takes no arguments", action)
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
			usageError("skwd", "usage: matus skwd apply <path> [-o <output>]")
		}
		path := resolveWallpaperPath(args[1])
		output := "*"
		for i := 2; i < len(args); i++ {
			switch {
			case args[i] == "-o" || args[i] == "--output":
				if i+1 >= len(args) {
					usageError("skwd", "%s requires an output name", args[i])
				}
				output = args[i+1]
				i++
			default:
				usageError("skwd", "unknown argument %q", args[i])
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
		usageError("skwd", "unknown action %q", action)
	}
}

func handleScreenshot(args []string) {
	region := false
	for _, arg := range args {
		switch arg {
		case "-r", "--region":
			region = true
		default:
			usageError("screenshot", "unknown option %q", arg)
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
		switch arg {
		case "-r", "--region":
			region = true
		case "stop", "pause", "status":
			action = arg
		default:
			usageError("record", "unknown argument %q", arg)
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
