# Matushell Build Plan

## Phase 0: Foundation & Cleanup

- [x] Git init + proper `.gitignore`
- [x] Remove any leftover DMS references in comments/naming (outside `dots/`)
- [x] Add `AGENTS.md` with coding conventions (`Matus*` prefix, module structure, lint commands)
- [x] Write `README.md` with architecture and current status
- [x] Set up `scripts/qmllint.sh` for QML validation

---

## Phase 1: Service Layer (QML-native, Hyprland-only)

Each service is a singleton that abstracts data. Designed with a clean API so swapping to Go/Rust IPC later is just replacing internals.

- [x] **1.1** `Services/HyprlandService.qml` — wrap Quickshell.Hyprland (workspaces, active window, monitors, dispatch). Centralize what WorkspaceSwitcher currently does directly.
- [x] **1.2** `Services/AudioService.qml` — PipeWire via Quickshell's built-in PulseAudio bindings or `wpctl`/`pactl`. Expose: volume, mute, sinks, sources.
- [x] **1.3** `Services/BatteryService.qml` — read `/sys/class/power_supply/` or UPower via D-Bus. Expose: percentage, charging state, icon hint.
- [x] **1.4** `Services/NetworkService.qml` — NetworkManager D-Bus via Quickshell.Io. Expose: wifi name, signal strength, wired status.
- [x] **1.5** `Services/BrightnessService.qml` — `brightnessctl` or D-Bus. Expose: brightness level.
- [x] **1.6** `Services/MprisService.qml` — Quickshell's MPRIS bindings. Expose: title, artist, album art, play/pause/next/prev.
- [x] **1.7** `Services/NotificationService.qml` — Quickshell.Notifications daemon. Expose: notifications list, actions, dismiss.
- [x] **1.8** `Services/ClipboardService.qml` — `cliphist`/`wl-clipboard` process wrapper. Expose: clipboard history, copy, clear.
- [x] **1.9** `Common/SettingsData.qml` — persistent user config via Quickshell's `PersistedJson` or a JSON file watcher. Expose: bar layout, widget preferences, keybinds.
- [x] **1.10** `Common/SessionData.qml` — session state (last player, device volumes, etc.) persisted across sessions.

---

## Phase 2: Widget Library (MD3 Components)

Reusable UI primitives. Adapt DMS patterns with `Matus*` naming and own visual flavor.

- [x] **2.1** `Widgets/MatusButton.qml` — MD3 filled/tonal/text button variants + `MatusActionButton.qml` (icon-only)
- [x] **2.2** `Widgets/MatusToggle.qml` — MD3 switch with animation (dual-mode: switch + text/description)
- [x] **2.3** `Widgets/MatusSlider.qml` — styled slider (bar-handle, value tooltip, left/right icons, wheel support)
- [x] **2.4** `Widgets/MatusTooltip.qml` — hover tooltip (Popup-based, smart positioning)
- [x] **2.5** `Widgets/MatusRipple.qml` — Material ripple touch feedback (GPU shader-based)
- [x] **2.6** `Widgets/MatusScrollbar.qml` — styled scrollbar (fade-on-hover)
- [x] **2.7** `Widgets/MatusPopout.qml` — base popout/overlay panel (dual-PanelWindow, elevation shadow, animated)
- [x] **2.8** `Widgets/MatusTextField.qml` — MD3 text input (icon, clear, password toggle)
- [x] **2.9** `Widgets/MatusBackdrop.qml` — dimmed backdrop for modals
- [x] **2.10** `Widgets/MatusCircularImage.qml` — circular avatar/image with fallback
- [x] **2.11** `Widgets/MatusElevation.qml` — shadow/elevation system (Material elevation levels)
- [x] **2.12** Update existing widgets (MatusIcon, StyledRect, ThemeToggle) to use consistent patterns

### Phase 2 Infrastructure (completed)

- [x] `Common/MatusAnim.qml` — NumberAnimation wrapper with MD3 expressive bezier curves
- [x] `Common/MatusColorAnim.qml` — ColorAnimation wrapper with MD3 expressive bezier curves
- [x] `Theme.qml` — added `expressiveCurves` and `expressiveDurations` properties
- [x] `Shaders/frag/ripple.frag` → `Shaders/qsb/ripple.frag.qsb` — compiled GLSL ripple shader
- [x] `scripts/compile-shaders.sh` — shader compilation pipeline
- [x] `Widgets/MatusStateLayer.qml` — shared hover/press/ripple/tooltip interaction primitive

---

## Phase 3: Bar Expansion

Fill the bar with useful widgets, building on services from Phase 1.

