# Matushell Go Backend Extra Optimizations & Subsystem Migration Plan
`Keywords: go, daemon, screencopy, shm, wlr-gamma-control, planckian, nightlight, evdev, capslock, numlock, logind, brightness, udev, dankmaterialshell, performance`

---

## ⚠️ CRITICAL DIRECTIVES FOR IMPLEMENTING AGENTS (READ BEFORE TOUCHING ANY CODE)

1. **UNDERSTAND THE CODEBASE AND REFERENCE FIRST — NEVER TRUST THIS PLAN BLINDLY:**
   - This document is a strategic architectural roadmap and design proposal, **not an infallible step-by-step recipe**.
   - Before implementing any phase or modifying files, you **MUST inspect the current status of the Matushell codebase** (`backend/`, `Services/`, `Modules/AreaPicker/`, `Modules/Osd/`) and **read the reference implementations in DankMaterialShell** (`~/.opensrc/repos/github.com/AvengeMedia/DankMaterialShell/master/core/`).
   - Understand the *why* and the *how* before writing code. Trace the full lifecycle end-to-end: Wayland Compositor / Kernel / D-Bus → Go Daemon Subsystem → Unix Domain Socket (`/tmp/matus.sock`) → Quickshell QML Service → UI Presentation.
   - If you identify simpler, standard-library-friendly, or lower-latency alternatives that fit Matushell's Ponytail philosophy better than what is written here, **adopt the superior pattern and update the documentation accordingly**.

2. **DANKMATERIALSHELL AS ARCHITECTURAL REFERENCE, NOT BLIND COPY-PASTE:**
   - Reference path: `~/.opensrc/repos/github.com/AvengeMedia/DankMaterialShell/master/core/`
     - Screencopy / Screenshot: `internal/screenshot/` (SHM buffers, strided blits, wlr-screencopy)
     - Night Light / Gamma: `internal/server/wayland/gamma.go` (Planckian locus, 16-bit RGB LUT, wlr-gamma-control)
     - Keyboard Locks: `internal/server/evdev/manager.go` (evdev `EV_LED` event tracking)
     - Brightness & Udev: `internal/server/brightness/` (logind D-Bus, sysfs/udev monitor)
   - **DO NOT** import heavy third-party framework dependencies, custom C++ plugins, or unnecessary state machines. Keep Matushell's Go daemon clean, minimal, pure Go, and strictly focused on shell responsiveness.

3. **STRICT ZERO-FORK INVARIANT:**
   - Steady-state desktop use must have **0 process forks per minute**.
   - User actions (screen snip, night light toggle, brightness change, lock key toggle) must execute in memory or over direct IPC, never spawning intermediate subshells (`sh -c`, `magick`, `grim`, `hyprsunset`, `brightnessctl`).

---

## 1. Executive Summary & Optimization Targets

While the Phase 0–5 Go migration successfully offloaded background metric polling, Matugen dry-runs, weather, lyrics, and process supervisors to compiled Go, several interactive and hardware features still rely on legacy subprocess chains or heuristic workarounds:

| Subsystem | Current Implementation | Latency / Overhead | Target Go Architecture | Expected Improvement |
| :--- | :--- | :--- | :--- | :--- |
| **Screen Snip** | `grim -t ppm` to disk → bash subshell → `magick -crop` → `wl-copy` | **~300ms latency**, 3–4 subshell forks, multi-MB disk I/O per snip | Native `zwlr_screencopy_manager_v1` in Go + POSIX SHM + in-memory crop & PNG encode | **<10ms latency**, 0 subshell forks, 0 disk I/O |
| **Night Light** | Supervised `hyprsunset` external child process | Process crashes, abrupt step transitions, external binary dependency | Native `zwlr_gamma_control_manager_v1` in Go with Planckian locus 16-bit LUT | Eliminates `hyprsunset`, smooth animated fades, 0 subprocesses |
| **Caps / Num Lock** | `sh -c` at boot + blind boolean inversion on keypress in QML | State desync on hotplug, VM switch, or compositor hotkey | Kernel `evdev` / `/sys/class/leds` inotify watcher in Go | 100% hardware-accurate lock state pushed over socket |
| **Display Backlight**| Spawns `brightnessctl s <pct>%` per slider step | Process spawn per step; no push updates on external ACPI key changes | `logind` D-Bus (`SetBrightness`) + `/sys/class/backlight` udev/inotify monitor | 0 subshell forks, unprivileged native writes, reactive external sync |
| **Color Picker** | Spawns `hyprpicker -a` process | Standalone binary dependency and subshell invocation | 1x1 sub-region screencopy in Go SHM or unified picker | Unified in-memory pixel sampler |

