# Matushell

A custom desktop shell for [Hyprland](https://hyprland.org/), built with [Quickshell](https://quickshell.outfoxxed.me/) and QML. Designed around Material Design 3 theming with automatic wallpaper-based color generation via [Matugen](https://github.com/InioX/matugen).

## Features

### Status Bar
A floating top bar with three sections:
- **Left** — Workspace indicator (Hyprland workspace list)
- **Center** — Clock, date, and weather widget
- **Right** — Theme toggle, control center toggle, and settings gear

### Control Center
A popup panel triggered from the bar with:
- Network Wi-Fi toggle with expandable connection details
- Bluetooth toggle with expandable device details
- Volume, microphone, and brightness sliders
- Quick link to Settings

### Settings Panel
A centered modal panel for configuration:
- Tooltip display mode (hover vs. click-to-show)
- Control center expand behavior (simultaneous vs. exclusive)
- Weather location (auto-detect by IP or manual city name)
- Dark/light theme toggle

### On-Screen Display (OSD)
Volume and brightness overlay triggered by keyboard shortcuts:
- Animated pill with icon, progress bar, and percentage
- Auto-hides after 1.5 seconds
- Uses Hyprland global shortcuts (`XF86Audio*`, `XF86MonBrightness*`)

### Weather
- Powered by [wttr.in](https://wttr.in/) (free, no API key)
- Auto-detects location by IP, or use a custom city name
- Rich tooltip on hover/click showing condition, humidity, wind, and feels-like temperature
- 10-minute auto-refresh

## Theming

Matushell uses **Material Design 3** color tokens generated from your wallpaper via Matugen. Colors are written to `matushell.json` and read at runtime by the `Theming` singleton.

All UI components reference centralized design tokens:
- **Colors** — `Theming.primary`, `Theming.surface`, `Theming.surfaceContainer`, etc.
- **Typography** — `Theming.fontFamily` (Google Sans), `Theming.fontFamilyIcon` (Material Symbols Rounded)
- **Spacing** — `Theming.spacingSm` (4), `Theming.spacing` (8), `Theming.spacingMd` (12)
- **Radius** — `Theming.radius` (12), `Theming.radiusLg` (20), `Theming.radiusPill` (999)
- **Animation** — `Theming.motionCurveFastSpatial`, `Theming.motionDurationFastSpatial` (350ms), `Theming.plainDuration*`, `Theming.plainEasing*` tokens

Dark and light themes are auto-detected from the generated palette, with a manual override toggle in Settings.

## Architecture

```
Matushell/
├── Core/               # Global singletons — qs.Core
│   ├── Theming.qml     # Color tokens, typography, spacing, animation tokens
│   ├── MatusConfig.qml # Persistent user settings (JSON-backed)
│   └── MatusLogger.qml # Structured logging with tags
├── Services/           # System service singletons
│   ├── MatusAudioService.qml
│   ├── MatusBluetoothService.qml
│   ├── MatusCpuService.qml
│   ├── MatusDisplayService.qml
│   ├── MatusMemoryService.qml
│   ├── MatusNetworkService.qml
│   └── MatusWeatherService.qml
├── Components/         # Shared reusable UI building blocks — qs.Components
│   ├── MatusIconButton.qml
│   ├── MatusControlRow.qml
│   ├── MatusSliderRow.qml
│   ├── MatusTooltip.qml
│   ├── MatusOsd.qml
│   └── MatusPanelAnimation.qml
├── Shaders/            # GLSL fragment shaders (compiled to .qsb)
├── Modules/
│   ├── Bar/            # Status bar panel
│   │   └── Widgets/    # Bar-specific widgets
│   ├── ControlCenter/  # Control center popup panel
│   │   └── Widgets/    # Network/Bluetooth detail panels
│   ├── Osd/            # On-screen display
│   └── Settings/       # Settings modal panel
├── dots/               # Hyprland config snippets and Matugen config
├── scripts/            # Build, lint, and test scripts
└── shell.qml           # Entry point
```

Design principles:
- **Bottom-up** — small, composable primitives first, compose into modules
- **`Matus` prefix** — all custom types are namespaced
- **Explicit data flow** — service singletons, no implicit globals
- **Shared `Components/`** — reusable across modules; module-specific widgets stay in `modules/*/Widgets/`
- **Wayland namespaces** — all panels use `matushell:<component>` via `WlrLayershell.namespace`, with Hyprland layer rules (blur, no_anim, ignore_alpha) applied via `dots/hypr/conf/rules-matus.conf`

## Setup

### Dependencies
- [Quickshell](https://quickshell.outfoxxed.me/) (QML shell framework)
- [Hyprland](https://hyprland.org/) (Wayland compositor)
- [Matugen](https://github.com/InioX/matugen) (Material You color generator)
- `google-sans` font (or change `Theming.fontFamily`)
- `material-symbols-rounded` font (or change `Theming.fontFamilyIcon`)

### Installation
Clone into your Quickshell config directory:
```bash
git clone ~/.config/quickshell/Matushell
```

Run with Quickshell:
```bash
quickshell -p ~/.config/quickshell/Matushell
```

### Hyprland Integration
Add the Matushell keybinds and layer rules to your Hyprland config:
```bash
# Include Matushell keybinds and layer rules
source = ~/.config/quickshell/Matushell/dots/hypr/conf/binds-matus.conf
source = ~/.config/quickshell/Matushell/dots/hypr/conf/rules-matus.conf
```

### Theme Generation
Set up Matugen to generate colors for Matushell. See `dots/matugen/config.toml` for the template configuration — colors are written to both `matushell.json` (local) and the Quickshell cache path.

## Scripts

| Script | Purpose |
|--------|---------|
| `scripts/fix.sh` | Auto-fix formatting (`qmlformat`) and convention violations |
| `scripts/check.sh` | Check formatting and conventions without fixing |
| `scripts/compile-shaders.sh` | Compile GLSL `.frag` shaders to `.qsb` |
| `scripts/test-shortcuts.sh` | Test all registered global shortcuts |
| `scripts/install-deps.sh` | Install all Arch Linux dependencies (pacman + AUR) |

## License

Licensed under the [GNU General Public License v3.0](LICENSE).
