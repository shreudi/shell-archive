# Matushell Changelog

All notable changes to the Matushell project, with design decisions and implementation context.

---

## Phase 0: Foundation & Cleanup

### Added
- Git initialized with proper `.gitignore`
- `AGENTS.md` — AI coding guide with conventions, architecture, module system
- `README.md` — project overview with current status
- `scripts/qmllint.sh` — QML linting script (handles qmllint exit code 255 for unresolved Quickshell imports)

### Design Decisions
- All custom types use `Matus*` prefix to distinguish from DMS
- Module system uses `qmldir` files: `qs.Common`, `qs.Widgets`, `qs.Modules`, `qs.Modules.Bar`, `qs.Services`
- Color pipeline: `matushell.json` (matugen output) → `MatushellColors` (loader) → `Colors` (abstraction) → `Theme` (design tokens)
- Gothic corners visual identity — `Theme.gothCornersEnabled` + `Theme.gothCornerRadius`

---

## Phase 1: Service Layer

### Added
- `Services/HyprlandService.qml` — wraps Quickshell.Hyprland for workspaces, monitors, toplevels, dispatch. Includes `workspacesForMonitor()` and `switchWorkspace()` helpers.
- `Services/AudioService.qml` — wraps Quickshell.Services.Pipewire. Exposes volume, mute, sinks, sources, output cycling. Uses PwObjectTracker for reactive updates.
- `Services/BatteryService.qml` — wraps Quickshell.Services.UPower. Multi-battery support, health reporting, time remaining, charge limit scaling via SettingsData.
- `Services/NetworkService.qml` — wraps nmcli via Process. 5s polling. WiFi signal strength, wired detection, icon logic, toggle, rescan.
- `Services/BrightnessService.qml` — wraps brightnessctl via Process. 5s polling. Set, increment, decrement. Auto-detects device on startup.
- `Services/MprisService.qml` — wraps Quickshell.Services.Mpris. Smart player resolution (playing > saved identity > first available). Position polling timer for seekbars.
- `Services/NotificationService.qml` — wraps Quickshell.Services.Notifications. Full NotificationServer with DND support, action invocation, dismiss/expire.
- `Services/ClipboardService.qml` — wraps cliphist/wl-copy via Process. History list, copy, delete entry, wipe, search.
- `Common/SettingsData.qml` — persistent user config via FileView + JsonAdapter. Stores bar position, spacing, gothic corners, bar widget layout (left/center/right sections), battery preferences, notification limits, etc.
- `Common/SessionData.qml` — runtime state persisted across sessions. Last player identity, device max volumes, OSD suppression on startup.

### Design Decisions
- Services use Quickshell native bindings where available (Pipewire, UPower, Mpris, Notifications, Hyprland)
- Fall back to Process-based tools where native bindings don't exist (brightnessctl, nmcli, cliphist)
- SettingsData uses FileView + JsonAdapter pattern (not PersistedJson) for flexibility
- Services reference SettingsData/SessionData for user preferences (battery charge limit, hidden audio devices, etc.)
- All services are singletons with clean property APIs — UI modules bind reactively

---

## Phase 2: Widget Library

### Infrastructure
- `Common/Theme.qml` — added `expressiveCurves` (9 MD3 bezier curves) and `expressiveDurations` (7 duration presets)
- `Common/MatusAnim.qml` — NumberAnimation wrapper pre-configured with MD3 expressive standard curve
- `Common/MatusColorAnim.qml` — ColorAnimation wrapper pre-configured with MD3 expressive standard curve
- `Shaders/frag/ripple.frag` — GLSL 4.50 fragment shader for GPU-accelerated ripple effect. Uses SDF-based rounded rect clipping + expanding circle with anti-aliasing.
- `Shaders/qsb/ripple.frag.qsb` — compiled shader (via `scripts/compile-shaders.sh` using `/usr/lib/qt6/bin/qsb`)
- `scripts/compile-shaders.sh` — shader build pipeline, compiles all `Shaders/frag/*.frag` → `Shaders/qsb/*.frag.qsb`