---

## 2. Architecture & Socket Protocol Expansion

All newly migrated subsystems integrate seamlessly into the existing `/tmp/matus.sock` JSON-lines streaming contract.

```
┌────────────────────────────────────────────────────────────────────────────────────────┐
│                                   matus DAEMON (Go)                                    │
│                                                                                        │
│  [New Subsystems]                                                                      │
│  • Keyboard Watcher    → /dev/input/event* / sysfs leds inotify                        │
│  • Brightness Engine   → logind D-Bus / sysfs udev monitor                             │
│  • Gamma / Night Light → zwlr_gamma_control_manager_v1 + Planckian locus LUT           │
│  • Screencopy Engine   → zwlr_screencopy_manager_v1 + POSIX SHM + in-memory crop/PNG    │
│  • Color Sampler       → 1x1 SHM pixel sampler                                         │
└───────────────────────────────┬────────────────────────────────▲───────────────────────┘
                                │                                │
 1. Broadcasts / Event Streams  │                                │ 2. Command Requests
    {"type":"keyboard_locks",   │                                │    {"action":"snip_region", ...}
     "data":{"capsLock":...}}   │                                │    {"action":"set_nightlight_temp", ...}
    {"type":"display_changed",  │                                │    {"action":"set_brightness_native", ...}
     "data":{"brightness":...}} │                                │    {"action":"pick_screen_color"}
                                ▼                                │
┌────────────────────────────────────────────────────────────────┴───────────────────────┐
│                                QUICKSHELL (QML / UI)                                   │
│                                                                                        │
│  • OSD: Reactive lock indicators (Caps Lock / Num Lock / Layout)                       │
│  • Display: Reactive backlight sliders connected to logind push events                 │
│  • Night Light: Smooth color temperature slider                                        │
│  • AreaPicker / ScreenSnip: Pure vector overlay; confirm passes rect to Go for capture │
│  • ColorPicker: Passes coordinates to Go; instantly receives hex color                 │
└────────────────────────────────────────────────────────────────────────────────────────┘
```

### 2.1 Socket Message Schema Additions

#### Downstream Events (Go → Quickshell)
```json
// Hardware Keyboard Lock States (dispatched on boot & on any LED state change)
{"type":"keyboard_locks","data":{"available":true,"capsLock":false,"numLock":true}}

// Backlight State (dispatched on startup, user change, or external ACPI key change)
{"type":"display","data":{"available":true,"backend":"logind","brightness":80}}

// Night Light State
{"type":"nightlight","data":{"available":true,"enabled":true,"currentTemp":4500,"currentMode":"night"}}

// Screen Snip Result (instant confirmation with preview metadata)
{"type":"snip_done","data":{"path":"/tmp/matushell-snip/crop.png","width":1920,"height":1080,"copied":true}}

// Color Pick Result
{"type":"color_picked","data":{"hex":"#3A86FF","r":58,"g":134,"b":255}}
```

#### Upstream Actions (Quickshell → Go)
```json
// High-Speed Screen Snip
{"action":"snip_region","monitor":"DP-1","x":100,"y":200,"width":800,"height":600,"copy":true,"save":false}
{"action":"snip_fullscreen","monitor":"DP-1","copy":true,"save":false}

// Native Night Light Temperature
{"action":"set_nightlight","enabled":true,"temp":4500,"transitionMs":300}

// Native Brightness
{"action":"set_brightness","percent":75}

// Color Pick
{"action":"pick_color","x":500,"y":300,"monitor":"DP-1"}
```

---

## 3. Phase-by-Phase Implementation Plan

### Phase 1: Hardware Keyboard Lock State Engine (Caps Lock & Num Lock)

#### Problem:
`Modules/Osd/Osd.qml` reads `/sys/class/leds` once at boot via `Process { command: ["sh", "-c", ...] }`. When the user presses `Caps_Lock` or `Num_Lock`, QML blindly flips a local boolean (`root.capslockOn = !root.capslockOn`). If a keyboard is hotplugged, toggled via compositor bind, or switched in a VM, Matushell's state desynchronizes permanently.

#### Implementation Steps:
1. **Create `backend/internal/keyboard/`:**
   - Proactive Discovery: Scan `/dev/input/event*` for keyboard devices (or watch `/sys/class/leds/*::capslock/brightness` and `*::numlock/brightness`).
   - Evdev / LED Watcher: Listen for `EV_LED` events (`LED_CAPSL = 0x01`, `LED_NUML = 0x00`) using `golang.org/x/sys/unix` or `go-evdev`.
   - Fallback: If evdev device access is restricted, use `fsnotify` inotify watcher on `/sys/class/leds/`.
   - Initial State & Hotplug: On client connect, broadcast initial `keyboard_locks` state. Re-scan on `/dev/input` directory changes.
