# Settings Hub Architecture (`quickshell/Modules/Hub`)

<!--
Agent Navigation Card:
- Domain: Desktop Settings Hub, Navigation Stack, and Page Registry
- Primary Surface: Regular xdg toplevel window via `MatusFloatingWindow` (Title: `matushell:hub`)
- Primary Code Locations: `quickshell/Modules/Hub/`, `quickshell/Modules/Hub/Pages/`, `quickshell/Modules/Hub/quickshell/Components/`
- Key Singletons & Types: `HubState`, `PageRegistry`, `PageCompRegistry`, `HubPages`, `HubSidebar`
- Related Docs: .agents/docs/architecture/unified-shell.md, .agents/docs/ui/components.md, .agents/docs/ui/design-tokens.md
- Relevant Skills: code-structure, frontend-design
-->

## 1. Overview & Window Contract

The **Settings Hub** is Matushell's desktop configuration center. Unlike panels and popouts that live in the unified `matushell:shell` layer surface, the Hub is a standalone **xdg toplevel window** backed by `quickshell/Components/Overlays/MatusFloatingWindow.qml`.

```
┌─────────────────────────────────────────────────────────────────────────────┐
│ MatusFloatingWindow (matushell:hub)                                         │
│                                                                             │
│ ┌───────────────────────┐ ┌───────────────────────────────────────────────┐ │
│ │ HubSidebar            │ │ HubPages (StackView / Dynamic Page Loader)    │ │
│ │ • Search & Quick Jump │ │                                               │ │
│ │ • Categories:         │ │ Active Page (e.g. Style, Panels, Services)     │ │
│ │   - Style             │ │ ┌───────────────────────────────────────────┐ │ │
│ │   - Panels            │ │ │ Page Home (Connected Row Settings Cards)  │ │ │
│ │   - Services          │ │ │   ┌─────────────────────────────────────┐ │ │ │
│ │   - Background        │ │ │   │ MatusToggleRow / MatusSliderRow     │ │ │ │
│ │   - User / About      │ │ │   └─────────────────────────────────────┘ │ │ │
│ │                       │ │ └───────────────────────────────────────────┘ │ │
│ │ • Window Controls     │ │   ▲ Push / Pop Subpage                        │ │
│ │   (Float/Tile/Close)  │ │   ▼ (Wallpaper Picker, Widget Settings, etc.) │ │
│ └───────────────────────┘ └───────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────────────────────┘
```

### Window Characteristics

| Property | Value | Purpose |
| :--- | :--- | :--- |
| **Window Class / Title** | `matushell:hub` | Matched by Hyprland window rules in `dots/hypr/shell/matus.lua`. |
| **Default Dimensions** | `1190 x 740` px (min: `960 x 640` px) | Room for two-column sidebar + content card layouts. |
| **Floating Mode Tracking** | Hyprland `changefloatingmode` | Captures window address via `openwindow` event to synchronize the float/tile toggle button. |
| **Lifecycle** | `MatusDestroyableLoader` | Instantiated lazily on first open, destroyed after closing to free memory. |

---

## 2. Navigation Architecture (`HubState`, `PageRegistry`, `PageCompRegistry`)

The Hub separates page metadata, component resolution, and runtime navigation state across three dedicated files:

### 2.1 Navigation State (`HubState.qml`)
Tracks the active top-level category index and a LIFO stack of subpage indices:
- `currentPageIdx`: Active category index in `PageRegistry`.
- `subPageIdxStack`: Array of open sub-view IDs for deep navigation.
- `openSubPage(idx)`: Pushes a subpage ID to the navigation stack.
- `popSubPage()`: Returns to the parent view.
- `resetSubPages()`: Clears the subpage stack to return home immediately.

### 2.2 Category & Page Registry (`PageRegistry.qml`)
Defines the 9 top-level navigation categories, icons, and status flags:
0. **Style & Theming** (`wip: false`): Theme palettes, Matugen schemes, Wallpapers, UI scaling, Font styling, Appearance.
1. **Network** (`wip: true`): Wi-Fi connections, access points, Ethernet link details.
2. **Connected Devices** (`wip: true`): Bluetooth paired devices and pairing discovery.
3. **Audio** (`wip: true`): Input/output sinks, volume levels, application streams.
4. **Panels** (`wip: false`): Status bar layout, widgets, Drawers & Dock, OSD behaviors, System Tray.
5. **Services** (`wip: false`): Power Profiles, Weather, Night Light, Idle & Keep Awake, Game Mode, Screen Recording.
6. **Plugins** (`wip: true`): Community add-ons and dynamic widgets.
7. **Updates** (`wip: true`): Shell version and update notifications.
8. **User Account** (`userOnly: true`): User profile avatar, system identity, shortcuts, About Matushell.

### 2.3 Component Registry (`PageCompRegistry.qml`)
Resolves category subpages loaded inside `HubStackPage` containers:
- **Panels:** `BarSubView.qml`, `ClockSettings.qml`, `DockSettings.qml`, `TraySettings.qml`, `WorkspaceSettings.qml`, `SystemMonitorSettings.qml`, `BarWeatherSettings.qml`, `AudioVisualiserSettings.qml`.
- **Services:** `NightLightSettings.qml`, `IdleSettings.qml`, `GamemodeSettings.qml`, `RecordingsSettings.qml`.
- **Style:** `WallpaperPicker.qml`, `ThemeSettings.qml`, `AppearanceSettings.qml`, `BackgroundWidgetsSettings.qml`.

---

## 3. Deep Linking API

Other shell components trigger the Hub to open directly into specific subpages by emitting signals on `MatusOverlays`:

```qml
// Deep link into Wallpaper Picker from bar widget, launcher, or shortcut
MatusOverlays.toggleWallpaperPicker();

// Deep link into Background Widget Config from canvas settings handle
MatusOverlays.toggleWidgetSettings();
```

---

## 4. Settings Row Components Integration

Hub pages compose reusable connected settings rows from `quickshell/Components/Rows/`:

| Component | Visual Pattern | Usage |
| :--- | :--- | :--- |
| `MatusToggleRow` | Clickable card with animated switch | Boolean preferences (e.g. Auto-hide bar, blur effects) |
| `MatusSliderRow` | Inline title + M3 slider + reset button | Continuous numeric values (e.g. UI scaling, volume, radii) |
| `MatusStepperRow` | Stepper buttons (`-` / `+`) with label | Discrete integer counts (e.g. CAVA bars, icon sizes) |
| `MatusTextInputRow`| Text input field with reset-to-default | String config (e.g. custom date formats, command lines) |
| `MatusConnectedRow`| Connected button group styling | Grouped segmented option cards |
