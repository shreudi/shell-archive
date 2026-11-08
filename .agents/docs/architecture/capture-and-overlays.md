# Capture Tools & Dedicated Overlays (`AreaPicker`, `Lockscreen`, `Polkit`)

<!--
Agent Navigation Card:
- Domain: Screen Snip, Screen Recording, Loupe Color Picker, Session Lock, and Polkit Auth
- Primary Surfaces: `matushell:snip`, `matushell:snippreview`, `matushell:colorpicker`, `WlSessionLockSurface`, `matushell:cc:popup`, `matushell:powermenu`, `MatusFloatingWindow`
- Primary Code Locations: `quickshell/Modules/AreaPicker/`, `quickshell/Modules/Lockscreen/`, `quickshell/Modules/Polkit/`, `quickshell/Components/Overlays/`
- Key Symbols: `ScreenSnip`, `ScreenRecorder`, `ColorPicker`, `Lockscreen`, `PolkitDialogContent`, `MatusCenteredModal`, `MatusFloatingWindow`
- Related Docs: .agents/docs/architecture/unified-shell.md, .agents/docs/backend/architecture.md, .agents/docs/ui/components.md
- Relevant Skills: code-structure, backend-dev, frontend-design
-->

## 1. Overview

While standard desktop chrome (bar, dock, launcher, notifications, popouts) runs inside the single `matushell:shell` surface, specialized tools require dedicated Wayland layer surfaces or protocol locks to guarantee priority, full-screen input capture, or root authentication.

