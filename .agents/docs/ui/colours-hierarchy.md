# Surface Colour Hierarchy for Matushell (Caelestia-Aligned)

<!--
Agent Navigation Card:
- Domain: Caelestia-Aligned 6-Tier Tonal Color Hierarchy
- Primary Code Locations: `quickshell/Core/Theming.qml`, `quickshell/Core/MatusConfig.qml`
- Key Tokens: `Theming.surface` (Tone 6), `Theming.surfaceContainerLow` (Tone 10), `Theming.surfaceContainer` (Tone 12), `Theming.surfaceContainerHighest` (Tone 22), `Theming.primary`
- Related Docs: .agents/docs/ui/design-tokens.md, .agents/docs/ui/components.md, .agents/docs/ui/advanced-masking.md
- Relevant Skills: frontend-design
-->

Matushell follows the **Caelestia Shell Surface Hierarchy**, staying 100% faithful to Material 3 Expressive color token specs while optimizing for desktop shell transparency, blur, and visual contrast.

---

## 1. Core Architecture & Tonal Delta Rationale

In Matushell's surface hierarchy, **`Theming.surfaceContainerLow` (Tone 10) is ALWAYS what should be used for lowest container colours in the hierarchy** when placing container surfaces or primary cards directly onto the base shell canvas (`Theming.surface`, Tone 6).

Whenever a base container surface, primary card, popout canvas, or view rectangle rests directly on the shell's base canvas (`Theming.surface`), it MUST use `Theming.surfaceContainerLow` (scaled by `MatusConfig.appearance.layerTransparency`).

