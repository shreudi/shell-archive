# Status Bar & Widget Architecture (`Modules/Bar`)

<!--
Agent Navigation Card:
- Domain: Top Status Bar Layout, Dynamic Widget Engine, Grouping Chrome, and Auto-Hide
- Primary Surfaces: `matushell:shell` (BarContent at z2, BarBackground at z1)
- Primary Code Locations: `Modules/Bar/BarContent.qml`, `Modules/Bar/BarBackground.qml`, `Modules/Bar/Components/`, `Modules/Bar/Widgets/`
- Key Symbols: `BarContent`, `BarBackground`, `MatusBarGroup`, `MatusBarChrome`, `MatusBarPillWidget`, `MatusBarIconWidget`, `MatusBarSection`
- Related Docs: docs/architecture/bar-popouts.md, docs/architecture/unified-shell.md, docs/ui/components.md
- Relevant Skills: code-structure, frontend-design
-->

## 1. Overview & Geometry Modes

The Status Bar renders its interactive widgets, hover hitboxes, and layout sections on the unified shell surface (`matushell:shell`, `WlrLayer.Overlay`). Visual background shapes are drawn inside `ShellBackgrounds.qml` via `BarBackground.qml`.

```
┌─────────────────────────────────────────────────────────────────────────────┐
│ Status Bar Layout Modes & Silhouettes                                       │
│                                                                             │
│ 1. Float Mode (bar.mode = "float"):                                         │
│    • Free: Continuous floating centered capsule spanning all sections      │
│      [   (Left Widgets)      (Middle Widgets)      (Right Widgets)   ]      │
│    • Isolated: 3 distinct floating islands separated by click-through gaps  │
│      [ Left Island ]            [ Middle ]            [ Right Island ]      │
│                                                                             │
│ 2. Connected Mode (bar.mode = "connected"):                                 │
│    • Waterdrop: Centered pill flush with top bezel + concave swoop fillets  │
│    • Hugging: Full-width bar merged seamlessly into the screen frame ring   │
└─────────────────────────────────────────────────────────────────────────────┘
```

### 1.1 Float Mode (`bar.mode = "float"`)
- **Free (`bar.floatStyle = "free"`):** Continuous floating capsule centered on screen. Top margin (`floatTopMargin`), bottom margin (`floatBottomMargin`), and corner radius (`floatRadius`).
- **Isolated (`bar.floatStyle = "isolated"`):** 3 independent floating islands. Left island anchors to screen left, middle island centers, right island anchors to screen right. Spaces between islands pass clicks through to desktop windows via `ShellMask`.

### 1.2 Connected Mode (`bar.mode = "connected"`)
- **Waterdrop (`bar.connectedShape = "waterdrop"`):** Centered pill flush with top screen bezel, blended into the bezel via concave flare fillets (`MatusConcavedRect`).
- **Hugging (`bar.connectedShape = "hugging"`):** Full-width status bar merged into the top edge of the screen frame ring.

---

## 2. Widget Engine & Grouping Chrome Rules

> ### ⚠️ MANDATORY RULE: Bar Widgets Hold NO Chrome of Their Own
> When creating or modifying a bar widget:
> 1. **Widgets must NEVER draw their own background pill, borders, or hover layers.**
> 2. **All slot chrome is owned exclusively by `MatusBarGroup` and `MatusBarChrome`** (the end4 grouping model).
> 3. Widget primitives MUST inherit either `MatusBarPillWidget` (for pill buttons with text/icons) or `MatusBarIconWidget` (for circular cookie icon buttons).
> 4. `MatusBarSection` automatically wraps every widget slot inside a position-aware `MatusBarGroup`.

```
┌─────────────────────────────────────────────────────────────────────────────┐
│ MatusBarSection (Repeater over layout array)                                │
│                                                                             │
│ ┌─────────────────────────────────────────────────────────────────────────┐ │
│ │ MatusBarGroup (Owns Background Pill, Hover Tint & Corner Seams)         │ │
│ │ ┌─────────────────────────────────────────────────────────────────────┐ │ │
│ │ │ Widget Instance (MatusBarPillWidget or MatusBarIconWidget)          │ │ │
│ │ │ • Interactive content only (Text, Icons, Sliders, Ripples)          │ │ │
│ │ └─────────────────────────────────────────────────────────────────────┘ │ │
│ └─────────────────────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────────────────────┘
```

### 2.1 Grouping Modes (`MatusConfig.bar.groupStyle`)
- **`"pills"` (default):** Every widget slot renders as a standalone rounded pill (`height/2`).
- **`"segmented"`:** ChromeOS-style fused pill group; inner meeting edges flatten while outer corners retain full radius.
- **`"none"`:** Unstyled slot with minimal spacing.

**Per-section styles:** `bar.unifyGroupStyle` (default `true`) masters every section with `groupStyle`; when `false`, `bar.leftGroupStyle` / `bar.middleGroupStyle` / `bar.rightGroupStyle` override per section (mirroring the group-color trio). `MatusBarSection.groupStyle` resolves the effective mode — it drives `groupSpacing`, is set on each slot's `MatusBarGroup`, and is reactively pushed (`Qt.binding` in the slot `Loader.onLoaded`, duck-typed on a `groupStyle` property) into style-aware widgets (`MatusBarIconWidget`, `OsIcon`) so their own chrome flattening stays correct in mixed configs.

