# Matushell - AI Coding Guide

## Project Overview
Matushell is a Quickshell-based Wayland desktop shell for Hyprland, using Material You (matugen) theming with a custom visual identity (gothic corners, custom palette).

**Inspired by DankMaterialShell (DMS)** — the reference project lives at `../DankMaterialShell/`. Matushell adapts DMS patterns with its own naming (`Matus*` prefix) and visual flavor. When in doubt about how to implement something, check how DMS does it, then adapt for Matushell.

## Architecture

```
shell.qml              → Entry point (ShellRoot)
Matushell.qml          → Root orchestrator (currently just MatusBar)
Common/                → Singletons + animation helpers
  Theme.qml            → Design tokens (fonts, spacing, radii, durations, colors, expressiveCurves, expressiveDurations)
  Colors.qml           → Color abstraction over MatushellColors + withAlpha()
  MatushellColors.qml  → JSON color loader + dark/light toggle
  Clock.qml            → Time/date formatting singleton
  SettingsData.qml     → Persistent user config (FileView + JsonAdapter → settings.json)
  SessionData.qml      → Runtime session state (FileView + JsonAdapter → session.json)
  MatusAnim.qml        → NumberAnimation wrapper with MD3 expressive bezier curves
  MatusColorAnim.qml   → ColorAnimation wrapper with MD3 expressive bezier curves
Widgets/               → Reusable UI primitives (15 components)
  Modules/               → Feature modules
  Bar/                 → Panel bar (MatusBar, MatusBarWindow, MatusBarContent, MatusWidgetHost, 8 bar widgets, WorkspaceSwitcher)
Services/              → Data/service singletons (8 services)
Shaders/               → GLSL shaders (ripple effect)
  frag/                → Source .frag files
  qsb/                 → Compiled .qsb files
scripts/               → Build/lint scripts
```

## Current State (as of Phase 3 complete)

**Working:**
- Bar with workspace switcher on all monitors
- 4-layer Material You theming (matugen → matushell.json → MatushellColors → Colors → Theme)
- Gothic corners on bar
- Dark/light toggle
- All 8 services functional (Hyprland, Audio, Battery, Network, Brightness, MPRIS, Notifications, Clipboard)
- Settings persistence (SettingsData + SessionData)
- Full MD3 widget library (16 widgets)
- Dynamic bar with 8 bar widgets (clock, active window, battery, network, brightness, media, audio with popout, system tray)
- Configurable bar layout via SettingsData.barWidgets (left/center/right sections)
- DMS-style dual centering for center section (geometric + index modes)

**Not yet built:**
- Core modules (Notifications UI, Control Center, OSD, Launcher, Power Menu) — Phase 4
- Advanced modules (Lock, Clipboard UI, Calendar, Settings UI, Dashboard, Dock) — Phase 5
- Backend migration (Go/Rust IPC) — Phase 6

## Module System (qmldir)

Each directory has a `qmldir` registering its QML types:

| Module | Types |
|--------|-------|
| `qs.Common` | Singletons: Colors, Theme, Clock, MatushellColors, SettingsData, SessionData. Instantiable: MatusAnim, MatusColorAnim |
| `qs.Widgets` | MatusIcon, StyledRect, ThemeToggle, MatusRipple, MatusTooltip, MatusStateLayer, MatusButton, MatusActionButton, MatusToggle, MatusSlider, MatusElevation, MatusBackdrop, MatusCircularImage, MatusScrollbar, MatusTextField, MatusPopout |
| `qs.Modules` | MatusBar |
| `qs.Modules.Bar` | MatusBar, MatusBarWindow, MatusBarContent, MatusWidgetHost, WorkspaceSwitcher, ClockWidget, ActiveWindow, BatteryWidget, NetworkWidget, BrightnessWidget, MediaWidget, AudioWidget, SystemTray |
| `qs.Services` | HyprlandService, AudioService, BatteryService, NetworkService, BrightnessService, MprisService, NotificationService, ClipboardService |

## Design Decisions (important context)

### Widget Library
- **Button variants**: Filled, Tonal, Text (3 core — no Outlined or Elevated)
- **Ripple effect**: GPU shader-based (compiled `.qsb` from `Shaders/frag/ripple.frag`). Uses `ShaderEffect` with SDF-based rounded rect clipping.
- **Ripple color**: Always uses the "on-content" color per MD3 spec (e.g. on Filled buttons ripple is `primaryOn`)
- **Button structure**: MatusButton (text+icon) and MatusActionButton (icon-only) are separate widgets
- **State layer**: MatusStateLayer is a shared MouseArea-based primitive that handles hover overlay, press overlay, ripple, and tooltip for all interactive widgets
- **Tooltip**: Popup-based (in-window), smart side positioning (right > left > bottom > top based on available space)
- **Toggle**: Full MD3 spec — thumb grows on check, checkmark icon fades in, dual-mode (bare switch + text/description)
- **Slider**: DMS-style bar handle (not circular thumb), value tooltip on hover/drag, left/right icon slots, mouse wheel support
- **Popout**: Dual-PanelWindow architecture (background window for click-outside + content window with shadow). Has elevation shadow, animated scale/opacity/offset, Escape to close.
- **Elevation**: Uses Qt's `MultiEffect` for shadow rendering (not custom shaders)
- **Icon font**: Material Symbols Rounded (`Theme.iconFontFamily`)
- **Animation curves**: MD3 expressive bezier curves via `Theme.expressiveCurves.*` (emphasized, standard, etc.)
- **Animation durations**: MD3 expressive durations via `Theme.expressiveDurations.*` (fast, normal, large, etc.)
- **Scale on press**: Buttons scale to 0.97 on press

