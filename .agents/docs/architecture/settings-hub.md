# Settings Hub Architecture (`quickshell/Modules/Hub`)

<!--
Agent Navigation Card:
- Domain: Desktop Settings Hub, Navigation Stack, and Page Registry
- Primary Surface: Regular xdg toplevel window via `MatusFloatingWindow` (Title: `matushell:hub`)
- Primary Code Locations: `quickshell/Modules/Hub/`, `quickshell/Modules/Hub/Pages/`, `quickshell/Modules/Hub/Components/`
- Key Singletons & Types: `HubState`, `PageRegistry`, `PageCompRegistry`, `HubPages`, `HubSidebar`
- Related Docs: .agents/docs/architecture/unified-shell.md, .agents/docs/architecture/hub-tones.md, .agents/docs/ui/components.md, .agents/docs/ui/design-tokens.md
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
| **Lifecycle** | Destroy-on-close `Loader` | Instantiated lazily on first open, destroyed (`active = false`) on `closeFinished` to free memory. |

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
Defines the 12 top-level navigation categories, icons, and status flags:
0. **Style & Theming** (`wip: false`): Theme palettes, Matugen schemes, Wallpapers, UI scaling, Font styling, Appearance.
1. **Background Widgets** (`wip: false`): Desktop canvas widgets, Clocks, Weather, At a Glance, Calendar, Todo, Notes, Timers, Resources, Media, Images, Visualiser.
2. **Status Bar** (`wip: false`): Bar Look, Widget Grouping & Styling, per-section widget layout, inline widget style selection, Dynamic Island settings, and dedicated widget subpages.
3. **Dock & Launcher** (`wip: false`): Application Dock mode, pinning, margins, previews, launcher shortcuts, and pinned apps.
4. **Lockscreen** (`wip: false`): Background blur, tint, vignette, parallax, and lockscreen widget elements.
5. **Network** (`wip: true`): Wi-Fi connections, access points, Ethernet link details.
6. **Connected Devices** (`wip: true`): Bluetooth paired devices and pairing discovery.
7. **Audio** (`wip: true`): Input/output sinks, volume levels, application streams.
8. **Services** (`wip: false`): Power Profiles, Weather, Night Light, Idle & Keep Awake, Game Mode, Screen Recording.
9. **Plugins** (`wip: true`): Community add-ons and dynamic widgets.
10. **Updates** (`wip: true`): Shell version and update notifications.
11. **User Account** (`userOnly: true`): User profile avatar, system identity, shortcuts, About Matushell.

### 2.3 Component Registry (`PageCompRegistry.qml`)
Resolves category subpages loaded inside `HubStackPage` containers:
- **Style:** `WallpaperPicker.qml` (1 — three providers: `Local`, `Wallhaven` [WIP], and `Wallpaper Engine` with dual Installed library and Steam Workshop browser modes), `WallpaperSettings.qml` (2), `ThemeSettings.qml` (3), `AppearanceSettings.qml` (4 — Shell Effects, Screen Corners, Transparency & Glass presets, Motion & Animation, Scaling & Metrics; powered by `HubToggleCard`, `HubScreenCornersIllustrator`, `HubOptionGrid`, `HubAnimationIllustrator`).
- **Background Widgets:** `BackgroundWidgetsHome.qml` root + subpages: `CookieClockSettings.qml` (1), `PixelClockSettings.qml` (2), `StackedClockSettings.qml` (3), `WeatherPillSettings.qml` (4), `WeatherCardSettings.qml` (5), `AtAGlanceSettings.qml` (6), `CalendarSettings.qml` (7), `TodoSettings.qml` (8), `NotesSettings.qml` (9), `TimersSettings.qml` (10), `ResourcesSettings.qml` (11), `MediaSettings.qml` (12), `VisualiserSettings.qml` (13), `ImagesSettings.qml` (14), `CustomTextSettings.qml` (15), `UserCardSettings.qml` (16), `StickerSettings.qml` (17), `ImageConverterSettings.qml` (18), `LyricsSettings.qml` (20).
- **Status Bar:** `BarHome.qml` root + subpages: `ClockSettings.qml` (1), `BarWeatherSettings.qml` (2), `WorkspaceSettings.qml` (3), `SystemMonitorSettings.qml` (4), `ActiveWindowSettings.qml` (5), `AudioVisualiserSettings.qml` (6), `MediaPlayerSettings.qml` (7), `PowerProfileSettings.qml` (8), `PowerMenuSettings.qml` (9), `ControlCenterSettings.qml` (10), `OsIconSettings.qml` (11), `TraySettings.qml` (12), `IslandSettings.qml` (13), `BarLookSettings.qml` (14), `WidgetStylingSettings.qml` (15), `ClockToolsSettings.qml` (16), `DashboardSettings.qml` (17).
- **Dock & Launcher:** `DockHome.qml` root.
- **Lockscreen:** `LockscreenHome.qml` root.
- **Services:** `NightLightSettings.qml`, `IdleSettings.qml`, `GamemodeSettings.qml`, `RecordingsSettings.qml`.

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