### Widgets
- `Widgets/MatusRipple.qml` — GPU shader-based expanding ripple. Calculates max radius from click point to farthest corner. Animated with MD3 expressive curves. Properties: rippleColor, cornerRadius, enableRipple. Function: trigger(x, y).
- `Widgets/MatusTooltip.qml` — Popup-based in-window tooltip. Smart side positioning (right > left > bottom > top based on space). Fade-in/out. Clamped to window bounds.
- `Widgets/MatusStateLayer.qml` — Shared interaction primitive (MouseArea). Handles hover overlay (8% opacity), press overlay (12% opacity), ripple trigger, and tooltip (400ms hover delay). Used by MatusActionButton, MatusToggle, and any interactive surface.
- `Widgets/MatusButton.qml` — Text+icon button with 3 variants (Filled, Tonal, Text). Inline state layer + ripple. Scale to 0.97 on press. Colors derived from variant per MD3 spec (Filled: primary bg + primaryOn text, Tonal: secondaryContainer + onSecondaryContainer, Text: transparent + primary).
- `Widgets/MatusActionButton.qml` — Icon-only button. Extends StyledRect. Uses MatusStateLayer for full interaction support. Built-in tooltip support.
- `Widgets/MatusToggle.qml` — Full MD3 switch. Dual-mode: bare switch or with text+description (for settings rows). Thumb grows from 20px to 24px on check. Checkmark icon fades in with scale animation. Track color transitions. EmphasizedDecel curve for thumb movement. Fires `toggleCompleted` after animation finishes.
- `Widgets/MatusSlider.qml` — DMS-style bar handle slider. Row layout: leftIcon + track + rightIcon. Track = StyledRect with fill. Handle = 4x20 bar that scales to 1.05 on hover. Value tooltip appears above handle on hover/drag. Mouse wheel support. Inline ripple on handle press. Supports `centerMinimum` mode for bidirectional sliders.
- `Widgets/MatusElevation.qml` — Shadow system using Qt's MultiEffect (layer.effect). Configurable blur, spread, offset, opacity. Used by MatusPopout for drop shadows.
- `Widgets/MatusBackdrop.qml` — Scrim overlay for modals. Animated opacity. Configurable target opacity and scrim color.
- `Widgets/MatusCircularImage.qml` — Circular clipped image with fallback color rectangle. Border outline. Uses layer.effect for clipping.
- `Widgets/MatusScrollbar.qml` — Fade-on-hover scrollbar. Appears when flickable content changes, disappears after 800ms. Thin rounded handle with minimum height. Uses DragHandler for manual scrolling.
- `Widgets/MatusTextField.qml` — MD3 text input. StyledRect base with animated border (1px → 2px on focus, color change). Left icon slot. Right buttons row (password toggle + clear). Placeholder text. Uses TextInput with selectByMouse.
- `Widgets/MatusPopout.qml` — Full dual-PanelWindow popout system. Background window captures clicks outside popup content (using Region mask). Content window has elevation shadow + animated enter/exit (opacity + scale + directional offset). Keyboard focus management (Exclusive on open, None on close). Escape to close. Timer-delayed visibility change (waits for exit animation). Positioned relative to trigger point with bar-position-aware offsets.

### Updated
- `Widgets/MatusIcon.qml` — font family changed from hardcoded `"Material Symbols Rounded"` to `Theme.iconFontFamily`
- `Widgets/ThemeToggle.qml` — replaced raw MouseArea with MatusStateLayer (gains hover/press states). Replaced ColorAnimation with MatusColorAnim. Now extends StyledRect with circular radius.
- `Widgets/StyledRect.qml` — no changes needed (already consistent)

### Design Decisions
- 3 button variants (Filled, Tonal, Text) — no Outlined or Elevated
- Shader-based ripple (not simple CSS animation) for GPU efficiency
- Separate MatusButton + MatusActionButton widgets (not combined)
- MatusStateLayer as shared interaction primitive — all interactive widgets should use it
- Popup-based tooltips (in-window, not PanelWindow) — sufficient for bar widgets
- MD3 expressive bezier curves for all animations (not simple Easing.OutCubic)
- MatusPopout adapted from DMS but simplified for Hyprland-only (no multi-compositor logic)
- Elevation uses MultiEffect (not custom shader) for shadow rendering
- Icon font: Material Symbols Rounded

---

## Phase 3: Bar Expansion

