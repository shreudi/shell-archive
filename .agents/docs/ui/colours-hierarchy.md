# Surface Colour Hierarchy for Matushell (Caelestia-Aligned)

<!--
Agent Navigation Card:
- Domain: Caelestia-Aligned 6-Tier Tonal Color Hierarchy
- Primary Code Locations: `quickshell/Core/Theming.qml`, `quickshell/Core/MatusConfig.qml`
- Key Tokens: `Theming.surface` (Tone 6), `Theming.surfaceContainer` (Tone 12), `Theming.surfaceContainerHighest` (Tone 22), `Theming.primary`
- Related Docs: .agents/docs/ui/design-tokens.md, .agents/docs/ui/components.md, .agents/docs/ui/advanced-masking.md
- Relevant Skills: frontend-design
-->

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
  │    ├─ Status Bar Background (Background/BarBackground.qml, BarContent.qml)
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
  │    ├─ Sidebar Notifications View (surfaceContainerLow canvas rect; NotificationView tabs, header pill, action buttons, NotificationPopupCard toast) + Dashboard notifications canvas (DashboardNotifications, surfaceContainerLow)
  │    ├─ Drawers / Launcher (Launcher search field, Calculator result card, Clipboard loading placeholder)
  │    └─ Settings Hub Containers (HubSidebar.qml, HubPageBase.qml Header & Body cards)
  │
  ├─ 3. Nested Inset Rows & Cards (Theming.surface with layerTransparency) — Tone 6
  │    ├─ Control Center Device List (DeviceListRow, DeviceListHeader, DeviceListCap)
  │    ├─ Notification Grouped Cards (NotificationGroupedCard surfaceContainer body + surfaceContainerHigh connected segments & thumbnail, inset in the surfaceContainerLow view canvas)
  │    ├─ Settings Hub Rows (MatusConnectedRow / MatusConnectedRect settings rows)
  │    ├─ Settings Hub Sidebar Inactive Tabs (HubTabButton)
  │    └─ Inactive Button Base (MatusButton.qml default)
  │
  ├─ 4. Elevated Chips & Badges (Theming.surfaceContainerHighest) — Tone 22
  │    ├─ Placed Widget & Badge Chips (BarSectionLayout / AvailableWidgetFlow placed chips, WallpaperPicker floating badge pills)
  │    └─ StyleHome preview cards
  │
  ├─ 5. Expressive Sliders & Progress Track (Material 3 Expressive + Caelestia)
  │    ├─ Active track / fill: Theming.primary
  │    └─ Inactive track: Theming.secondaryContainer
  │
  └─ 6. State Layers & Interaction Overlays
       ├─ Neutral Hover Overlay: Theming.surfaceOn with 8% opacity (Theming.opacityHover)
       ├─ Neutral Press Overlay: Theming.surfaceOn with 12% opacity (Theming.opacityPress)
       └─ Active Element Hover/Press/Ripple: Theming.primaryOn or Theming.secondaryContainerOn
```

---

## 2. Elevation Stack Breakdown

### Tier 1: Base Shell Canvas (`Theming.surface`)
All root windows, edge frame rings, bar background surfaces, dock/drawer backgrounds, popout extrusion card bodies, and OSD surfaces sit directly on `Theming.surface` (Tone 6).
- **Tone Contrast:** 6 full tone levels below `surfaceContainer` (Tone 12).
- **Transparency:** Scaled by `MatusConfig.appearance.baseTransparency`.
- **Detached surfaces stay on the base canvas:** Standalone floating windows (Settings Hub via `MatusFloatingWindow`, Polkit, Centered Confirm popups / Power Menu via `MatusCenteredModal`) intentionally use the same `Theming.surface` + `MatusConfig.appearance.baseTransparency` instead of Caelestia's raised `surfaceContainerLow` — this is a deliberate deviation from Caelestia so detached modals don't read as a brighter, elevated tier.

### Tier 2: Primary Cards, Inset Trays & Widget Pills (`Theming.surfaceContainer`)
Interactive pills, section containers, search fields, and metric cards resting on a `Theming.surface` base step up to `Theming.surfaceContainer` (Tone 12).
- **Settings Hub Containers:** The navigation sidebar (`HubSidebar.qml`) and page canvas cards (`HubPageBase.qml` Header & Body cards) sit at this tier resting on the Hub's `Theming.surface` window base.
- **Transparency:** Scaled by `MatusConfig.appearance.layerTransparency`.

### Tier 3: Nested Inset Rows & Cards (`Theming.surface`)
Elements nested inside a `surfaceContainer` section (Tone 12) drop to `Theming.surface` (Tone 6) to create a carved, recessed cut-out effect matching the base canvas. This avoids translucent wallpaper wash-out and boosts text legibility.
- **Settings Hub Rows:** All settings rows (`MatusConnectedRow`, `MatusConnectedRect`) and inactive sidebar tabs (`HubTabButton.qml`) sit at this tier inside the `surfaceContainer` body/sidebar.
- **Control Center & Notifications:** CC device list rows and notification cards also sit at this tier inside their `surfaceContainer` host panels.
- **Hover States:** Elevate to `surfaceContainerHighest` (Tone 22) on mouse hover or touch press.

### Tier 4: Elevated Chips & Badges (`Theming.surfaceContainerHighest`)
Draggable/floating chips (`AvailableWidgetFlow.qml` placed chips, `WallpaperPicker.qml` badge pills) sit at Tone 22.

### Tier 5: Sliders & Expressive Accents (`Theming.secondaryContainer`)
Sliders (`MatusSlider`, `MatusWaveSlider`) use `Theming.primary` for the active track/playhead and `Theming.secondaryContainer` for the inactive track, matching Material 3 Expressive slider specs and Caelestia's `StyledSlider.qml`.

### Tier 6: State Layers (`Theming.surfaceOn` & `Theming.primary`)
Hover overlays (8%) and press ripples (12%) use `Theming.primary` on Hub and Control Center interactive rows, quick action buttons, chips, and inactive tabs (matching `MatusConnectedRow`), neutral `Theming.surfaceOn` on standard shell controls, and `Theming.primaryContainerOn` on active controls.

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
| Settings Hub Rows & Inactive Tabs | `Theming.surface` | `Colours.tPalette.m3surface` | Tone 6 |
| Settings Hub Badges & Draggable Chips | `Theming.surfaceContainerHighest` | `Colours.tPalette.m3surfaceContainerHighest` | Tone 22 |
| Bar Widget Pills | `Theming.surfaceContainer` | `Colours.tPalette.m3surfaceContainer` | Tone 12 |
| CC Sections & Dashboard Cards | `Theming.surfaceContainer` | `Colours.tPalette.m3surfaceContainer` | Tone 12 |
| Notification Panel Tab Body | `Theming.surfaceContainer` | `Colours.tPalette.m3surfaceContainer` | Tone 12 |
| CC Device Rows & Detail Lists | `Theming.surface` | `Colours.tPalette.m3surface` | Tone 6 |
| Inactive Slider Track | `Theming.secondaryContainer` | `Colours.palette.m3secondaryContainer` | Accent Container |
| Hub & CC Hover Overlays & Ripples | `Theming.primary` (0.08 / 0.12) | `Colours.palette.m3primary` | Primary State Layer |
| Neutral Hover Overlay | `Theming.surfaceOn` (0.08) | `Colours.palette.m3onSurface` (0.08) | State Layer 8% |