2. **QML Refactoring (`Modules/Osd/Osd.qml`):**
   - Delete `initLockStateProc` `Process` block.
   - Replace blind boolean flips with reactive bindings to `MatusDaemonService` message type `"keyboard_locks"`.
   - Global shortcuts (`matushell:capslock`, `matushell:numlock`) simply trigger the OSD display; the actual indicator value is sourced from the authoritative daemon state.

---

### Phase 2: Logind D-Bus & Sysfs Udev Brightness Engine

#### Problem:
`internal/display/display.go` spawns `brightnessctl` as a subprocess for every single slider increment. Furthermore, if the user adjusts brightness via laptop hardware Fn keys (handled by ACPI/kernel), Matushell does not receive external updates.

#### Implementation Steps:
1. **Refactor `backend/internal/display/`:**
   - **Primary Backend — `logind` D-Bus:** Connect to `org.freedesktop.login1` on the system bus via `godbus/dbus`. Call `org.freedesktop.login1.Session.SetBrightness(subsystem, name, brightness)`. This works for non-root users without `sudo` or `brightnessctl`.
   - **Secondary Backend — Direct Sysfs:** If logind is unavailable, write directly to `/sys/class/backlight/<device>/brightness` (if write permissions exist).
   - **Tertiary Backend — DDC/CI:** Preserve the existing 400ms debounced DDC/CI queue for external monitors.
   - **Udev / Inotify Monitor:** Use `fsnotify` or Netlink udev socket to monitor `/sys/class/backlight/<device>/actual_brightness`. When external hardware keys change brightness, immediately push an updated `{"type":"display", ...}` frame to Quickshell.
2. **QML Refactoring (`Services/MatusDisplayService.qml`):**
   - Ensure slider drag suppression works seamlessly with reactive logind push frames.

---

### Phase 3: Native Wayland Gamma Control & Night Light (Zero `hyprsunset`)

#### Problem:
`MatusNightLightService.qml` supervises `hyprsunset` as a child process. `hyprsunset` can crash, requires subprocess process-table management, has no smooth color temperature fading, and adds an external package dependency.

#### Implementation Steps:
1. **Implement Wayland Gamma Ramp Client in Go (`backend/internal/nightlight/`):**
   - Connect to the Wayland display socket (`os.Getenv("WAYLAND_DISPLAY")`).
   - Bind to `zwlr_gamma_control_manager_v1` from compositor globals.
   - **Blackbody Planckian Locus Calculator:**
     - Port the CIE XYZ / sRGB Planckian locus algorithm from `DankMaterialShell/core/internal/server/wayland/gamma.go`.
     - Calculate whitepoint `(wp.r, wp.g, wp.b)` for target Kelvin temperature (1000K–10000K).
     - Generate a 16-bit RGB lookup table (`GammaRamp{Red, Green, Blue}`) of size matching `gamma_control.gamma_size`.
   - **Smooth Animated Transitions:**
     - When temperature changes (e.g. day → night), interpolate the gamma ramp over 20 steps (e.g. 300ms) by updating the gamma table smoothly instead of an abrupt step change.
   - **Graceful Cleanup:** On daemon exit or night light disable, send the identity gamma ramp (`GenerateIdentityRamp`) to restore natural screen colors.
2. **QML Refactoring (`Services/MatusNightLightService.qml`):**
   - Eliminate all references to process spawning or crash recovery.
   - Bind pure slider/schedule UI to daemon actions `"set_nightlight"` and `"get_nightlight"`.

---

### Phase 4: High-Speed Native Wayland Screencopy & Screen Snip Engine

#### Problem:
`Modules/AreaPicker/ScreenSnip/ScreenSnip.qml` and `AreaPickerOverlay.qml` freeze screens by spawning `grim -t ppm`, save to `/tmp/matushell-snip/`, and crop with `magick <ppm> -crop ... png:<cropPath>` + `wl-copy`. This creates high latency (~300ms) and disk thrashing.