---

## 3. Dynamic Widget Catalog (`Modules/Bar/Widgets/`)

Widgets are represented by ID strings stored in layout arrays in `MatusConfig.bar` (`leftLayout`, `middleLayout`, `rightLayout`):

```qml
// Dynamic resolution in Modules/Bar/BarContent.qml
function getWidgetUrl(widgetId) {
    const formatted = widgetId.charAt(0).toUpperCase() + widgetId.slice(1);
    return Qt.resolvedUrl("Widgets/" + formatted + ".qml");
}
```

| Widget ID | Component File | Description |
| :--- | :--- | :--- |
| `"workspaces"` | `Widgets/Workspaces.qml` | Workspace pager supporting `"gnome"` dots and `"material"` morphing shapes |
| `"materialWorkspaces"` | `Widgets/MaterialWorkspaces.qml` | Standalone M3 shape morphing workspace pager |
| `"clock"` | `Widgets/Clock.qml` | Clock with date, 12h/24h formats, material pill or Google Pixel digits (triggers Dashboard) |
| `"clockTools"` | `Widgets/ClockTools.qml` | Quick status & trigger buttons for Active Alarms, Timers, and Stopwatch (triggers Dashboard tools) |
| `"controlCenterToggle"` | `Widgets/ControlCenterToggle.qml` | Control Center toggle button with quick status indicators |
| `"mediaPlayer"` | `Widgets/MediaPlayer.qml` | Track title, artist, playback controls, and wave progress |
| `"monitors"` | `Widgets/SystemMonitor.qml` | CPU, RAM, GPU, and temperature meters (ring or liquid meters) |
| `"notes"` | `Widgets/Notes.qml` | Quick notes toggle button (triggers Dashboard notes view) |
| `"powerProfileToggle"` | `Widgets/PowerProfileToggle.qml` | Power profile toggle (performance, balanced, power-saver) |
| `"powerMenuToggle"` | `Widgets/PowerMenuToggle.qml` | Centered power modal toggle |
| `"notificationToggle"` | `Widgets/NotificationToggle.qml` | Notification panel toggle with DND badge and unread counter |
| `"systemTray"` | `Widgets/SystemTray.qml` | SNI system tray icons with compact collapse/expand |
| `"weather"` | `Widgets/Weather.qml` | Temperature pill with Open-Meteo weather condition icon (triggers Dashboard weather) |
| `"audioVisualiser"` | `Widgets/AudioVisualiser.qml` | Compact status bar CAVA frequency visualizer pill |
| `"colorPicker"` | `Widgets/ColorPicker.qml` | Quick-trigger button for Loupe Color Picker overlay |
| `"idleToggle"` | `Widgets/IdleToggle.qml` | Keep-awake / Wayland idle inhibitor toggle button |
| `"osIcon"` | `Widgets/OsIcon.qml` | Distro logo pill button (quick launcher or menu trigger) |
| `"settingsToggle"` | `Widgets/SettingsToggle.qml` | Settings Hub window launcher |
| `"themeToggle"` | `Widgets/ThemeToggle.qml` | Dark/light theme mode and wallpaper picker toggle |
| `"wallpaperToggle"` | `Widgets/WallpaperToggle.qml` | Wallpaper switcher quick action |
| `"dotSpacer"` | `Widgets/DotSpacer.qml` | Decorative dot separator |
| `"verticalSpacer"` | `Widgets/VerticalSpacer.qml`| Flexible expanding spacer |

> *Note on Dashboard:* The multi-view Dashboard popout is toggled with view arguments from `Clock.qml`, `ClockTools.qml`, `Notes.qml`, and `Weather.qml` via `MatusOverlays.toggleDashboard(tab)`.

---

## 4. Bar Popout Integration

All drop-down panels, control center, dashboards, and popouts anchored to the status bar are governed by the **Bar Popout Architecture**.

👉 **For the complete Bar Popout specification, see [bar-popouts.md](bar-popouts.md)** covering:
- The two-part render contract (Content at z3 vs Background Blur at z1).
- Connected vs Float popout modes and concave flare fillets.
- Horizontal anchoring mathematics (`computeTargetX()`, section alignment, safe margins).
- Pending-bar-reveal parking when auto-hide is active.
- Sub-panel lifecycle tiers and `MatusDetailHost` warm detail viewports.

---

## 5. Auto-Hide & Hover Zones

The bar supports three auto-hide modes (`MatusConfig.bar.autoHide`):
- `"off"`: Always visible, reserves exclusive tiling space.
- `"always"`: Slides up to retract; reveals when cursor enters hover zone.
- `"smart"`: Stays visible on empty workspaces; slides up when application windows or special workspaces are present.

### Three Non-Overlapping Hover Zones
1. **`topHoverArea` (z: 9999):** Thin top bezel strip catching cursor entry without overlapping widgets.
2. **`contentHoverZone`:** Covers active widget area; tracks sliding translateY.
3. **`bottomHoverArea`:** Buffer zone below bar preventing accidental retraction during click interactions.