### Services
- **HyprlandService**: Wraps `Quickshell.Hyprland` — workspaces, monitors, toplevels, dispatch
- **AudioService**: Uses `Quickshell.Services.Pipewire` (native bindings, not `wpctl` hack)
- **BatteryService**: Uses `Quickshell.Services.UPower` (native bindings)
- **BrightnessService**: Uses `brightnessctl` via `Quickshell.Io.Process` with 5s polling
- **NetworkService**: Uses `nmcli` via Process with 5s polling
- **MprisService**: Uses `Quickshell.Services.Mpris` with smart player resolution (playing > saved identity > first available)
- **NotificationService**: Uses `Quickshell.Services.Notifications` with DND support
- **ClipboardService**: Uses `cliphist`/`wl-copy` via Process
- **SettingsData**: FileView + JsonAdapter, persisted to `~/.config/Matushell/settings.json`
- **SessionData**: FileView + JsonAdapter, persisted to `~/.local/state/Matushell/session.json`

### Data Flow
```
Services expose properties → UI modules bind to them → reactive updates
SettingsData ← user config → UI reads preferences
SessionData ← runtime state → persists across shell restarts
```

## Naming Conventions
- **Prefix**: All custom types use `Matus` prefix (MatusBar, MatusIcon, MatusButton)
- **Files**: `Matus<Component>.qml` for components, `<Service>Service.qml` for services
- **Modules**: Each feature is a directory under `Modules/<FeatureName>/` with its own `qmldir`
- **Singletons**: Use `pragma Singleton` + `pragma ComponentBehavior: Bound`

## Coding Style
- No comments unless explicitly asked
- Use `readonly property` for values that shouldn't change
- Use `property alias` for exposing internal properties
- Colors go through the chain: `matushell.json` → `MatushellColors` → `Colors` → `Theme`
- Always import `qs.Common` and reference `Theme.*` for design tokens in UI code
- Use `Quickshell.Io` for process/subprocess management
- Use `Quickshell.Hyprland` for compositor integration (Hyprland only)
- Services are singletons that expose data properties; UI modules consume them
- All animations should use `MatusAnim` / `MatusColorAnim` or `Theme.expressiveDurations.*` + `Theme.expressiveCurves.*` for MD3 motion
- Use `MatusStateLayer` for all interactive surfaces (buttons, cards, tiles) — it handles hover/press/ripple/tooltip consistently
- Use `MatusRipple` directly only when building custom interaction patterns (MatusStateLayer already composes it)

## Theming
- Colors are generated by matugen from wallpaper, output to `matushell.json`
- Never hardcode colors — always use `Theme.primary`, `Colors.surface`, etc.
- Use `Colors.withAlpha(color, alpha)` or `Theme.withAlpha(color, alpha)` for transparency
- Dark/light mode toggled via `MatushellColors.toggleTheme()`
- Full color palette: primary, secondary, tertiary (each with on/container variants), surface (multiple levels), outline, error, success, warning, text (primary/secondary/hint)

## Widget Usage Patterns

### Adding a button to a module
```qml
import qs.Widgets

MatusButton {
    text: "Click me"
    iconName: "add"
    variant: MatusButton.Variant.Filled  // or .Tonal, .Text
    onClicked: doSomething()
}

MatusActionButton {
    iconName: "settings"
    buttonSize: 32
    tooltipText: "Settings"
    onClicked: openSettings()
}
```

### Adding a toggle
```qml
MatusToggle {
    text: "Dark Mode"
    description: "Switch between light and dark themes"
    checked: MatushellColors.currentTheme === "dark"
    onToggled: function(checked) { /* handle */ }
}
```

### Adding a slider
```qml
MatusSlider {
    leftIcon: "volume_down"
    rightIcon: "volume_up"
    value: AudioService.volumePercent
    minimum: 0
    maximum: 100
    onSliderValueChanged: function(newValue) { AudioService.setVolume(newValue) }
}
```

### Creating a popout panel
```qml
MatusPopout {
    id: myPopout
    popupWidth: 360
    popupHeight: 500
    content: Component {
        // your content here — use StyledRect as background, access Theme for colors
    }
    onBackgroundClicked: close()
}
```

## File Restrictions
- **DO NOT** modify anything in `dots/` directory
- **DO NOT** add comments unless explicitly requested
- **DO NOT** modify `Shaders/qsb/` files directly — edit `Shaders/frag/` source and run `scripts/compile-shaders.sh`

## Build & Lint
```bash
./scripts/qmllint.sh          # Lint all QML files
./scripts/compile-shaders.sh  # Compile GLSL shaders to .qsb
```

Quickshell runs with: `quickshell -p shell.qml` from the Matushell directory.

## Reference Project
DankMaterialShell at `../DankMaterialShell/` is the reference architecture. Key patterns to follow:
- Widget structure and MD3 compliance
- Service singleton pattern
- Popout architecture
- Theme/design token system

Do NOT copy DMS code directly — adapt patterns with Matushell naming and conventions.

## Build Plan Phases
See `PLAN.md` for the full task list. Current status:
- Phase 0: Complete
- Phase 1: Complete (all 8 services + SettingsData + SessionData)
- Phase 2: Complete (all 16 widgets + infrastructure)
- Phase 3: Complete (8 bar widgets + dynamic layout + centering + SettingsData integration)
- Phase 4-7: Not started (next: Phase 4 Core Modules)
