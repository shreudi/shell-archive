# Quickshell to Go Backend Migration (Matus Shell)

## The Problem: Memory Bloat
Quickshell's memory usage climbing from ~460 MB to ~900 MB while idle is caused by:
1. **Process Forking:** `Timer` elements executing shell commands (`sensors`, `cat`) create subshell overhead.
2. **QML JS Engine Churn:** Parsing high-frequency text output (like 30-60 FPS Cava data) continuously allocates new string objects in the JavaScript heap.
3. **glibc Fragmentation:** The default Linux memory allocator fragments heavily under rapid string alloc/free cycles, refusing to return memory to the OS (causing Resident Set Size to continually climb).

## The Solution: A Go Daemon & Wrapper
Moving high-churn background tasks to a lightweight Go binary (`matus`) prevents process spawning and isolates memory fragmentation from the Quickshell Qt render thread.

---

## 1. Architecture & Responsibilities

### What goes in the Go Daemon (`matus run`):
* **System Polling:** Reading `/proc/stat`, `/proc/meminfo`, and `/sys/class/hwmon` natively in Go without executing subshells.
* **Cava & Audio Visualization:** Managing the Cava process and streaming downsampled, formatted data to QML.
* **Heavy Tasks:** Executing `matugen`, `swww`, or fetching album art asynchronously.
* **IPC Socket Server:** Hosting `/tmp/matus.sock` to broadcast single-line JSON metrics to Quickshell.

### What stays in Quickshell (QML):
* **Native Modules:** `Quickshell.Hyprland`, `Quickshell.Services.Pipewire`, etc.
* **Theming / UI State:** Using `Quickshell.Io.FileView` with `watchChanges: true` to passively listen to Matugen theme file changes via kernel-level `inotify` (0% CPU idle).
* **CLI Entry Points:** Using `Quickshell.Services.Ipc` (`IpcHandler`) to define shell targets and methods.

---

## 2. CLI Design & Data Flow

The `matus` Go binary serves two distinct roles depending on how it is invoked:

1. **The Supervisor (`matus run [-v] [-d]`)**
   * Spins up the Unix socket server.
   * Starts background metric collection loops.
   * Spawns and supervises the `quickshell` process.
2. **The Dumb Forwarder (`matus shell <target> <method>`)**
   * Wraps Quickshell's native CLI to provide a clean user experience without rebuilding an RPC routing system in Go.

### The Full Command Flow (Example: Setting Wallpaper)

```text
[User / Keybind]
  └─> runs `matus shell system setWallpaper /path/img.png`

[matus CLI (Go)] 
  └─> intercepts command, execs `qs -c matus ipc call system setWallpaper /path/img.png`

[Quickshell IpcHandler (QML)]
  └─> receives command natively, writes `{"action":"set_wallpaper", "path":"..."}` to socket

[matus Socket Server (Go)]
  └─> reads socket, executes Matugen and wallpaper setter in a background goroutine

[Quickshell FileView (QML)]
  └─> inotify detects Matugen updated the theme.json, QML UI repaints instantly


A. The Go CLI Router (main.go)
package main
import (
    "os"
    "os/exec"
)

func main() {
    command := os.Args[1]

    switch command {
    case "run":
        // 1. Start unix socket server (/tmp/matus.sock)
        // 2. Start metrics goroutines
        // 3. exec.Command("quickshell").Run()
        
    case "shell":
        // Wraps `qs` to keep the user CLI clean
        target := os.Args[2]
        method := os.Args[3]
        extraArgs := os.Args[4:]
        
        cmdArgs := append([]string{"-c", "matus", "ipc", "call", target, method}, extraArgs...)
        cmd := exec.Command("quickshell", cmdArgs...)
        cmd.Stdout = os.Stdout
        cmd.Run()
    }
}

B. Quickshell Integration (shell.qml)
import Quickshell
import Quickshell.Io
import Quickshell.Services.Ipc

Scope {
    id: root

    // 1. Persistent stream FROM Go (Metrics, Cava)
    Socket {
        id: matusSocket
        path: "/tmp/matus.sock"
        active: true
        parser: SplitParser {
            onRead: data => {
                const msg = JSON.parse(data);
                if (msg.type === "metrics") {
                    // update UI properties
                }
            }
        }
    }

    // 2. Commands TO Go (Triggered via `matus shell system setWallpaper`)
    IpcHandler {
        target: "system"
        function setWallpaper(path: string) {
            const payload = JSON.stringify({ action: "set_wallpaper", path: path }) + "\n";
            matusSocket.write(payload);
        }
    }

    // 3. Passive Theme Watching (Triggered by Go finishing Matugen)
    FileView {
        path: "/path/to/theme.json"
        watchChanges: true
        JsonAdapter { id: themeColors }
    }
}

4. Key Rules to Remember

    Do not fork processes in QML. If it requires exec(), write it into a Go function and trigger it via the socket.

    Keep matus shell dumb. Let Quickshell parse arguments via IpcHandler to avoid writing duplicate JSON routing protocols.

    Fallback Fix: If memory still climbs slightly due to Qt's internal graphics caching, launch Quickshell via the Go runner with LD_PRELOAD=/usr/lib/libmimalloc.so to aggressively defragment memory.