### Infrastructure
- `Common/SettingsData.qml` — added `centeringMode` ("geometric" | "index"), `widgetSpacing` (4px default). Updated `barWidgets` default layout with all new widget IDs.
- `Modules/Bar/MatusWidgetHost.qml` — dynamic widget loader/bridge. Maps widget ID strings to Component instances. Injects `parentScreen` and `section` via Binding elements. Feature-gated visibility (battery hidden when unavailable, media hidden when no player).
- `Modules/Bar/MatusBarContent.qml` — fully refactored from hardcoded layout to dynamic 3-section system driven by `SettingsData.barWidgets`. Horizontal and vertical bar orientations. Center section uses DMS-style dual centering (geometric + index modes) with deferred layout via Timer.
- `Modules/Bar/qmldir` — registered 9 new types (MatusWidgetHost, ClockWidget, ActiveWindow, BatteryWidget, NetworkWidget, BrightnessWidget, MediaWidget, AudioWidget, SystemTray).

### Bar Widgets
- `Modules/Bar/ClockWidget.qml` — time display using Clock singleton. `Theme.fontSizeLarge`, `Theme.textPrimary`.
- `Modules/Bar/ActiveWindow.qml` — focused window title from HyprlandService.activeToplevel. Elided to 250px max. Falls back to window class.
- `Modules/Bar/BatteryWidget.qml` — battery icon via `BatteryService.getBatteryIcon()` + percentage text. Color-coded: red (low), primary (charging), textSecondary (normal). Tooltip with status + time remaining.
- `Modules/Bar/NetworkWidget.qml` — network icon via `NetworkService.networkIcon` + name (WiFi SSID, ethernet device name, or "Disconnected"). Color changes based on connection state.
- `Modules/Bar/BrightnessWidget.qml` — brightness icon with 4-step range (low/medium/high/max). Mouse wheel adjusts brightness via BrightnessService. Tooltip shows current percentage.
- `Modules/Bar/MediaWidget.qml` — now playing mini widget. Shows play/pause icon + "Title — Artist". Click toggles play/pause. Mouse wheel skips tracks (up=next, down=previous/rewind). Elided to 200px max. Hidden when no MPRIS player.
- `Modules/Bar/AudioWidget.qml` — volume icon (4-step: mute/low/down/up) + MatusPopout with MatusSlider. Click opens popout with volume slider, mute toggle, and output device name. Mouse wheel adjusts volume by 5% increments. Tooltip shows volume + mute state.
- `Modules/Bar/SystemTray.qml` — system tray via `Quickshell.Services.SystemTray`. Row of tray item icons with monochrome tinting (MultiEffect). Left-click activates or opens menu. Right-click opens menu. Middle-click secondary activate. Mouse wheel sends scroll events to tray items. Uses `SystemTrayItem.display()` for context menu positioning.

### Updated
- `Modules/Bar/WorkspaceSwitcher.qml` — added `parentScreen` property. `screenName` now derives from `parentScreen.name` when available, supporting both direct and MatusWidgetHost usage patterns.
- `Common/SettingsData.qml` — added `centeringMode`, `widgetSpacing`, expanded `barWidgets` default to include all 10 widget types across 3 sections.

### Design Decisions
- **Flat widget pattern**: No base pill class (unlike DMS BasePill). Each widget is a self-contained Item using MatusIcon, Text, MatusStateLayer, StyledRect directly. Simpler, more flexible.
- **Dynamic loading**: MatusWidgetHost maps string IDs to Components. Visibility is feature-gated per widget (battery=available, media=player exists).
- **Center section centering**: Two modes adapted from DMS — geometric (center total width) and index (pin middle widget, spread outward). Controlled by `SettingsData.centeringMode`. Deferred layout via Timer for proper sizing.
- **Audio popout**: Uses MatusPopout (dual PanelWindow) with MatusSlider. Sets the pattern for future popouts in Phase 4.
- **SystemTray monochrome tinting**: Uses MultiEffect with saturation=-1 + colorization to make tray icons match the theme. Falls back to original icon if MultiEffect unavailable.
- **Right section layout**: Right section anchors to the right edge with `width: rightRow.implicitWidth` on the wrapper Item (no `layoutDirection: Qt.RightToLeft` — causes items to stack at x=0).
- **Configurable bar layout**: Users can modify `SettingsData.barWidgets` to rearrange/add/remove widgets from any section. Changes apply live.

---

## Phase 4+: See PLAN.md for full task list