- [x] **3.1** `Modules/Bar/ClockWidget.qml` — time/date display (use existing Clock.qml singleton)
- [x] **3.2** `Modules/Bar/AudioWidget.qml` — volume icon + slider popup
- [x] **3.3** `Modules/Bar/BatteryWidget.qml` — battery icon + percentage
- [x] **3.4** `Modules/Bar/NetworkWidget.qml` — wifi/ethernet icon + name
- [x] **3.5** `Modules/Bar/BrightnessWidget.qml` — brightness icon
- [x] **3.6** `Modules/Bar/MediaWidget.qml` — now playing mini-widget
- [x] **3.7** `Modules/Bar/SystemTray.qml` — system tray via Quickshell.SystemTray (uses `IconImage` from `Quickshell.Widgets` for freedesktop icon theme resolution + text fallback)
- [x] **3.8** `Modules/Bar/ActiveWindow.qml` — focused app name in bar center
- [x] **3.9** Refactor `MatusBarContent.qml` to have configurable left/center/right sections
- [x] **3.10** `Common/SettingsData.qml` integration — let users configure which bar widgets appear and in which section
- [x] **3.11** Fix bar widget issues — icon name ligatures (Material Symbols naming), font.variableAxes for MatusIcon, right section layout, SystemTray IconImage, Theme.shadow exposure

---

## Phase 4: Core Modules (The Big Ones)

These are what make a shell feel complete.

- [ ] **4.1** `Modules/Notifications/`
  - `NotificationPopup.qml` — toast-style popup per screen
  - `NotificationCenter.qml` — scrollable history list (use MatusPopout)
- [ ] **4.2** `Modules/ControlCenter/`
  - `ControlCenter.qml` — main panel with tiles
  - Individual tiles: wifi toggle, bluetooth toggle, dnd, volume slider, brightness slider, battery detail
  - Use MatusPopout as the base
- [ ] **4.3** `Modules/OSD/`
  - `VolumeOSD.qml` — volume change indicator
  - `BrightnessOSD.qml` — brightness change indicator
  - `CapsLockOSD.qml` — caps lock state
- [ ] **4.4** `Modules/Launcher/`
  - `Launcher.qml` — search-based app launcher modal
  - `AppSearch.qml` — fuzzy search through .desktop files
  - Grid or list results view
- [ ] **4.5** `Modules/PowerMenu/`
  - `PowerMenu.qml` — suspend, reboot, shutdown, lock buttons

---

## Phase 5: Advanced Modules

Shell completeness — nice-to-haves that elevate the experience.

- [ ] **5.1** `Modules/Lock/` — lock screen (Quickshell.SessionLock)
  - `LockScreen.qml` — password entry + blur background
- [ ] **5.2** `Modules/Clipboard/` — clipboard history manager
  - `ClipboardManager.qml` — searchable history popup
- [ ] **5.3** `Modules/Calendar/` — calendar widget/panel
- [ ] **5.4** `Modules/Settings/` — settings GUI
  - `SettingsModal.qml` — tabbed settings panel
  - Theme settings, bar layout, keybinds, compositor config
- [ ] **5.5** `Modules/Dashboard/` — overview/dashboard (media, weather, system stats)
- [ ] **5.6** `Modules/Dock/` — optional application dock

---

## Phase 6: Backend Migration (Go or Rust IPC)

When ready to go beyond QML limitations.

- [ ] **6.1** Choose Go or Rust, scaffold the backend binary (`matus-daemon`)
- [ ] **6.2** Define IPC protocol (Unix socket JSON-RPC like DMS, or gRPC, or custom)
- [ ] **6.3** Move services one by one from QML to backend:
  - Start with system-level ones (brightness, notifications, clipboard, screenshot)
  - Then audio, network, bluetooth (D-Bus heavy)
- [ ] **6.4** `Common/MatusSocket.qml` — IPC client for the backend
- [ ] **6.5** CLI tool (`matus` command) for controlling the shell from terminal
- [ ] **6.6** Each QML service becomes a thin wrapper over IPC — UI code doesn't change

---

## Phase 7: Polish & Ecosystem

The cherry on top.

- [ ] **7.1** Animation system — consistent enter/exit transitions (MatusAnim.qml)
- [ ] **7.2** Wallpaper transitions (shader-based like DMS)
- [ ] **7.3** Plugin system — allow loading external QML modules
- [ ] **7.4** i18n — extract translatable strings, add translation infrastructure
- [ ] **7.5** Theme browser — browse and apply preset themes
- [ ] **7.6** Distribution packaging (PKGBUILD for Arch, etc.)
- [ ] **7.7** Custom sounds for notifications/OSD events

---

## Dependency Map

```
Phase 0 ──→ Phase 1 (Services) ──→ Phase 3 (Bar Expansion) ──→ Phase 4 (Core Modules)
          ──→ Phase 2 (Widgets) ──↗                                ──→ Phase 5 (Advanced)
                                                                    Phase 6 (Backend) ──→ Phase 7 (Polish)
```

- Phase 1 and Phase 2 can be done in parallel
- Phase 3 depends on both Phase 1 and Phase 2
- Phase 4 depends on Phase 3 (bar widgets trigger popouts/modals)
- Phase 5 depends on Phase 4
- Phase 6 can start anytime after Phase 1 (when service APIs are stable)
- Phase 7 is independent polish work
