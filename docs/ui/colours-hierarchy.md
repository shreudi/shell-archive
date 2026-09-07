# Surface Colour Hierarchy for Matushell (Caelestia-Aligned)

Matushell follows the **Caelestia Shell Surface Hierarchy**, staying 100% faithful to Material 3 Expressive color token specs while optimizing for desktop shell transparency, blur, and visual contrast.

---

## 1. Core Architecture & Tonal Delta Rationale

In standard Material 3 (dark mode), `surfaceContainerLow` (Tone 10) and `surfaceContainer` (Tone 12) differ by only 2 tone levels. When rendered as semi-transparent, blurred layer-shell windows over dynamic wallpapers, this 2-tone delta collapses into a muddy, unreadable grey soup with zero edge definition.

To establish crisp contrast, visual depth, and distinct layer elevation across the entire shell rice, Matushell maps surfaces following Caelestia's dual-tier palette model:

```
Desktop / Wallpaper
  │
  ├─ 1. Unified Shell Base Canvas (Theming.surface with baseTransparency) — Tone 6
  │    ├─ Screen Frame Ring (ShellBackgrounds.qml)
  │    ├─ Status Bar Background (BarBackground.qml, BarContent.qml)
  │    ├─ Drawer / Dock Background (DrawerBackground.qml, DockPreviewBackground.qml)
  │    ├─ Popout Extrusion Base (BarPopoutBackground.qml: floating card & connected body)
  │    ├─ OSD Backgrounds (OsdProgress.qml, OsdText.qml)
  │    ├─ Media Player Backdrop Overlay (MediaPlayer.qml)
  │    ├─ Settings Hub Window (Hub.qml / MatusFloatingWindow.qml)
  │    └─ Centered Modals & Polkit (MatusCenteredModal.qml, MatusConfirmPopup.qml, PowerMenu.qml)
  │
  ├─ 2. Primary Cards, Sections & Bar Pills (Theming.surfaceContainer with layerTransparency) — Tone 12
  │    ├─ Status Bar Widget Pills (MatusBarPillWidget.qml & Bar/Widgets/*.qml)
  │    ├─ Control Center Sections (UserSection, ConnectivitySection, MediaSection, ControlRow, QuickActionButton base)
  │    ├─ Dashboard Cards (DashboardHome profile & calendar, DashboardNav rail, DashboardPlaceholder)
  │    ├─ System Monitor Metric Cards (TempCard, RamDiskCard, UsagesCard)
  │    ├─ Media Player Popout (controlsContainer pill, album art placeholder)
  │    ├─ Notification Panel (NotificationPanel tabBody, header pill, action buttons, NotificationPopupCard toast)
  │    ├─ Drawers / Launcher (Launcher search field, Calculator result card, Clipboard loading placeholder)
  │    └─ Settings Hub Containers (HubSidebar.qml, HubPageBase.qml Header & Body cards)
  │
  ├─ 3. Nested Elevated Rows & Detail Cards (Theming.surfaceContainerHigh / surfaceContainerHighest) — Tone 17 / 22
  │    ├─ Control Center Device List (DeviceListRow, DeviceListHeader, DeviceListCap)
  │    ├─ Notification Panel Cards (NotificationPanelCard inside tabBody)
  │    ├─ Settings Hub Rows & Primary Cards (MatusConnectedRow / MatusConnectedRect settings rows, StyleHome preview & colour cards, WallpaperPicker cards)
  │    ├─ Placed Widget & Badge Chips (BarWidgetPicker placed chips, WallpaperPicker floating badge pills)
  │    └─ Inactive Button Base (MatusButton.qml default)
  │
  ├─ 4. Expressive Sliders & Progress Track (Material 3 Expressive + Caelestia)
  │    ├─ Active track / fill: Theming.primary
  │    └─ Inactive track: Theming.secondaryContainer
  │
  └─ 5. State Layers & Interaction Overlays
       ├─ Neutral Hover Overlay: Theming.surfaceOn with 8% opacity (Theming.opacityHover)
       ├─ Neutral Press Overlay: Theming.surfaceOn with 12% opacity (Theming.opacityPress)
       └─ Active Element Hover/Press/Ripple: Theming.primaryOn or Theming.secondaryContainerOn
```

---

## 2. Elevation Stack Breakdown

