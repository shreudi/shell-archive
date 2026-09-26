# Settings Hub Architecture (`Modules/Hub`)

<!--
Agent Navigation Card:
- Domain: Desktop Settings Hub, Navigation Stack, and Page Registry
- Primary Surface: Regular xdg toplevel window via `MatusFloatingWindow` (Title: `matushell:hub`)
- Primary Code Locations: `Modules/Hub/`, `Modules/Hub/Pages/`, `Modules/Hub/Components/`
- Key Singletons & Types: `HubState`, `PageRegistry`, `PageCompRegistry`, `HubPages`, `HubSidebar`
- Related Docs: docs/architecture/unified-shell.md, docs/ui/components.md, docs/ui/design-tokens.md
-->

## 1. Overview & Window Contract

The **Settings Hub** is Matushell's desktop configuration center. Unlike panels and popouts that live in the unified `matushell:shell` layer surface, the Hub is a standalone **xdg toplevel window** backed by `Components/Overlays/MatusFloatingWindow.qml`.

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
Defines top-level navigation tabs, categories, icons, and labels:
1. **Style:** Theme palettes, Matugen schemes, Wallpapers, UI scaling, Font styling.
2. **Panels:** Status bar layout, widgets, Drawers & Dock, OSD behaviors.
3. **Services:** Network, Bluetooth, Audio, Power Profiles, Weather, Night Light.
4. **Background:** Background canvas widgets, Grid snapping, CAVA visualiser settings.
5. **User / System:** User profile avatar, system identity, shortcuts, About Matushell.

### 2.3 Component Registry (`PageCompRegistry.qml`)
Maps numeric subpage IDs to concrete QML component paths to avoid unconditional startup compilation:
- ID `1`: `Pages/Style/Subpages/WallpaperPicker.qml`
- ID `2`: `Pages/Panels/Subpages/BarWidgetConfig.qml`
- ID `3`: `Pages/Services/Subpages/BluetoothManager.qml`
- ID `4`: `Pages/Background/Subpages/BackgroundWidgetsSettings.qml`

---

## 3. Deep Linking API

Other shell components can trigger the Hub to open directly into specific subpages:

```qml
// Deep link into Wallpaper Picker from bar widget or shortcut
MatusOverlays.hubWindow.toggleWallpaperPicker();

// Deep link into Background Widget Config from canvas settings handle
MatusOverlays.hubWindow.toggleWidgetSettings();
```

---

## 4. Settings Row Components Integration

Hub pages compose reusable connected settings rows from `Components/Rows/`:

| Component | Visual Pattern | Usage |
| :--- | :--- | :--- |
| `MatusToggleRow` | Clickable card with animated switch | Boolean preferences (e.g. Auto-hide bar, blur effects) |
| `MatusSliderRow` | Inline title + M3 slider + reset button | Continuous numeric values (e.g. UI scaling, volume, radii) |
| `MatusStepperRow` | Stepper buttons (`-` / `+`) with label | Discrete integer counts (e.g. CAVA bars, icon sizes) |
| `MatusTextInputRow`| Text input field with reset-to-default | String config (e.g. custom date formats, command lines) |
| `MatusConnectedRow`| Connected button group styling | Grouped segmented option cards |