This establishes crisp contrast, visual depth, and distinct layer elevation across the entire shell:
- `Theming.surface` (Tone 6) forms the unified root shell canvas (window base, frame ring, bar/drawer background, popout extrusion base).
- `Theming.surfaceContainerLow` (Tone 10) provides the lowest container elevation step (Tone 6 → Tone 10) for cards and view panels resting on that canvas. This gives clean, subtle separation without excessive brightness over translucent desktop wallpapers.
- Nested or elevated elements inside a `surfaceContainerLow` container can then step up (`surfaceContainer` Tone 12, `surfaceContainerHigh` Tone 17, `surfaceContainerHighest` Tone 22) or drop back down to `Theming.surface` (Tone 6) to create carved, recessed cut-outs.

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
  ├─ 2. Lowest Container Tier: Primary Cards, View Canvases & Base Containers (Theming.surfaceContainerLow with layerTransparency) — Tone 10
  │    ├─ Dashboard Cards & View Canvases (DashboardHome profile & calendar, DashboardNav rail, DashboardPlaceholder, DashboardNotes, TodoList, ClockTools, ClockProgress, WeatherHero, Battery cards, MusicBackdrop)
  │    ├─ Sidebar Notifications View (SidebarContent, SidebarNotification canvas, DashboardNotifications canvas)
  │    ├─ Status Bar Widget Pills (MatusBarPillWidget.qml & Bar/Widgets/*.qml)
  │    ├─ Control Center Sections (UserSection, ConnectivitySection, MediaSection, ControlRow, QuickActionButton base)
  │    ├─ System Monitor Metric Cards (TempCard, RamDiskCard, UsagesCard)
  │    ├─ Media Player Popout (controlsContainer pill, album art placeholder)
  │    ├─ Drawers / Launcher (Launcher search field, Calculator result card, Clipboard loading placeholder)
  │    └─ Settings Hub Containers (HubSidebar.qml, HubPageBase.qml Header & Body cards)
  │
  ├─ 3. Nested Inset Rows & Cards (Theming.surface or surfaceContainer/High with layerTransparency)
  │    ├─ Control Center Device List (DeviceListRow, DeviceListHeader, DeviceListCap — Theming.surface Tone 6)
  │    ├─ Notification Grouped Cards (NotificationGroupedCard surfaceContainer body + surfaceContainerHigh connected segments & thumbnail, inset in the surfaceContainerLow view canvas)
  │    ├─ Settings Hub Rows (MatusConnectedRow / MatusConnectedRect settings rows — Theming.surface Tone 6)
  │    ├─ Settings Hub Sidebar Inactive Tabs (HubTabButton — Theming.surface Tone 6)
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
- **Tone Contrast:** 4 full tone levels below the lowest container tier `surfaceContainerLow` (Tone 10).
- **Transparency:** Scaled by `MatusConfig.appearance.baseTransparency`.
- **Detached surfaces stay on the base canvas:** Standalone floating windows (Settings Hub via `MatusFloatingWindow`, Polkit, Centered Confirm popups / Power Menu via `MatusCenteredModal`) intentionally use the same `Theming.surface` + `MatusConfig.appearance.baseTransparency` instead of Caelestia's raised `surfaceContainerLow` — this is a deliberate deviation from Caelestia so detached modals don't read as a brighter, elevated tier.

### Tier 2: Lowest Container Tier: Primary Cards, View Canvases & Base Containers (`Theming.surfaceContainerLow`)
**`Theming.surfaceContainerLow` (Tone 10) is ALWAYS what should be used for lowest container colours in the hierarchy.**
Any interactive card, view canvas, navigation rail, or primary container resting directly on a `Theming.surface` base sits at this tier.
- **Dashboard Cards & Views:** Navigation rail (`DashboardNav.qml`), profile and calendar cards (`DashboardHome.qml`), clock suite cards (`ClockTools.qml`, `ClockProgress.qml`), weather cards (`WeatherHero.qml`, `WeatherHourly.qml`), notes and todo cards (`DashboardNotes.qml`, `TodoList.qml`), music backdrop card (`MusicBackdrop.qml`), battery info cards (`BatteryInfoCard.qml`, `BatteryPowerProfileCard.qml`), and view placeholders (`DashboardPlaceholder.qml`) all use `Theming.surfaceContainerLow`.
- **Sidebar & Notifications:** Sidebar and notifications view canvases (`SidebarNotification.qml`, `DashboardNotifications.qml`, `SidebarContent.qml`) sit at `Theming.surfaceContainerLow`.
- **Settings Hub Containers:** The navigation sidebar (`HubSidebar.qml`) and page canvas cards (`HubPageBase.qml` Header & Body cards) sit at this tier resting on the Hub's `Theming.surface` window base.
- **Transparency:** Scaled by `MatusConfig.appearance.layerTransparency`.

### Tier 3: Nested Inset Rows & Cards (`Theming.surface` / `surfaceContainerHigh`)
Elements nested inside a container card either drop to `Theming.surface` (Tone 6) to create a carved, recessed cut-out effect matching the base canvas, or elevate to `surfaceContainerHigh` (Tone 17) / `surfaceContainerHighest` (Tone 22).
- **Settings Hub Rows:** All settings rows (`MatusConnectedRow`, `MatusConnectedRect`) and inactive sidebar tabs (`HubTabButton.qml`) sit at Tone 6 inside the body/sidebar.
- **Control Center & Notifications:** CC device list rows sit at Tone 6; notification grouped cards use `surfaceContainer` body + `surfaceContainerHigh` connected segments inset in the `surfaceContainerLow` view canvas.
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
| Settings Hub Sidebar & PageBase Cards | `Theming.surfaceContainerLow` | `Colours.tPalette.m3surfaceContainerLow` | Tone 10 |
| Settings Hub Rows & Inactive Tabs | `Theming.surface` | `Colours.tPalette.m3surface` | Tone 6 |
| Settings Hub Badges & Draggable Chips | `Theming.surfaceContainerHighest` | `Colours.tPalette.m3surfaceContainerHighest` | Tone 22 |
| Bar Widget Pills | `Theming.surfaceContainerLow` | `Colours.tPalette.m3surfaceContainer` | Tone 10 / Tone 12 |
| CC Sections | `Theming.surfaceContainerLow` | `Colours.tPalette.m3surfaceContainerLow` | Tone 10 |
| Dashboard Cards & Nav Rail | `Theming.surfaceContainerLow` | `Colours.tPalette.m3surfaceContainerLow` | Tone 10 |
| Sidebar & Dashboard Notifications Canvas | `Theming.surfaceContainerLow` | `Colours.tPalette.m3surfaceContainerLow` | Tone 10 |
| CC Device Rows & Detail Lists | `Theming.surface` | `Colours.tPalette.m3surface` | Tone 6 |
| Inactive Slider Track | `Theming.secondaryContainer` | `Colours.palette.m3secondaryContainer` | Accent Container |
| Hub & CC Hover Overlays & Ripples | `Theming.primary` (0.08 / 0.12) | `Colours.palette.m3primary` | Primary State Layer |
| Neutral Hover Overlay | `Theming.surfaceOn` (0.08) | `Colours.palette.m3onSurface` (0.08) | State Layer 8% |
