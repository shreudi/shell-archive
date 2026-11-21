# Settings Hub Architecture (`quickshell/Modules/Hub`)

<!--
Agent Navigation Card:
- Domain: Desktop Settings Hub, Navigation Stack, and Page Registry
- Primary Surface: Regular xdg toplevel window via `MatusFloatingWindow` (Title: `matushell:hub`)
- Primary Code Locations: `quickshell/Modules/Hub/`, `quickshell/Modules/Hub/Pages/`, `quickshell/Modules/Hub/Components/`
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
- **Style:** `WallpaperPicker.qml` (1 — three providers: `Local`, `Wallhaven` [WIP], and `Wallpaper Engine` with dual Installed library and Steam Workshop browser modes), `ThemeSettings.qml` (2), `AppearanceSettings.qml` (3), `WallpaperSettings.qml` (4).
- **Background Widgets:** `BackgroundWidgetsHome.qml` root + subpages: `CookieClockSettings.qml` (1), `PixelClockSettings.qml` (2), `StackedClockSettings.qml` (3), `WeatherPillSettings.qml` (4), `WeatherCardSettings.qml` (5), `AtAGlanceSettings.qml` (6), `CalendarSettings.qml` (7), `TodoSettings.qml` (8), `NotesSettings.qml` (9), `TimersSettings.qml` (10), `ResourcesSettings.qml` (11), `MediaSettings.qml` (12), `VisualiserSettings.qml` (13), `ImagesSettings.qml` (14), `CustomTextSettings.qml` (15), `UserCardSettings.qml` (16), `StickerSettings.qml` (17), `ImageConverterSettings.qml` (18).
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

## 5. Tonal Theming & Chapter Tone Architecture (`MatusTone`)

The Hub employs an expressive, per-chapter tonal identity derived by `HubChapters.cardTone(idx)`. Controls dynamically tint their accents, containers, and indicators to match the active chapter.

### 5.1 Two-Tier Hybrid Architecture

To decouple shared reusable controls in `quickshell/Components/` from the Hub window while supporting multi-chapter views (such as search results), Matushell uses `qs.Core.MatusTone`:

```
┌────────────────────────────────────────────────────────────────────────┐
│ MatusTone (qs.Core Singleton)                                          │
│ • activeTone: Ambient tone published by Hub.qml (null when closed)     │
│ • defaultTone: Canonical Theming roles (primary, surfaceCont, etc.)    │
│ • resolve(explicitTone): override ?? activeTone ?? defaultTone         │
└──────────────────────────────────┬─────────────────────────────────────┘
                                   │
         ┌─────────────────────────┴─────────────────────────┐
         ▼                                                   ▼
┌──────────────────────────────────┐        ┌──────────────────────────────────┐
│ Single-Chapter Views             │        │ Multi-Tone Views (Search / Bento)│
│ • Caller passes tone: null       │        │ • Caller passes tone: cardTone   │
│ • effTone inherits activeTone    │        │ • effTone uses explicit override │
│ • 0 extra lines in chapter pages │        │ • Inner controls cascade tone    │
└──────────────────────────────────┘        └──────────────────────────────────┘
```

### 5.2 Component Integration Contract

Any control or row component that needs tone awareness declares:

```qml
// --- Public API ---
property var tone: null

// --- Local State ---
readonly property var effTone: root.tone ?? MatusTone.activeTone ?? MatusTone.defaultTone
readonly property var _hubTone: effTone // Backwards-compatibility alias
readonly property bool hasTone: root.tone !== null || MatusTone.activeTone !== null
```

Rules:
1. **Never read `QsWindow.window?.currentTone` directly**: Window properties break in detached dialogs, tooltips, or multi-tone views like `HubSearchResultsView`.
2. **Compound rows cascade `tone: root.effTone`**: Connected rows (`MatusToggleRow`, `MatusSliderRow`, `MatusStepperRow`, `MatusTextInputRow`) automatically pass `tone: root.effTone` to their embedded controls.
3. **Canonical fallbacks**: Because `defaultTone` mirrors standard `Theming.*` tokens 1:1, `root.effTone.acc`, `root.effTone.on`, `root.effTone.row`, etc. are always non-null, eliminating nested ternary conditionals.