#### Implementation Steps:
1. **Build `backend/internal/screenshot/` in Go:**
   - **Wayland Screencopy Protocol:** Connect to Wayland socket and bind to `zwlr_screencopy_manager_v1`, `wl_shm`, and `wl_output`.
   - **POSIX Shared Memory Buffer:** Allocate SHM buffer (`shm_open` or memfd via `syscall.SYS_MEMFD_CREATE`), `mmap` memory, and pass `wl_buffer` to `zwlr_screencopy_frame_v1.copy`.
   - **In-Memory Zero-Copy Crop:**
     - Given selection coordinates `(x, y, width, height)` and monitor scale, slice the SHM pixel buffer in memory with strided row blits.
     - Cropping duration: **<1ms**.
   - **Fast PNG Encoding & Wayland Clipboard:**
     - Encode cropped RGBA buffer directly to PNG using Go stdlib `image/png` or optimized encoder.
     - Write to Wayland clipboard using `wl_data_device_manager` (or piped to `wl-copy` in-memory with zero disk write).
     - Save to disk atomically only if requested.
2. **QML Integration (`Modules/AreaPicker/`):**
   - QML overlays focus solely on drawing the selection rectangle and UI indicators.
   - On confirmation, QML sends:
     ```json
     {"action":"snip_region","monitor":"DP-1","x":120,"y":340,"width":800,"height":600}
     ```
   - Go captures, crops, copies to clipboard, and returns `{"type":"snip_done", "data":{...}}`.
   - QML receives the event instantly and displays the thumbnail preview card with **zero capture lag**.

---

### Phase 5: Native 1-Pixel Color Picker Engine

#### Problem:
`Modules/Bar/Widgets/ColorPicker.qml` spawns `hyprpicker -a` via `Process`.

#### Implementation Steps:
1. **Add `backend/internal/colorpicker/` in Go:**
   - Leverage the `zwlr_screencopy_manager_v1` SHM engine from Phase 4 to request a 1x1 pixel region at the specified cursor position.
   - Read the 4-byte RGBA pixel directly from SHM memory.
   - Format to uppercase hex `#RRGGBB` and copy to clipboard.
2. **QML Integration (`Modules/Bar/Widgets/ColorPicker.qml`):**
   - Forward click coordinates to `pick_color` action in Go.

---

### Phase 6: Verification, Performance Benchmarks & Documentation

#### Verification Checklist:
1. **Subshell Audit:** Run `git grep "Process {"` across all QML files. Verify that 100% of remaining `Process` usages are strictly user-initiated external tools (`qalc`, `yad`).
2. **Screen Snip Latency Test:** Measure latency from selection mouse release to clipboard availability. Target: **<15ms** (down from ~300ms).
3. **Hardware Lock Accuracy:** Test Caps Lock / Num Lock toggles via physical keyboard, hotplugging a second USB keyboard, and toggling in a terminal. Verify OSD always stays synchronized.
4. **Night Light Transitions:** Verify smooth color temperature transitions without compositor stutter or leftover gamma ramps on exit.
5. **Linting & Testing:**
   - `./scripts/dev/check.sh` passes on all QML files.
   - `cd backend && make test && make vet && make build` passes with 100% test coverage for new packages.
6. **Documentation:** Update `docs/architecture/system-services.md` and `docs/architecture/unified-shell.md`.

---

## 4. Master Subsystem Comparison Table

| Feature | DankMaterialShell Reference | Proposed Matushell Implementation | Complexity & Dependencies |
| :--- | :--- | :--- | :--- |
| **Screencopy & Snip** | Pure Wayland SHM + custom C++/Go protocol wrappers | Pure Go `zwlr_screencopy` + `memfd` + `image/png` | Low / Pure Go (`golang.org/x/sys`) |
| **Night Light** | Pure Wayland `wlr-gamma-control` + Planckian LUT | Pure Go `zwlr_gamma_control` + Planckian LUT | Low / Pure Go |
| **Keyboard Locks** | `go-evdev` with `/dev/input/event*` polling | `evdev` event watcher + `/sys/class/leds` inotify fallback | Minimal / Standard Linux APIs |
| **Display Backlight**| `logind` D-Bus + sysfs + udev | `godbus` `org.freedesktop.login1` + inotify `/sys/class/backlight` | Minimal / Reuses existing `godbus` |
| **Color Picker** | 1x1 screencopy SHM sampler | Unified with Screencopy SHM engine | Zero extra dependencies |

---

## 5. Rollback Strategy & Safety Rules

- **Safe Fallback Paths:** If Wayland protocols (`wlr-screencopy` or `wlr-gamma-control`) fail to bind on non-wlroots compositors, the Go daemon must log a clear warning and fail gracefully without crashing the main metrics server or Quickshell.
- **Atomic Operations:** File outputs (screenshots, palettes) must always write to `.tmp.<pid>` and atomically `rename()` to prevent partial file reads by consumers.
- **No QML Regression:** QML services must retain defensive checks (`if (MatusDaemonService.isConnected) ...`) so that Quickshell remains interactive even during daemon restarts.