```
┌─────────────────────────────────────────────────────────────────────────────┐
│ Specialized Surfaces & Protocols                                           │
│                                                                             │
│ ┌──────────────────────┐ ┌──────────────────────┐ ┌──────────────────────┐  │
│ │ AreaPicker Subsystem │ │ Lockscreen           │ │ Polkit Auth Dialog   │  │
│ │ • ScreenSnip         │ │ • WlSessionLock      │ │ • PolkitAgent        │  │
│ │ • ScreenRecorder     │ │ • PAM Authentication │ │ • MatusCenteredModal │  │
│ │ • ColorPicker Loupe  │ │ • Battery / Media    │ │ • Password Prompt    │  │
│ └──────────────────────┘ └──────────────────────┘ └──────────────────────┘  │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## 2. AreaPicker Subsystem (`quickshell/Modules/AreaPicker`)

The AreaPicker module provides three specialized screen capture modes sharing a common selection overlay (`AreaPickerOverlay.qml`):

### 2.1 Screen Snipping (`ScreenSnip.qml` & `SnipThumbnail.qml`)
- **Pipeline:**
  1. Triggered via global shortcut (`Super+Shift+S`) or UI button.
  2. `snip_arm`: the Go daemon captures every output **once** and holds the frames in memory — these are the canonical freeze frames.
  3. Displays `AreaPickerOverlay` across all active screens (`matushell:snip`); each overlay's backdrop is its own single-shot `ScreencopyView { live: false }` — a separate grab taken when the overlay maps, not literally the daemon's held frame.
  4. Supports three modes: **Region selection** (rubber-band drag), **Window selection** (auto-snapping to Hyprland window rects), and **Fullscreen capture**.
  5. On release, the confirm sends `snip_region` with `"frozen": true` **before** tearing the overlays down: the daemon crops the held frame in memory (never a re-capture, which would race the overlay teardown into the shot and drift from the selected freeze), encodes PNG, writes to clipboard, and triggers `SnipThumbnail.qml` (`matushell:snippreview`). `snip_done` then disarms the remaining holds.
  6. The preview toast displays the snippet with quick action buttons: Save to disk, Open in image editor, Pin to screen, Copy again. `SnipThumbnail.qml` anchors opposite `notifPosition` (default bottom-left) and honors side bars via `sideBarClearance` (same-side anchors only, without re-adding the connected frame — `edgeMargin` already counts it). Window width includes that gap, otherwise the card overflows the window.

### 2.2 Screen Recording (`ScreenRecorder.qml`)
- **Pipeline:**
  1. Triggered via global shortcut (`Super+Shift+R`) or Control Center tile.
  2. User selects a capture mode (Region, Window, or Fullscreen display).
  3. Involves `backend/internal/recorder` to spawn `gpu-screen-recorder` hardware-accelerated video capture.
  4. Live recording status is broadcast over `matus.sock` with elapsed seconds, displayed in a floating indicator widget.
  5. The recorder subsystem also scans `/proc` at 1Hz and **adopts foreign `gpu-screen-recorder` sessions** it did not spawn (manual launch, another shell, or a recording surviving a daemon restart): the indicator turns on with true elapsed time (from the process's `/proc/<pid>` start time), stop sends SIGINT to the foreign pid, and no file staging/moving happens for adopted sessions. The output location is parsed from the foreign cmdline's `-o` (relative paths resolved via `/proc/<pid>/cwd`); when the session ends and the file exists, the same "Recording saved" toast with View/Folder actions fires — empty in replay-buffer mode (no `-o`).
  6. Stopping the recording saves the `.mp4` file to `~/Videos` and emits a notification toast.

### 2.3 Loupe Color Picker (`ColorPicker.qml` & `ColorPickerOverlay.qml`)
- **Pipeline:**
  1. Triggered via `Super+Shift+C` (`matushell:colorpicker`).
  2. `snip_arm` holds every output's frame; the loupe overlays magnify their own single-shot `ScreencopyView { live: false }` grabbed at overlay-map time (not the daemon's held frame).
  3. Renders a magnified GPU fragment shader loupe (`quickshell/Shaders/frag/loupe.frag`) centered under the mouse cursor.
  4. Computes live RGB, HEX, and HSL color values under the crosshairs.
  5. Clicking samples the pixel via `pick_color` with `"frozen": true` (sent before teardown) so the copied color comes from the exact loupe pixel, copies HEX to clipboard, plays an audio confirmation tone, and `color_picked` disarms the remaining holds.

---

## 3. Session Lockscreen (`quickshell/Modules/Lockscreen`)

The lockscreen is built directly against the Wayland `ext-session-lock-v1` protocol via Quickshell's `WlSessionLock` and `WlSessionLockSurface`.

### Architectural Rules
- **No PanelWindow:** The lockscreen is NOT a `PanelWindow` and does not use `WlrLayershell`. It is instantiated as a `WlSessionLockSurface` attached to each active monitor output.
- **PAM Authentication:** Integrates with PAM via `Quickshell.Services.Pam` for password verification and fingerprint support.
- **Graceful Lock:** Implements a 2-second grace period (configurable) before hard locking.
- **Subcomponents:**
  - `LockPasswordField.qml`: Material 3 expressive password input with shake animation on failure.
  - `LockPowerButton.qml`: Quick sleep, reboot, and power-off toggles.
  - `LockToast.qml`: CapsLock warnings, authentication failure feedback, and battery level notices.

---

## 4. Polkit Privilege Escalation (`quickshell/Modules/Polkit`)

Matushell provides a graphical authentication agent for system privilege escalation:

- **Agent Host:** `quickshell/Services/MatusPolkitService.qml` wraps `Quickshell.Services.Polkit.PolkitAgent`.
- **Dialog Surface:** `PolkitDialogContent.qml` embeds `MatusFloatingWindow` (a standard xdg toplevel window titled `"Authentication"`).
- **Design Rationale:** Running as an xdg toplevel window guarantees immediate focus restoration across diverse Wayland compositors and prevents layer-surface seat grab conflicts during PAM authentication.
- **Dialog Content:** Displays the requesting binary name, action description, identity selector (if multiple admin accounts exist), password entry field, and error reporting.

---

## 5. Centered Modals & Confirmation Popups

Modal dialogs that demand focused keyboard interaction and seat coordination are hosted using `quickshell/Components/Overlays/MatusCenteredModal.qml`:

| Modal | Namespace | Behavior |
| :--- | :--- | :--- |
| **Power Menu** | `matushell:powermenu` | Full-screen dim overlay, hold-to-confirm power action buttons (Lock, Sleep, Logout, Reboot, Shutdown). |
| **Confirm Popup** | `matushell:cc:popup` | Contextual confirmation popup for destructive actions (e.g. wiping clipboard history, resetting Wi-Fi networks). |

### Focus & Layer Grab Contract
- `MatusCenteredModal` sets `WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand` when opened. (Using `Exclusive` can trigger seat grab drops on compositor runtime commits).
- Closes on `Escape` key or clicking the dimmed backdrop outside the dialog bounds.