### Tier 1: Base Shell Canvas (`Theming.surface`)
All root windows, edge frame rings, bar background surfaces, dock/drawer backgrounds, popout extrusion card bodies, and OSD surfaces sit directly on `Theming.surface` (Tone 6).
- **Tone Contrast:** 6 full tone levels below `surfaceContainer` (Tone 12).
- **Transparency:** Scaled by `MatusConfig.baseTransparency`.
- **Detached surfaces stay on the base canvas:** Standalone floating windows (Settings Hub via `MatusFloatingWindow`, Polkit, Centered Confirm popups / Power Menu via `MatusCenteredModal`) intentionally use the same `Theming.surface` + `MatusConfig.baseTransparency` instead of Caelestia's raised `surfaceContainerLow` — this is a deliberate deviation from Caelestia so detached modals don't read as a brighter, elevated tier.

### Tier 2: Primary Cards, Inset Trays & Widget Pills (`Theming.surfaceContainer`)
Interactive pills, section containers, search fields, and metric cards resting on a `Theming.surface` base step up to `Theming.surfaceContainer` (Tone 12).
- **Settings Hub Containers:** The navigation sidebar (`HubSidebar.qml`) and page canvas cards (`HubPageBase.qml` Header & Body cards) sit at this tier resting on the Hub's `Theming.surface` window base.
- **Transparency:** Scaled by `MatusConfig.layerTransparency`.

### Tier 3: Nested Elevated Rows & Cards (`Theming.surfaceContainerHigh` / `surfaceContainerHighest`)
Elements grouped inside a `surfaceContainer` section step up further to `surfaceContainerHigh` (Tone 17), elevating to `surfaceContainerHighest` (Tone 22) on mouse hover or touch press.
- **Settings Hub Rows & Cards:** All settings rows (`MatusConnectedRow`, `MatusConnectedRect`), preview cards (`StyleHome.qml` wallpaper & color cards, `WallpaperPicker.qml` cards), and draggable/floating chips (`BarWidgetPicker.qml` placed chips, `WallpaperPicker.qml` badge pills) sit at this tier above the `surfaceContainer` body canvas.

### Tier 4: Sliders & Expressive Accents (`Theming.secondaryContainer`)
Sliders (`MatusSlider`, `MatusWaveSlider`) use `Theming.primary` for the active track/playhead and `Theming.secondaryContainer` for the inactive track, matching Material 3 Expressive slider specs and Caelestia's `StyledSlider.qml`.

### Tier 5: State Layers (`Theming.surfaceOn`)
Hover overlays (8%) and press ripples (12%) use neutral `Theming.surfaceOn` on standard items, while active/accented controls use `Theming.primaryOn` or `Theming.secondaryContainerOn`.

---

## 3. Reference Comparison Matrix

| Shell Component | Matushell Token | Caelestia Reference (`caelestia-dots/shell`) | M3 Expressive Tone |
|-----------------|-----------------|---------------------------------------------|--------------------|
| Frame Ring & Bar Background | `Theming.surface` | `Colours.tPalette.m3surface` | Tone 6 |
| Popout Base Shape (Float & Connected) | `Theming.surface` | `Colours.tPalette.m3surface` | Tone 6 |
| Drawer & Dock Background | `Theming.surface` | `Colours.tPalette.m3surface` | Tone 6 |
| OSD Background | `Theming.surface` | `Colours.tPalette.m3surface` | Tone 6 |
| Settings Hub Window (deliberate deviation) | `Theming.surface` | `Colours.tPalette.m3surface` | Tone 6 |
| Settings Hub Sidebar & PageBase Cards | `Theming.surfaceContainer` | `Colours.tPalette.m3surfaceContainer` | Tone 12 |
| Settings Hub Rows & Preview Cards | `Theming.surfaceContainerHigh` | `Colours.tPalette.m3surfaceContainerHigh` | Tone 17 |
| Settings Hub Badges & Draggable Chips | `Theming.surfaceContainerHighest` | `Colours.tPalette.m3surfaceContainerHighest` | Tone 22 |
| Bar Widget Pills | `Theming.surfaceContainer` | `Colours.tPalette.m3surfaceContainer` | Tone 12 |
| CC Sections & Dashboard Cards | `Theming.surfaceContainer` | `Colours.tPalette.m3surfaceContainer` | Tone 12 |
| Notification Panel Tab Body | `Theming.surfaceContainer` | `Colours.tPalette.m3surfaceContainer` | Tone 12 |
| CC Device Rows & Detail Lists | `Theming.surfaceContainerHigh` | `Colours.tPalette.m3surfaceContainerHigh` | Tone 17 |
| Inactive Slider Track | `Theming.secondaryContainer` | `Colours.palette.m3secondaryContainer` | Accent Container |
| Neutral Hover Overlay | `Theming.surfaceOn` (0.08) | `Colours.palette.m3onSurface` (0.08) | State Layer 8% |