---

## 5. Tonal Theming & Chapter Tone Architecture

The Hub employs an expressive, per-chapter tonal identity derived by `HubChapters.cardTone(idx)` or `HubChapters.deriveTone(palette, isDark)`. Controls dynamically tint their accents, containers, and indicators to match the active chapter.

### 5.1 Decoupled Architecture & Explicit Cascading

To keep reusable primitives pure and decoupled from the Hub window while cleanly supporting both single-chapter views and multi-chapter views (such as search results or bento grids):

1. **Primitive Controls (`quickshell/Components/Buttons`, `Inputs`, `Sliders`)**:
   - Declare an optional `property var tone: null`.
   - Never query `QsWindow` or any global ambient singleton.
   - When `tone` is null, resolve directly to canonical `Theming` tokens (`Theming.primary`, `Theming.primaryOn`, etc.).
   - **Neutral Resting States**: Resting and inactive states (stepper buttons, inactive slider tracks, unfocused input outlines, unchecked switches) strictly use neutral Material 3 surface tiers (`Theming.surfaceContainerHighest`, `Theming.secondaryContainer`, `Theming.outline`, `Theming.surfaceVariantOn`). Chapter tone is reserved exclusively for active, focused, checked, or hovered states.

2. **Row & Container Primitives (`quickshell/Components/Rows/`)**:
   - `MatusConnectedRect`, `MatusConnectedRow`, `MatusRowLayout`, and `MatusDetailConnectedRow` resolve tone via:
     ```qml
     readonly property var effTone: root.tone ?? QsWindow.window?.currentTone ?? null
     readonly property var _hubTone: root.effTone // Backwards-compatibility alias
     ```
   - Compound rows automatically cascade `tone: root.effTone` down to their embedded controls (`MatusToggleSwitch`, `MatusSlider`, `MatusStepper`, `StyledTextInput`).

3. **Multi-Chapter Views**:
   - Views showing multiple chapters simultaneously (such as `HubSearchResultsView`) pass explicit `tone: HubChapters.cardTone(result.chapter)` to their row or card delegates, cleanly overriding the window's ambient `currentTone`.

### 5.2 Hub Surface Elevation Hierarchy

The Hub strictly adheres to a 4-tier positive surface elevation model:
- **`surface` (Tone 6)**: The window background canvas (`Hub.qml` / `MatusFloatingWindow`), scaled by `MatusConfig.appearance.baseTransparency`.
- **`surfaceContainerLow` (Tone 10)**: Lowest containers resting directly on the window (`HubSidebar.qml`, `HubPageBase.qml` Header & Body cards).
- **`surfaceContainer` (Tone 12)**: Normal containers & settings rows (`MatusConnectedRect`, `MatusConnectedRow`, `HubNavRow`, `HubTabButton`, `StyleHome` container cards), mapping to `effTone.row`.
- **`surfaceContainerHigh` (Tone 17)**: Elements nested inside normal containers (`GridTile` swatches, search fields, button backgrounds, illustrators), mapping to `effTone.well`.
- **`surfaceContainerHighest` (Tone 22)**: Elevated chips, draggable items, and floating badges, mapping to `effTone.pill`.
- **`surfaceContainerLowest` (Tone 4)**: **NOT USED**. Eliminated to prevent inverted dark cut-out holes.

### 5.3 Layer Transparency & Tinting Contract

All tinted surface tokens in `HubChapters.deriveTone()` (`row`, `well`, `frame`) wrap their derived background colors in:
```qml
Theming.withAlpha(surfaceContColor, MatusConfig.appearance.layerTransparency)
```
This ensures user-configured transparency settings apply uniformly across tinted cards and rows without producing opaque tint blowouts.
