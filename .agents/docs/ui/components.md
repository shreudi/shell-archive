# Shared Components API Reference

<!--
Agent Navigation Card:
- Domain: Shared Reusable Component Catalog & API Reference
- Primary Locations: `quickshell/Components/`, `quickshell/Modules/Bar/Components/`
- Key Modules: `qs.Components.Animations`, `qs.Components.Buttons`, `qs.Components.Inputs`, `qs.Components.Sliders`, `qs.Components.Rows`, `qs.Components.Overlays`, `qs.Components.Shapes`, `qs.Components.Visual`
- Related Docs: .agents/docs/ui/design-tokens.md, .agents/docs/ui/colours-hierarchy.md, .agents/docs/ui/motion-and-shapes.md
- Relevant Skills: frontend-design, code-structure
-->

All shared components live under `quickshell/Components/` and are imported via their subfolder module (e.g. `import qs.Components.Buttons`, `import qs.Components.Sliders`). They are organized into functional subfolders (`Animations/`, `Buttons/`, `Inputs/`, `Sliders/`, `Rows/`, `Overlays/`, `Shapes/`, `Visual/`), each forming its own `qs.Components.<Subfolder>` module — no qmldir files, Quickshell synthesizes module names from directory paths. They must follow Material 3 rules (separation via color tiers, no borders except inputs, scalable properties). They communicate purely via `properties` and `signals`—they do not reference system services directly.

Bar-widget shells (`MatusBarPillWidget` / `MatusBarIconWidget` family) and the bar popout host (`BarPopout`) are module-scoped rather than shared primitives — they live under `quickshell/Modules/Bar/` (see §1 and §5.1) but are documented here because every bar panel uses them.

## Quick Reference / Summary

| Module / Scope | Components | Section |
|---|---|---|
| **Bar Shells** (`qs.Modules.Bar.Components`) | `MatusBarChrome`, `MatusBarGroup`, `MatusBarPillWidget`, `MatusBarIconWidget`, `MatusBarColorAnimation`, `MatusBarSection`, `OsIcon` | [§1](#1-bar-widget-shells-quickshellmodulesbarcomponents) |
| **Buttons** (`qs.Components.Buttons`) | `MatusButton`, `MatusChip`, `MatusIconButton`, `MatusResetButton`, `MatusConnectedButton`, `MatusToggleSwitch`, `MatusSplitButton`, `MatusFabMenu`, `MatusSearchDropdown`, `MatusTabStrip` | [§2](#2-buttons-quickshellcomponentsbuttons) |
| **Inputs** (`qs.Components.Inputs`) | `StyledTextInput`, `MatusSearchList`, `MatusStepper` | [§4.4–4.5](#44-styledtextinput-quickshellcomponentsinputs) |
| **Sliders** (`qs.Components.Sliders`) | `MatusSlider`, `MatusWaveSlider` (plus `MatusSliderRow` in Rows) | [§3](#3-sliders-quickshellcomponentssliders) |
| **Rows** (`qs.Components.Rows`) | `MatusRowLayout`, `MatusTextInputRow`, `MatusConnectedRect`, `MatusConnectedRow`, `MatusToggleRow`, `MatusStepperRow`, `MatusDetailConnectedRow` | [§4](#4-rows-quickshellcomponentsrows) |
| **Overlays** (`qs.Components.Overlays`) | `MatusCenteredModal`, `MatusConfirmPopup`, `MatusDetailHost`, `MatusFloatingWindow` (plus `BarPopout` in `Modules/Bar/Popout/`) | [§5](#5-overlays-quickshellcomponentsoverlays) |
| **Visual** (`qs.Components.Visual`) | `MatusText`, `MatusIcon`, `RoundCorner`, `MatusRipple`/`MatusSlotRipple`, `MatusCircularProgress`, `MatusLoadingIndicator`, `MatusProgressIndicator`, `MatusSpinner`, `MatusDivider`, `MatusWavyDivider`, `MatusMaskedImage`, `MatusConcavedRect`, `MatusScrollBar`, `MatusFadeEffect`, `MatusFadeFlickable`, `MatusSwapText`, `MatusWallVisual`, `MatusColorSwatch`, `LiquidShape`, `MatusDitherBlur`, `MatusSupersampled` | [§6](#6-visual-quickshellcomponentsvisual) |
| **Shapes** (`qs.Components.Shapes`) | `MaterialShape`, `MaterialWatermark`, `MaterialStateCookie`, `MaterialLoadingIndicator`, `MaterialShapeIcon`, `ClippingMaterialShape` | [§7](#7-shapes-quickshellcomponentsshapes) |
| **Animations** (`qs.Components.Animations`) | `PopAnim`, `SlideAnim`, `ShapeSettleAnim`, `FadeAnim`, `RevealAnim`, `MatusJelly`, `MatusSlapJelly`, `MatusNotchJelly`, `MatusJellySurface`, `FrostMorph`, `MatusAnim`, `MatusColorAnim` | [§8](#8-animations-quickshellcomponentsanimations) |
| **Core Overlay Hub** (`qs.Core`) | `MatusOverlays` singleton (`requestOverlay`, `activePopups`, `shellReady`) | [§9](#9-related-matusoverlays-core-singleton) |

---

## 1. Bar Widget Shells (`quickshell/Modules/Bar/Components/`)

### 1.1 `MatusBarChrome`
Shared dumb-visuals bar chrome: background rectangle, hover/press state layer (`MatusBarColorAnimation`-animated, `surfaceOn` × `opacityHover`/`opacityPress`), and `MatusRipple`. Never handles input — the owner (group container, composite widget) feeds `hovered`/`pressed` from its own HoverHandler/MouseArea and calls `triggerRipple(x, y)`. Per-corner radius overrides (`topLeftRadius` etc., defaulting to the uniform `radius`) exist for group seams; `rippleEnabled: false` for chrome without ripple (group containers). Default `bgColor` = `Theming.barGroupColor` (the `bar.groupColor` role).

### 1.2 `MatusBarGroup`
Group container wrapping **every** bar widget slot — end4 `BarGroup` port. Owns **all** slot chrome, derived entirely from `MatusConfig.bar.groupStyle`; widgets are content-only and never paint their own pill (the group is not a MouseArea).
*   **Modes** (`bar.groupStyle`):
    *   `"pills"` (default) — every slot is its own full-radius floating pill.
    *   `"segmented"` — ChromeOS-style fusion: slots sit near-touching; a seam side facing a neighbour flattens to `midRadius`, free outer corners keep the full pill radius.
    *   `"none"` — zero chrome, zero backgrounds.
*   **Seam algorithm:** `fullRadius = height / 2`; inner edges of merged runs collapse to `midRadius`, outer edges keep full; unmerged modes are all-full. Inputs: `positionIndex`/`positionCount`.
*   **Hover tint:** internal low-z `HoverHandler` feeds the chrome state layer (never shadows widget MouseAreas, gotchas §10); press feedback stays with widget ripples.
*   Default property `content` hosts the widget (sized pass-through — zero geometry overhead in the default mode).

### 1.3 `MatusBarPillWidget`
Pill-shaped input shell for bar widgets: inner `RowLayout` (children land here via `contentData`, vertically centred) + MouseArea (`clicked`, `pressed(mouseX, mouseY)`) + press ripple. Background/hover are the wrapping group's job (end4 model). Built-in width morph — a `Behavior on implicitWidth` (MatusAnim Standard) animates content-driven size changes so the group chrome painting the pill follows along; the row is left-anchored inside `padH` margins so growth reads rightward. Public API: `spacing` (row-spacing alias), `hovered` (readonly alias over the MouseArea, e.g. for reveal replays), `clickable` (Default: `true`; `false` drops the pointer cursor, ripple, and click handling for passive pills), and `padH` (settable horizontal padding, Default: `12 * paddingMultiplier` — the visualiser slot math reads it). Height fixed to `Theming.barPillHeight` so all pills stay uniformly sized. Widgets must NOT re-declare their own MouseArea/ripple inside this shell — a handler accidentally left on a child `Rectangle` after a migration is a silent runtime warning (Rectangle has no `onClicked`).

### 1.4 `MatusBarIconWidget`
Icon-only bar widget extending `MatusIconButton` with preset bar icon dimensions (`buttonSize: bar.iconButtonSize * paddingMultiplier`, `iconSize: fontSizeNormal`, always-`active` primary tinting). Used by ThemeToggle, IdleToggle, WallpaperToggle, PowerMenuToggle, ColorPicker, SettingsToggle, and NotificationToggle (count badge is a child item) — `active` is built in, use sites only bind `iconName`/`onClicked`. Two chrome styles via `bar.iconStyle` (Hub → Panels → Bar Settings → "Icon button style"):
*   **`"material"` (default):** expressive Cookie9Sided rest/morph shapes with `Engage.Leap` + `leapOnActiveHover` — the spring-leap cookie.
*   **`"simple"`:** plain Circle shapes with `Engage.Morph` (no spin); when combined with `groupStyle "none"` the background goes `flat` entirely (bare on-surface icons). Icon/ripple colors re-resolve per style so flat simple icons stay readable on the bar.

### 1.5 `MatusBarColorAnimation`
Preset `ColorAnimation` root (fast-effects duration + curve) for the standard icon/color state transition used across bar widgets. Usage: `Behavior on color { MatusBarColorAnimation {} }`. Also drives `MatusBarChrome`'s internal state layer.

### 1.6 `MatusBarSection`
`Repeater`-based bar section that dynamically loads widgets from a layout model array. The caller sets anchors (left/right/horizontalCenter) and `verticalCenter`.
*   **Properties:**
    *   `bar` (`var`): Must provide `isWidgetVisible(widgetId)` and `getWidgetUrl(widgetId)`.
    *   `layout` (`var`, Default: `[]`): Array of widget ID strings (e.g., `["clock", "weather"]`).
*   **Pattern:** Each entry is loaded via a `Loader` whose `active` property is gated by `bar.isWidgetVisible()` for hardware guards (e.g., hiding `powerProfileToggle` on desktops). Every slot is wrapped in a `MatusBarGroup` (position-aware); inter-group spacing follows `MatusConfig.bar.groupStyle` via `groupSpacing` (today's pill gap / near-touching merged / −1px segmented overlap). After load the delegate duck-types the widget's root `widgetStyle` property (default `"auto"`) into its group.

### 1.7 `OsIcon` (bar widget)
Bar widget that displays the OS/distro logo and fires the Launcher toggle. Lives in `quickshell/Modules/Bar/Widgets/OsIcon.qml` (a bar widget, not a `quickshell/Modules/Bar/Components/` primitive) with a plain `Item` root.
*   **Modes:** Driven by `MatusConfig.osIconMode`:
    *   `"auto"` — uses `MatusSystemService.osLogo`, which resolves from the `/etc/os-release` `LOGO=` field (space-separated list per spec; first token present in the icon theme wins, checked via `Quickshell.hasThemeIcon()`) at service-load time. The icon is tinted via `MultiEffect.colorization: 1` to `Theming.primary`.
    *   `"custom"` — renders an image from `MatusConfig.osIconPath` (`~` expanded to `$HOME`). Full-color by default; enable `MatusConfig.osIconTint` to apply the same colorization pipeline as auto mode.
    *   Fallback — Material Symbol `dvr` glyph (color `Theming.primary`) if no icon resolves in auto mode, or when custom mode has an empty path.
*   **Config:** `MatusConfig.osIconMode` (`"auto"` default | `"custom"`), `MatusConfig.osIconPath` (path for custom mode; `""` default), `MatusConfig.osIconTint` (`false` default; applies theme colorization to custom icons).
*   **Action:** Fires `MatusOverlays.toggleLauncher()` on click (see [§9 MatusOverlays](#9-related-matusoverlays-core-singleton)).

---

## 2. Buttons (`quickshell/Components/Buttons/`)

### 2.1 `MatusButton`
General-purpose action button that handles and animates its width dynamically.
*   **Properties:**
    *   `iconName` (`string`, Default: `""`): Material Symbols icon identifier.
    *   `text` (`string`, Default: `""`): Label text.
    *   `active` (`bool`, Default: `false`): Uses `primaryContainer` styling when active.
    *   `showIcon` / `showText` (`bool`, Default: `true`): Visibility flags.
    *   `textAlignment` (`int`, Default: `Text.AlignLeft`): Text layout alignment.
    *   `buttonHeight` (`real`, Default: `40`): Component height.
    *   `customColor` / `customTextColor` (`color`, Default: `null`): Custom overrides.
    *   `iconFill` (`real`, Default: `active ? 1 : 0`): Material Symbols variable axis fill.
    *   `nudgeOnHover` (`bool`, Default: `true`): Enables tactile hover lift and press sink.
    *   `hoverScale` (`real`, Default: `1.02`), `pressScale` (`real`, Default: `0.97`), `nudgeY` (`real`, Default: `-1.5 * paddingMultiplier`): Nudge magnitude and scale targets animated with `MatusAnim.FastSpatial`.
*   **Signals:**
    *   `clicked()`: Click event.
*   **Layout Tip:** When distributing width evenly in a `RowLayout`, set `Layout.fillWidth: true` and `Layout.preferredWidth: 1` on each button.

### 2.1a `MatusChip`
Compact, pill-shaped Material 3 Expressive chip designed for filters, toggles, and status badges. Unlike `MatusButton`, which morphs into a squircle when `active` is toggled on, `MatusChip` **preserves its stadium pill shape** (`height / 2`) in both inactive and active states. It morphs its corner radius to `pressedRadius` strictly on click/press (`ma.containsPress`), while retaining smooth hover/click scaling and spatial nudge.
*   **Properties:**
    *   `iconName` (`string`, Default: `""`): Material Symbols icon identifier.
    *   `text` (`string`, Default: `""`): Label text.
    *   `active` (`bool`, Default: `false`): Toggles active accent styling without altering the stadium pill geometry.
    *   `clickable` (`bool`, Default: `true`): Set to `false` for informational/status badge chips (disables pointer cursor, hover nudge, and click ripple).
    *   `size` (`enum`, Default: `MatusChip.Size.XS`): Preset sizing (`XXS` [24px], `XS` [28px], `S` [32px], `M` [36px], `L` [40px]).
    *   `tone` (`var`, Default: `null`): Ambient Hub surface tone object for dynamic palette tiering.
    *   `customColor` / `customTextColor` / `customIconColor` (`var`, Default: `null`): Custom color overrides.
    *   `nudgeOnHover` (`bool`, Default: `true`), `hoverScale` (`real`, Default: `1.02`), `pressScale` (`real`, Default: `0.97`), `nudgeY` (`real`, Default: `-1.5 * paddingMultiplier`): Hover/press scale and vertical translation.
*   **Signals:**
    *   `clicked()`: Click event (left mouse button).
    *   `rightClicked()`: Contextual right-click event.

### 2.2 `MatusIconButton`
Compact, icon-only circle button. Inherits standard hover overlays and ripple effects.
*   **Properties:**
    *   `iconName` (`string`, Default: `""`): Material Symbols icon identifier.
    *   `active` (`bool`, Default: `false`): Toggles between active (`primary` background — `customBgColor` wins when overridden) and inactive styling.
    *   `restShape` (`enum`, Default: `MaterialShape.Shape.Circle`): Shape at rest.
    *   `morphShape` (`enum`, Default: `MaterialShape.Shape.Cookie9Sided`): Shape shown when hover/active (`showCookie`). Behavior is derived from the pair: differing shapes play the plugin's shape morph + spring leap on engage; equal shapes keep one steady shape and spring-leap on every `showCookie` engage (e.g. hover while inactive). Any of the 35 `MaterialShape.Shape` values composes freely (e.g. `Sunny`, `Clover8Leaf`).
    *   `engage` (`enum`, Default: `MatusIconButton.Engage.Leap`): `Leap` plays the spring-leap rotation on every showCookie engage; `Morph` skips the rotation and keeps only the plugin's 350ms shape morph — for surfaces where the spin reads as noise (FAB menus).
    *   `leapOnActiveHover` (`bool`, Default: `false`): Active buttons never see a `showCookie` edge on hover, so hovering them is silent by default (rows, CC). Opt in to replay the spring leap on hover-enter while active (bar icon widgets).
    *   Leap coalescing: `triggerLeap()` is a no-op while a previous leap is still settling (~550ms) — backend properties that bounce their enabled-state (NM's rfkill-coupled `wifiEnabled`, see [gotchas §15](../constraints/gotchas.md)) produce echo rising edges that must not double-spin the button. The shape morph itself still plays independently (plugin-driven), so state stays honest.
    *   `buttonSize` (`int`, Default: `Theming.iconCircleSize`): Circle background diameter.
    *   `iconSize` (`int`, Default: `Theming.iconSizeSm`): Size of the inner icon.
    *   `iconColor` (`color`, Default: `root.active && !flat ? Theming.primaryOn : Theming.primary`): Dynamic color for the inner icon when not filled. Flat mode (segmented bar slots) always resolves `primary` so the wrapping group pill carries the active state; can be overridden (e.g., inside `MatusBarIconWidget` to bind to bar config).
    *   `spinning` (`bool`, Default: `false`): Rotates the icon infinitely when active.
    *   `nudgeOnHover` (`bool`, Default: `true`): Enables tactile hover lift and press sink.
    *   `hoverScale` (`real`, Default: `1.05`), `pressScale` (`real`, Default: `0.94`), `nudgeY` (`real`, Default: `-1.5 * paddingMultiplier`): Nudge magnitude and scale targets animated with `MatusAnim.FastSpatial`.
*   **Signals:**
    *   `clicked()`: Click event.

### 2.3 `MatusResetButton`
Reset-to-default circular button. Typically rendered alongside sliders or config fields. Size is `iconCircleSize * 0.75`. Extends `MatusIconButton`. Shows only when `isModified` is true, dims when not hovered.

### 2.4 `MatusConnectedButton`
M3 connected segmented button group ported from ii-p3drovfx / end4. Used for mutually exclusive mode selections (e.g., Float vs. Connected, Display modes). Implements official Material 3 Expressive button group mechanics.
*   **Properties:**
    *   `model` (`var`, Default: `[]`): Array of strings or `{ text, icon }` objects.
    *   `currentIndex` (`int`, Default: `0`): Selected segment index.
    *   `mode` (`enum`, Default: `TextAndIcon`): `TextAndIcon`, `TextOnly`, `IconOnly`.
    *   `bounce` (`bool`, Default: `true`): Enables expressive click bounce expansion and neighbor compression.
    *   `paddingH` (`real`, Default: `14 * paddingMultiplier`): Horizontal padding per segment.
    *   `bounceExpand` (`real`, Default: `12 * paddingMultiplier`): Expansion width on press.
    *   `bounceCompress` (`real`, Default: `6 * paddingMultiplier`): Compression width applied to immediate neighbors.
    *   `buttonHeight` / `fontSize` / `iconSize` (`real`): Sizing knobs.
*   **Signals:**
    *   `selected(int index)`: Emitted on selection.
*   **Pattern:** Segments are separated by color tiering (`primary` vs `secondaryContainer`). Pressing a segment causes it to physically expand while immediate neighbors compress. The selected segment forms a full pill radius (`height / 2`), while unselected segments collapse inner corners to `Theming.radiusTrack`. Pressed states contract radii to `Theming.radiusSm` and toggle the icon's Material Symbols `fill` axis.

### 2.5 `MatusToggleSwitch`
Animated M3 switch. Used for boolean states inside rows.

### 2.6 `MatusSplitButton`
M3 split button — a pill segmented into a left "action/active display" half and a right chevron half that toggles a flyout menu. Used by the Hub wallpaper picker (folder selector, scheme-type selector) and anywhere a dropdown needs to also show the current value inline.
*   **Properties:**
    *   `model` (`var`, Default: `[]`): Array of strings or `{text, icon, value, activeText, activeIcon}` objects. `activeText`/`activeIcon` override what the left half shows when that item is selected (useful for shortening long labels in the compact display).
    *   `currentIndex` (`int`, Default: `0`): Selected entry.
    *   `type` (`enum`, Default: `MatusSplitButton.Type.Filled`): `Filled` (`primary` background) or `Tonal` (`secondaryContainer`).
    *   `mode` (`enum`, Default: `MatusSplitButton.Mode.TextAndIcon`): `TextAndIcon`, `TextOnly`, `IconOnly` — gates whether icon, text, or both show in the left half.
    *   `nudgeOnHover` (`bool`, Default: `true`): Tactile lift on hover and sink on press.
    *   `hoverScale` (`real`, Default: `1.02`): Scale applied to the hovered segment.
    *   `pressScale` (`real`, Default: `0.97`): Scale applied on press.
    *   `nudgeY` (`real`, Default: `Math.round(-1.5 * paddingMultiplier)`): Vertical lift offset.
    *   `iconFill` (`real`, Default: `1.0`): Variable-font fill axis for icons.
    *   `menuOnTop` (`bool`, Default: `false`): When `true`, the flyout opens above the button instead of below.
    *   `leftOpensMenu` (`bool`, Default: `true`): When `true`, clicking the left half also toggles the menu (pure dropdown behavior). When `false`, the left half only emits `actionClicked()` and the chevron is the sole way to open the menu (true split semantics).
    *   `menuWidth` (`real`, Default: `0`): `0` = auto-size to the widest menu item (with a 200px floor). Caller can override for wider/clamped content.
    *   `customWidth` (`real`, Default: `0`): When `> 0`, the whole button adopts this width (left half fills remaining space, text elides); `0` = auto-size to content.
    *   `buttonHeight` / `fontSize` / `iconSize` (`real`): Sizing knobs.
    *   `expanded` (`bool`, Default: `false`): Flyout open state (two-way).
*   **Signals:**
    *   `selected(int index)`: Emitted on menu item click; `expanded` is reset to `false` automatically.
    *   `actionClicked()`: Emitted on left-half click (only meaningful when `leftOpensMenu: false`).
*   **Flyout architecture:** The menu is gated by a `Loader { active: expanded }` and reparents to `rightHalf.QsWindow.contentItem` on construction. Two reasons: (1) the parent binding must not fire during the host `PanelWindow`'s tree-walk — reparenting mid-walk triggers a recursive `refWindow` segfault; loading only after `expanded` flips guarantees the window is fully constructed. (2) Reparenting escapes inner clip (e.g. when the button lives inside a `Flickable`, the menu must overlay the scrollable area). A `TransformWatcher` (`rightHalf.QsWindow.contentItem` ↔ `rightHalf`) re-evaluates the menu's `x`/`y` bindings on scroll, layout reflow, and window resize, keeping it pinned to the chevron. Full-screen dismiss `MouseArea` closes on any click.
*   **Auto-width:** A hidden `Text` (the "widest measurer") scans `model` once and contributes `_measuredContentWidth`; the effective card width is `max(implicitWidth, _measuredContentWidth, 200)`. This avoids a per-item hidden Repeater (a deliberate v1 simplification — proper text-metric measurement would need one; switch if the floor becomes limiting).
*   **Morph:** Chevron rotates 180° on expand (`MatusMotion.durationDefaultSpatial`); the right half's inner corners morph from `radiusTrack` to full pill (`MatusMotion.durationShort3`, `MatusMotion.curveStandardDecel`) for the connected Caelestia detail.

### 2.7 `MatusFabMenu`
Material 3 Expressive Speed Dial FAB Menu ported from ii-p3drovfx (`FabMenu.qml`). The component's footprint stays **fab-sized** — the menu expands a vertical stack of circular mini-FABs with floating pill labels above it pinned to the FAB's right edge. Consumers embedding it in sized surfaces reserve `menuWidth`/`menuHeight` space.
*   **Properties:**
    *   `model` (`var`, Default: `[]`): Array of `{ icon, label }` objects.
    *   `expanded` (`bool`, Default: `false`): Open state (two-way) — the FAB toggles it; hosts write `false` to force-close.
    *   `fabSize` (`int`, Default: `52 * paddingMultiplier`): Main FAB diameter.
    *   `miniFabSize` (`int`, Default: `40 * paddingMultiplier`): Mini-FAB action circle diameter.
    *   `itemHeight` (`int`, Default: `38 * paddingMultiplier`): Menu row height.
    *   `restShape` / `morphShape` (`enum`, Default: `Circle` / `Square`): Main FAB shape at rest and its morph target when open.
    *   `enableScrim` (`bool`, Default: `false`): Enables an outside-click dismiss scrim backdrop.
    *   `menuWidth` / `menuHeight` (`real`, readonly): Menu overlay extents for consumer-side reservation.
*   **Signals:**
    *   `selected(int index)`: Emitted on item click; `expanded` resets to `false` automatically.
*   **Items:** Each entry consists of a circular mini-FAB (`miniFabSize` with `MatusIcon` and ripple) paired with a floating pill label (`Theming.surfaceContainerHigh`). Staggered scale (`0.3 → 1.0`), translation, and fade play on expand/collapse with inverted order timing.

### 2.8 `QuickToggle*` faces (CC-local — `quickshell/Modules/Bar/Sidebar/ControlCenter/QuickToggles/`)
The CC quick-actions grid was replaced by the user-editable quick-toggles system (sidebar revamp #273) — `QuickToggleButton` renders a state-driven face (`Faces/`: `AdaptiveFace`, `MetricFace`, `BannerFace`, `ChipFace`, `PosterFace`, `SpineFace`…) whose radius morphs pill → squarish on active → tighter on press (fast-spatial curve), with a `MatusIcon` FILL-axis flip for on/off glyphs. Full taxonomy (presentation, state adapter, stable model, resize handle): [../architecture/quick-toggles.md](../architecture/quick-toggles.md).

### 2.9 `MatusColorSwatch` (shared — `quickshell/Components/Visual/`)
3-segment color swatch circle: top = first color, bottom-left = second, bottom-right = third (scheme tiles: primary / primaryContainer / surfaceContainer; source-color tiles: raw source / primaryContainer / surfaceContainer for that index). While the trio is still generating (background dry runs) it falls back to a full circle of the first color; an empty array paints nothing. Promoted out of Hub when the launcher wallpaper carousel started using it for its source-colour dock.
*   **Properties:** `colors` (`var`, hex color array — `[]` paints nothing, `<3` entries render a full circle of the first entry, `3` entries render the segments).
*   **Size:** `56 * paddingMultiplier` square by default; override `width` at the use site.
*   **Tile chrome:** provided by `GridTile` (§2.10) — consumers inject the swatch as content.

### 2.10 `GridTile` (Hub-local — `quickshell/Modules/Hub/Components/`)
Clickable tile chrome shared by the Style page pickers (theme-mode tiles, scheme-type tiles, source-color tiles): press radius morph to `8 * radiusMultiplier`, hover 1.02 scale lift, state scrim over the active/inactive tile color, `MatusRipple`, hover cursor. Content renders above the scrim/ripple, below click handling.
*   **Properties:** `active` (switches tile to `primary`/`primaryOn`), `clickEnabled` (source-color tiles disable while `swatchFor(index)` is still empty — loading/failed run).
*   **Content:** default property aliased into a full-bleed content `Item`; consumers lay out their own content (`anchors.centerIn: parent` targets the content item). Emit `clicked()` on tap.

### 2.11 `ColorPaletteGrid` (Hub-local — `quickshell/Modules/Hub/Components/`)
Shared swatch-palette picker: optional header row (`MatusConnectedRow`) + `MatusConnectedRect` holding one `Grid` of `GridTile`+`MatusColorSwatch` tiles. Collapses the per-site tile-width math (`(grid.width - (n-1) * spacing) / n` from `model.length`). Consumers bind `model` + `currentKey` and handle `picked`; used by the visualiser palette grid and the pixel/stacked clock role pickers in BackgroundWidgetsSettings, plus the matugen scheme-type grid (columns: 5, live dry-run trios) in ThemeSettings.
*   **Model contract:** entries of `{ text, value, colors }` — `colors` is 1–3 role colors; `MatusColorSwatch` renders the shape (single circle, split pair, trio). Bind `Theming.singleRoles` (clock digit/label colors) or `Theming.pairRoles` (visualiser gradients) — both slices of the one `Theming.pickableRoles` registry, rebuilt live on recolors. A trio slice slots in the same way for future flat-row consumers (matugen's scheme/source pickers stay on their own runtime-trio grid layouts).
*   **Properties:** `model` (`var`), `currentKey` (`string` — drives tile `active`), `columns` (`int`, Default: `0` — all tiles on one row; otherwise the grid wraps every N tiles, each extra row adding a fixed tile-row height), `first`/`last` (`bool`, forwarded to the connected-group edges; the header consumes `first` when present), `iconName`/`title`/`subtitle` (`string` — header row; omitted/empty `title` renders swatches only), `enabled` inherits down so whole grids dim as one unit.
*   **Signals:** `picked(string value)`.

### 2.12 `MatusSearchDropdown` (`quickshell/Components/Buttons/`)
Searchable dropdown picker: pill trigger (`primaryContainer`, `radius = height/2`, tactile hover lift & press sink, squircle corner morphing on press, radial `MatusRipple`, M3 hover/press state-layer scrims, `keyboard_arrow_down` chevron rotating 180° when open) with a floating flyout card (`surfaceContainer`, `radiusLg`, soft `MultiEffect` shadow gated on `shadowsEnabled`) hosting `MatusSearchList`. The card reparents to the window content item and follows the button via `TransformWatcher`, flips above on bottom overflow, and closes on selection or outside click. Fresh content each open (Loader-gated), so the search resets itself.
*   **Properties:** `entries` (`var` — `[{label, value}]`), `selectedValue` (`var` — drives the button label + list highlight), `promptText` (`string`, Default: `"Select"` — button label when nothing matches), `expanded` (`bool`), `enabled`, `customWidth` (`real` — fill mode; label centers, flyout still clamps to window), `buttonHeight` (`real`, Default: `rowHeightSlim`), `menuWidth` (`real`, Default: `max(scaledButtonWidth, 280 * paddingMultiplier)`), `listHeight`/`maxResults`/`placeholderText` (forwarded to `MatusSearchList`), `nudgeOnHover` (`bool`, Default: `true`), `hoverScale` (`real`, Default: `1.02`), `pressScale` (`real`, Default: `0.97`), `nudgeY` (`real`, Default: `Math.round(-1.5 * paddingMultiplier)`), `iconFill` (`real`, Default: `1.0`).
*   **Signals:** `entrySelected(var entry)` — the full entry object; selection does NOT update `selectedValue` itself — the consumer owns state (bound `selectedValue` + assign pattern).
*   **Consumer pattern:** `entries` + bound `selectedValue` + `onEntrySelected` writes the model — see `WorldClockModal.qml` (per-city-slot dropdown fed by `MatusWorldClockService.catalog`).

### 2.13 `MatusTabStrip` (`quickshell/Components/Buttons/`)
Segmented M3 Expressive tab strip with `MaterialShape`-backed icon backdrops and dual-speed trailing pill indicators (active pill + hover pill).
*   **Properties:**
    *   `tabs` (`var`, Default: `[]`): Array of `{ icon, title, shape }` entries (`shape` is a `MaterialShape.Shape` enum).
    *   `activeTab` (`int`, Default: `0`): Currently selected tab index.
    *   `uniformTabWidths` (`bool`, Default: `true`): Equalizes tab widths across the strip; set `false` for intrinsic content widths.
    *   `isOpen` (`bool`, Default: `true`) / `animateReveal` (`bool`, Default: `true`): Reveal gate for entrance animations.
    *   `pillPadding` (`int`), `tabHeight` (`int`), `tabSpacing` (`int`), `tabPaddingH` (`int`): Scaled layout dimensions.
    *   `tone` (`var`, Default: `null`): Optional Hub tone override (falls back to `QsWindow.window?.currentTone`, then `Theming` defaults).
    *   `trackColor` / `activeColor` / `activeContentColor` / `inactiveContentColor` / `hoverColor` (`color`): Tone-derived palette tokens.
*   **Signals:** `tabSelected(int tab)` — emitted when a tab is clicked.

---

## 3. Sliders (`quickshell/Components/Sliders/`)

### 3.1 `MatusSlider`
Material 3 Android-style slider component.
*   **Properties:**
    *   `variant` (`enum`, Options: `XXS`, `XS`, `S`, `M`): Controls track height and handle size.
    *   `active` (`bool`, Default: `true`): Inactive switches to `outlineVariant` styling.
    *   `icon` (`string`, Default: `""`): Icon identifier.
    *   `iconMode` (`enum`, Options: `None`, `Inset`): `Inset` pins the icon inside the track start.
    *   `iconClickable` (`bool`, Default: `false`): Toggles click detection on the track icon.
    *   `showValueIndicator` (`bool`, Default: `true`): Shows the live value chip while dragging.
    *   `unit` (`string`, Default: `""`): Appended to the drag indicator value.
    *   `from` / `to` / `value` / `stepSize` (`real`): Slider bounds.
    *   `updateOnRelease` (`bool`, Default: `false`): If true, `sliderValueChanged` signal fires ONLY on mouse release. Continuous updates still occur visually during drag.
*   **Signals:**
    *   `sliderValueChanged(int newValue)`: Value update event.
    *   `iconClicked()`: Emitted when the track icon is clicked.

### 3.2 `MatusSliderRow` (`quickshell/Components/Rows/`)
Hub settings row with title/subtitle and an icon on the left, an inert live-value chip and optional reset button at the top right, and a full-width `MatusSlider` beneath. Owns its background via `MatusConnectedRect` grouping (`first`/`last`/`connected`).
*   **Properties:** Adds `title`, `subtitle`, `mode`, `unit` (e.g., `"%"`), `defaultValue` (shows reset button when customized), `configKey` (opt-in config ownership — see 4.8), `updateOnRelease`, and `sliderVariant` (default S).
*   **CC note:** The Control Center uses its own module-local `QuickToggleSlider` (`quickshell/Modules/Bar/Sidebar/ControlCenter/QuickToggles/`) — compact height, inset track icon, fixed 0–100% range. The global row deliberately carries none of that; keep Hub-only features here and CC-only features there.

### 3.3 `MatusWaveSlider`
Specialized media player seek bar inspired by Caelestia's `StyledSlider`: `[filled wave | handle pill | tapered remaining track | end cap dot]`. The wave is the filled portion (left of the handle); the track is a separate tapered `Rectangle` to the right of the handle that thins to a point as it shrinks, with a fading end-cap dot at the far right.
*   **Rendering:** GPU fragment shader (`quickshell/Shaders/qsb/waveslider.frag.qsb`) executed in a **single draw call** via `ShaderEffect`. Eliminates all CPU Canvas rasterization overhead and curve tessellation jitter. Uniforms feed normalized wave parameters, phase progress, handle position, track dimensions, and colors directly into the shader.
*   **Caelestia design port:** Amplitude is relative to `lineWidth` (`amplitude = lineWidth * amplitudeMultiplier`, default 0.35 — wave height scales proportionally). Wavelength is derived from `frequency` (cycles across full slider width) so the wave count stays consistent regardless of slider width.
*   **Core Feature:** Decouples mouse dragging from backend writes. The local `_pos` drives the visual 1:1 during drag; `seekRequested` fires only on release, allowing smooth position re-settling.
*   **Pause behavior:** Flattens on pause — `currentAmp` animates to `0` via smooth Behavior, collapsing the wave gracefully to a flat line while stopping shader phase animation.
*   **Properties:**
    *   `value` / `from` / `to` (`real`, Defaults: `0` / `0` / `100`): Absolute seek range (normalized internally).
    *   `isPlaying` (`bool`): Drives the phase animation and flatten-on-pause behavior.
    *   `seekEnabled` (`bool`, Default: `true`): Gates the drag interaction.
    *   `frequency` (`int`, Default: `7`): Number of complete wave cycles across the slider width.
    *   `amplitudeMultiplier` (`real`, Default: `0.35`): Amplitude as a fraction of `lineWidth`.
    *   `lineWidth` (`real`, Default: `16 * Theming.paddingMultiplier`): Wave stroke + track thickness.
    *   `trackColor` / `fillColor` / `playheadColor` / `stopColor` (`color`): Theme-driven colors.
*   **Signals:**
    *   `seekRequested(real position)`: Fires on drag release with the absolute position.

---

## 4. Rows (`quickshell/Components/Rows/`)

### 4.1 `MatusRowLayout`
Shared `RowLayout` primitive providing an icon circle (with active/inactive styling) + title/subtitle column + optional middle and right content slots. Used as the structural base by the whole row family (`MatusConnectedRow`, `MatusTextInputRow`) and CC's `ControlRow`.
*   **Properties:**
    *   `title` / `subtitle` (`string`): Left-side labels.
    *   `iconName` / `iconActiveName` (`string`): Material Symbols icon identifiers; `iconActiveName` shown when `active`.
    *   `active` (`bool`): Switches icon circle between `primaryContainer` and `surfaceContainerHighest`.
    *   `showIconCircle` (`bool`, Default: `true`): When `false`, renders the icon as a bare `Text` without the circle background.
    *   `iconClickable` (`bool`, Default: `false`): Enables click detection on the icon.
    *   `iconShape` (`enum`, Default: `MaterialShape.Shape.Cookie4Sided`): Icon circle morph shape, forwarded to the internal `MatusIconButton`'s `morphShape`. Inherited by every row type built on this layout (`MatusConnectedRow` family).
    *   `activeIconBgColor` / `activeIconTextColor` / `inactiveIconBgColor` / `inactiveIconTextColor` (`color`): Override the icon circle palette.
*   **Slots:**
    *   `middleChildren` (default alias): Content placed below the title/subtitle column.
    *   `rightChildren`: Content placed at the far right (toggles, expand chevrons, etc.).
*   **Signals:**
    *   `iconClicked()`: Fired when the icon area is clicked (only if `iconClickable`).

### 4.2 `MatusTextInputRow`
Settings card with a title and optional reset action at the top, then a full-width inset `StyledTextInput` below. The input has an outlined floating label, border-on-focus styling, and supports validation.
*   **Properties:**
    *   `inputText` (`string`): Bound text value (re-established on reset).
    *   `configKey` / `defaultValue` (opt-in config ownership — see 4.8): when `configKey` is set, submitted text writes that config path + logs; when both are set, `isModified` auto-computes against `defaultValue` and reset applies it.
    *   `inputEnabled` (`bool`, Default: `true`): Disables the input field.
    *   `inputValidator` (`var`, Default: `null`): Optional `QValidator` for input validation.
    *   `commitOnFocusLoss` (`bool`, Default: `false`): If `true`, submits text when focus is lost; otherwise invalid input is reverted on blur.
    *   `isModified` (`bool`): Drives reset button visibility state.
    *   `showReset` (`bool`, Default: `true`): Shows/hides the reset button.
    *   `textInput` (alias): Direct access to the inner `TextInput` for advanced focus management.
*   **Signals:** `textSubmitted(string text)`, `resetClicked()`.
*   **Submit behavior:** `onAccepted` (Enter/Return) commits the value and releases focus so the focus border clears. Only fires `textSubmitted` when input passes `inputValidator` (if set).
*   **Click-to-Blur Gotcha:** `TextInput` does not lose focus automatically when clicking non-interactive areas inside a `Flickable` — the Flickable's exclusive pointer grab blocks ancestor handlers from seeing the press. The host panel must place a `MouseArea` **inside** the Flickable content (behind the content column, `preventStealing` defaults to `false` so scrolling still works) that calls `forceActiveFocus()` on click. See `quickshell/Modules/Hub/Components/HubPageBase.qml` for the reference pattern. Non-Flickable overlays (e.g. `MatusConfirmPopup`) handle this via `MatusCenteredModal`'s consume-clicks `MouseArea`.

### 4.3 CC detail rows (sidebar-hosted — `quickshell/Modules/Bar/Sidebar/Dialogs/`)
The expandable network/bluetooth/audio rows were replaced in the sidebar revamp (#273): expand chevrons in the CC now open warm detail dialogs through `SidebarDialogHost.qml` (`Dialogs/Details/` — `NetworkDetail`, `BluetoothDetail`, `AudioInputDetail`/`AudioOutputDetail` + `Components/` device rows), not inline `MatusDetailHost` sub-pages. Popout detail rows (outside the sidebar) still use the shared `MatusDetailHost` (§5.4).
*   **Text entrance anims:** the deconstructed-header pattern (the row inlined: icon circle + texts + right slot, so title/subtitle `Text`s are owned by the row and can carry entrance anims directly — `PopAnim` on the title, `Translate` + `SlideAnim` on the subtitle, replayed on every panel open via the warm-loader restart pattern) remains the reference; the shared `MatusRowLayout` stays animation-free — do not re-wrap animated headers or the anim targets are lost.

### 4.4 `StyledTextInput` (`quickshell/Components/Inputs/`)
Standalone styled text input with M3 outlined floating-label styling and cursor navigation — the single-line input primitive used by `MatusTextInputRow`, `MatusConfirmPopup`, and `MatusSearchList`. Vertically centers its text by default; `alignTop: true` top-aligns single-line text within taller cells. Multi-line text editors (e.g. note body) require QtQuick `TextEdit`.
*   **Leading icon (M3 search-bar mode):** set `iconName` (e.g. `"search"`) for a search field — while resting, the icon sits in the left padding and text/placeholder start after it; once the label floats up onto the border gap (focus/typing), **the icon hides** and the text returns to the normal padding so the gap lines up. The icon tints `primary` while focused.

### 4.4a `MatusSearchList` (`quickshell/Components/Inputs/`)
Searchable option list combining an M3 search-bar pill (via `StyledTextInput` leading-icon mode), a fixed-height filtered list with selected-row check highlight, scrollbar, and an empty state. Pure data-in/data-out — consumers host the elevated panel (own background/shadow) and position it; the component keeps a **constant height while filtering** so the host's shadow layer never reallocates (performance §25).
*   **Properties:** `entries` (`var` — `[{label, value}]`, `value` defaults to `label` when omitted), `selectedValue` (`var` — compared against entry values for the highlight), `maxResults` (`int`, Default: `60`), `listHeight` (`int`, Default: `240 * paddingMultiplier`), `placeholderText` (`string`, Default: `"Search..."`), `searchText` (`string`, internal state, readable).
*   **Signals:** `entrySelected(var entry)` — the full entry object.
*   **Functions:** `clearSearch()`.
*   **Filtering:** debounced (60ms) early-bailout loop capped at `maxResults` (performance §6.2).
*   **Consumer pattern:** usually hosted by `MatusSearchDropdown` (§2.12), which owns the split-button trigger + flyout chrome. Direct hosting = wrapper `Item` with `visible`/`RevealAnim`, a `surfaceContainerHighest` `Rectangle` (shadow via `MultiEffect`, layer gated on `shadowsEnabled`), and `MatusSearchList { anchors.fill: parent; anchors.margins: Theming.spacingMd }`.

### 4.5 `MatusStepper` (`quickshell/Components/Inputs/`)
Material 3 Expressive 3-segment stepper input control: `[−] [ value ] [+]`.
*   **Properties:** `value`/`from`/`to`/`stepSize` (`real`), `suffix` (`string`), `enabled` (`bool`), `editable` (`bool`, Default: `true`), `wheelEnabled` (`bool`, Default: `true`), `baseHeight` (`real`), `radius` / `outerRadius` / `innerRadius` (`real`), `buttonSpacing` (`real`).
*   **Signals:** `valueModified(real newValue)`.
*   **Visual & Interaction:** Segmented M3 Expressive layout inspired by `ii-p3drovfx`'s `StyledSpinBox`. Square decrement and increment buttons have asymmetrical corner rounding (outer capsule radius, inner small radius), hover and press state transitions, and spring click-bounce scaling. The center container supports both display mode (formatted number with optional suffix) and inline editable keyboard entry (with input clamping and commit on Enter or blur). Features auto-repeat on button hold and mouse/touchpad wheel increment/decrement. Disabled automatically at bounds (`from`/`to`).

### 4.6 `MatusConnectedRect` (`quickshell/Components/Rows/`)
Base `Rectangle` for list-card row elements that dynamically adjusts its corner radii based on its position in a list.
*   **Properties:** `first`/`last` (`bool`), `connected` (`bool`, Default: `true`), `standaloneRadius` (`real`, Default: `Theming.radius`). When `connected` is false the row keeps `standaloneRadius` instead of group rounding — `MatusSliderRow` derives connectedness from `first || last`, so middle rows stay standalone plain cards. The notification stacks (`NotificationPopupCard` toast deck, `NotificationGroupedCard` inner cards + footer segment) use `NotificationConnectedCard` (`quickshell/Modules/Notifications/Components/NotificationConnectedCard.qml`) with continuous swipe-tracked corner interpolation (`topFree`/`bottomFree` per edge), animated corner morphing (`animatedCorners`), and `MatusColorAnim` transitions. Inside notifications, `NotificationGroupButton` (`quickshell/Modules/Notifications/Components/NotificationGroupButton.qml`) provides tactile hover nudge, press sink, M3 squircle morphing, and ripple feedback; `NotificationActions` (`quickshell/Modules/Notifications/Components/NotificationActions.qml`) retains clean Android-style text-only action triggers; and `NotificationGroupedCard` incorporates passive hover lift and surface elevation on inner cards and footer segments.
*   **Radii:** When both are true (single row or card), all four corners receive `effectiveRadius` (`Theming.radiusLg`, or `radius` if set), keeping rectangular proportions with rounded top and bottom rather than distorting into a pill on tall elements. When `first` is true, top corners get `effectiveRadius`, bottom corners get `Theming.radiusTrack`. When `last` is true, bottom corners get `effectiveRadius`, top corners get `Theming.radiusTrack`. Otherwise (middle elements), all corners get `Theming.radiusTrack`. Press morphing (`pressRadius`) is clamped to `Math.min(height / 2, effectiveRadius)` to prevent pill distortion on large components. All corner transitions are animated.
*   **Disabled standard:** The whole row family dims via `opacity: enabled ? 1 : Theming.opacityDisabled` set here — disabled rows dim as one unit. Embedded controls must not add their own enabled-based opacity dimming (opacities compound: 0.38 × 0.38 ≈ 0.14). Use color-alpha dimming instead when a control needs its own disabled state (see `MatusSplitButton.disabledFgColor`).

### 4.7 `MatusConnectedRow` (`quickshell/Components/Rows/`)
Basic connected card row button wrapping `MatusConnectedRect` and `MatusRowLayout`. Base of the interactive row variants (`MatusToggleRow`, `MatusStepperRow`) and `MatusTextInputRow` (non-interactive).
*   **Properties:** `title`/`subtitle`/`iconName`/`iconActiveName`/`active`/`showIconCircle`, `interactive` (`bool`, Default: `true`).
*   **Visual:** Normal interactive row button. Click is forwarded via `clicked` signal with a radial ripple overlay and hover opacity scrim. Setting `interactive: false` turns off the mouse interaction (acting as a static info row).

### 4.8 `MatusToggleRow` (`quickshell/Components/Rows/`)
Connected list card row containing a toggle switch. Clicking anywhere on the row toggles the switch.
*   **Properties:** `checked` (`bool`), `configKey` (`string`, opt-in config ownership: when set, `toggle()` writes `!MatusConfig.pathValue(configKey)` via `MatusConfig.setPathValue` and logs `"Set <path> = <value>"`; the `toggled` signal still fires so pages keep only side-effect handlers).
*   **Signals:** `toggled`.
*   **Visual:** Extends `MatusConnectedRow`, embedding a `MatusToggleSwitch` in the `rightChildren` slot.

**Config-owned rows (Hub convention):** rows that bind `checked`/`value` to a plain `MatusConfig` path declare `configKey` (and `defaultValue` where the row supports reset) and let the primitive own the write, the `"Set"` log line, and reset-to-default. Pages bind reads declaratively and keep handlers only for side effects. Writes and resets go through `MatusConfig.commitPathValue(path, value, reset)`, the single dot-path seam shared with search; it logs the `"Set"` line, and unknown paths warn once (reads via `pathValue` included) and no-op. Pages must NOT set `first`/`last` on direct children of a `HubPageBase` — the page base derives connected-group edges from visibility; only rows nested inside wrapper items keep manual flags.

### 4.9 `MatusStepperRow` (`quickshell/Components/Rows/`)
Connected list card row containing a value stepper.
*   **Properties:** Stepper properties are forwarded to the internal `MatusStepper` (`value`/`from`/`to`/`stepSize`/`suffix`); `configKey` (opt-in config ownership — see 4.8).
*   **Signals:** `valueModified(real newValue)`.
*   **Visual:** Extends `MatusConnectedRow` (non-interactive row body), embedding a `MatusStepper` in the `rightChildren` slot.

### 4.10 `MatusDetailConnectedRow` (`quickshell/Components/Rows/`)
Expandable connected card row integrating `MatusConnectedRect` with an embedded warm `MatusDetailHost`. Clicking anywhere on the header row toggles the expanded state and smoothly reveals the detail content with an animated chevron.
*   **Properties:** `title` (`string`), `subtitle` (`string`), `iconName` (`string`), `iconActiveName` (`string`), `showIconCircle` (`bool`), `iconShape` (`MaterialShape.Shape`), `expanded` (`bool`), `innerContent` (default alias → `MatusDetailHost.sourceComponent`), `source`, `sourceComponent`.
*   **Visual:** Inherits `MatusConnectedRect` and keeps `Theming.radiusLg` / `Theming.radiusSm` rounding across group connections without height distortion when expanded. Ideal for expandable category accordions such as Background Widgets in the Settings Hub and Edit Mode drawer.

---

## 5. Overlays (`quickshell/Components/Overlays/`)

### 5.1 `BarPopout` (`quickshell/Modules/Bar/Popout/`)
Bar popout host that centralizes anchor-widget/section-aware positioning, overshoot buffers, and the connected-mode sliding-curtain animation. Renders as a plain `Item` inside the unified shell surface (z3) — no `PanelWindow` of its own. Its connected-mode background (`BarPopoutBackground`, same directory) is rendered inside `ShellBackgrounds` at z1 (two-part render contract — see [unified-shell.md §4](../architecture/unified-shell.md)). Used by Control Center, MediaPlayer, PowerProfile, SystemMonitor, SystemTrayPopup, and the multi-view Dashboard.
*   **Properties:**
    *   `bar` (`var`, Default: `MatusOverlays.barContent`): Reference to the bar content (provides `screen`, `getSectionForWidget()`, `getWidgetItem()`, and `BarGeometry` anchoring via `bar.geometry.anchorFor()`, `bar.geometry.startPos`/`endPos`).
    *   `sizeMode` (enum `SizeMode`, Default: `Normal`): Placement strategy — `Small` (widget-anchored), `Normal` (section-anchored), `Big` (middle-anchored). See [bar-popouts.md §3.1](../architecture/bar-popouts.md).
    *   `anchorWidget` (`Item`): When set, the popout centers on this widget (via `QsWindow.mapFromItem`) instead of its section. `Small` popouts also auto-resolve it from `toggleWidgetId` via `bar.getWidgetItem()` when not set explicitly.
    *   `toggleWidgetId` (`string`): Widget ID driving the fallback anchor — `Normal` derives the section via `getSectionForWidget()`, `Small` resolves the widget item via `getWidgetItem()`.
    *   `isOpen` (`bool`): Open state.
    *   `popupWidth` / `popupHeight` / `contentHeight` (`int`): Content dimensions; `contentHeight` drives the visible card height, `popupHeight` the clip viewport. `popupWidth`/`popupHeight` may be rebound while open (see **Dynamic size** below); `contentHeight` must not be host-animated (see [motion-and-shapes.md §3.1](motion-and-shapes.md)).
    *   `connectedMode` (`bool`, Default: `MatusConfig.popoutMode === "connected"`): When true, the panel visually merges with the bar edge (concave rounded-corner bridges) instead of floating with a drop shadow. Drives the sliding-curtain open animation — see [motion-and-shapes.md section 6](motion-and-shapes.md).
    *   `contentRect` (alias): Direct access to the inner content `Item` for advanced cases.
    *   `deformMatrix` (`var`, readonly): Content deform — the close squash (`MatusJelly`, close-biased) merged with the per-axis resize wobble while open; identity at rest.
    *   `stretch` / `dent` (`real` / `var`, readonly): Close-jelly outputs the background half (`BarPopoutBackground`) reads for the blob squash and the frame-band slap; the slap spring staying active after close defers teardown (`_teardownPending` + `completeCloseTeardown()`), so `closeFinished` fires only once the slap settles.
*   **Default property:** `contentData` — place your panel's root layout directly inside the `BarPopout {}` block.
*   **Signals:** `closeRequested()`, `closeFinished()`.
*   **Dynamic size:** `popupWidth`/`popupHeight` carry `Behavior`s (`duration: MatusMotion.durationFastSpatial`, `easing.bezierCurve: MatusMotion.curveStandard`, gated `enabled: root.isOpen || root.contentSpatialProgress > 0`) — a popout may rebind them while open (e.g. the Dashboard switching views) and the whole geometry chain (host, wrapper, clip, slot, `BarPopoutBackground`) morphs around the new size, with per-popout resize springs adding the settle wobble (edge-anchored popouts keep their full width). When `popupWidth` changes while open, the host re-runs its anchor math (`computeTargetX()`) every frame so the anchor edge stays aligned and clamped to the screen — `x` is normally computed once in `performOpen`, so this re-anchoring is the load-bearing part of the contract. `contentHeight` is deliberately NOT animated: consumers with dynamic content height (CC detail viewport) animate from *inside* and the values bubble up through plain bindings — one animation source per chain. The old per-popout `PanelWindow` sizing rule (pre-size to a session max, motion doc §2.1) no longer applies to the outer size: popouts are plain `Item`s in the unified surface, so no Wayland resize is involved.
*   **Connected mode:** When `connectedMode` is active the panel's edge glues to `bar.geometry.startPos`/`endPos`; instead of scaling/translating, it animates its height (the "sliding curtain") while the content slides inside a clipped viewport. Floating bars force concave rounded corners on both sides (double rounded corners) since the connection point is inset past the bar's rounded corners. The full animation geometry is documented in [motion-and-shapes.md section 6](motion-and-shapes.md).
*   **Overshoot handling:** When `MatusConfig.animation.overshootEnabled`, the content viewport is inflated by `overshootBuffer * 2` to absorb bounce without clipping. The buffer is sourced from `MatusMotion.panelOvershootBuffer`.
*   **Mutual exclusion:** Opening a popout closes any other open popout via `MatusOverlays.activeOverlay` (the outgoing overlay animates closed concurrently).

### 5.2 `MatusCenteredModal`
Shared screen-centered modal overlay. Unlike `BarPopout` (which anchors to a bar section edge inside the unified shell), this creates its **own `PanelWindow`** (`windowNamespace`) and centers a single card on screen with a full-screen scrim. Used by `MatusConfirmPopup` and the Power Menu.
*   **Properties:**
    *   `bar` (`var`): Provides the `screen` reference.
    *   `isOpen` (`bool`): Open state (two-way; animated via `openProgress`).
    *   `modalWidth` / `modalHeight` (`int`, Default: `400`): Card dimensions.
    *   `windowNamespace` (`string`): Wayland namespace for the panel window.
    *   `animationType` (`string`, Default: `"scale"`): `"scale"` or `"slide"` entrance.
*   **Default property:** `contentData` — place your modal content directly inside.
*   **Signals:** `closeRequested()`, `closeFinished()`.
*   **Wayland Anchoring:** Explicitly uses `exclusionMode: ExclusionMode.Ignore` instead of `exclusiveZone: 0`. This tells the compositor to ignore the bar's reserved space, guaranteeing `anchors.centerIn: parent` places the modal in the absolute physical center of the monitor.

### 5.3 `MatusConfirmPopup`
Self-contained modal dialog built on `MatusCenteredModal`. Handles text entries, password visibility toggles, credentials mode, loading state locks, error displays, and centers elements cleanly on the active screen.
*   **Modes:** `MatusConfirmPopup.Mode.Default` (plain confirm), `.Password` (single password input), `.Credentials` (identity + password inputs).
*   **Properties:** `bar`, `isOpen` (readonly), `title`, `subtitle`, `description`, `confirmLabel`, `cancelLabel`, `confirmEnabled`, `mode`, `modalWidth`, `closeOnConfirm`, `errorText`, plus mode-derived input state (`inputText`, `identityText`).
*   **Signals:** `confirmed()`, `cancelled()`.
*   **Lazy body:** The dialog body lives in an internal `Loader` activated by `show(title, subtitle, description, btnLabel)` and destroyed after the close animation — always drive it through `show()`, never `isOpen`, and keep consumer state on the root, not inside the popup's children.

### 5.4 `MatusDetailHost`
Warm detail viewport: animates its height open/closed and manages the detail content's lifecycle as a **warm loader** — an embedded native `Loader` whose `active` is binding-driven by an internal `warm` flag. The single implementation behind every expandable detail in the shell: embedded in CC's `ControlRow`/`SliderRow` (row details), and standalone (MediaPlayer lyrics via `source`, Hub `BarSectionLayout` dropdown via `source` + auto-height).
*   **Warm lifecycle:** First expand loads the content; collapse keeps it instantiated so re-expands are instant. Warmth also keeps content visible through the collapse animation (no blank flash mid-animation).
*   **Holder flush:** Retains detail content across holder panel closes so re-expanding is instant. Content is flushed after **5 minutes of inactivity** (`flushTimer.interval: 300000`) or immediately when `flush()` is invoked (e.g. during system sleep/lock via `MatusIdleService`). Reopening while still `expanded` (e.g. persisted lyrics) re-warms it automatically. Holders that are destroyed on close (Hub subpages) get an implicit flush via destruction — no wiring needed.
*   **Properties:**
    *   `expanded` (`bool`): Open state. Callers own single-active-section coordination (e.g. `expanded: root.expandedSection === "network"`).
    *   `detailHeight` (`real`, Default: `300`): Fixed viewport height, or `-1` to auto-track the loaded item's `implicitHeight` (used by `BarSectionLayout`; item must derive its implicitHeight from width only, no height loops).
    *   `holderOpen` (`bool`, Default: `true`): Hosting panel's open state — the self-flush trigger.
    *   `source` (`url`) / `sourceComponent` (`Component`): Content to load; set exactly one.
    *   `item` (readonly alias): The loaded item, for `Connections`-based signal forwarding (see `BarSectionLayout`).
*   **Expansion hook:** loaded content may define an optional `detailExpanded()` function — the host invokes it on *every* expand (cold and warm). Use it to re-run open-time visuals (e.g. the CC network/bluetooth scan progress bars) that `Component.onCompleted` can't cover once content stays warm; the dispatch is `typeof`-guarded, so content without the hook is unaffected.
*   **Timing Pattern:** Expand uses the **spatial** curve (overshoots), collapse the **effects** curve (settles to zero without clamping dead zones).
*   **Quickshell Caveat:** Prefer `source: "file.qml"` over `sourceComponent:` — component scopes break bindings inside delegate repeaters in Quickshell. `sourceComponent` is safe for self-contained detail files (own `id: root`, singletons, `required property` delegates — the CC row details) and for content with no delegate-repeater bindings into outer scope. When inline content references outer state through a Repeater (e.g. widget pill grids), extract it to a self-contained file loaded via `source` (see `AvailableWidgetFlow.qml`). Source-loaded content gets **no outer-scope bindings**: forward data in with `Binding { target: host.item; property: ...; value: ... }` (null-target safe while unloaded) and events out with `Connections { target: host.item }`.
*   **Spacing Jump Gotcha (positioner slot drop):**
    QML positioners skip children that are `visible: false` **or `height: 0`** — the child *and* its spacing slot vanish from the parent Column's layout and `implicitHeight` in a single frame (verified on Qt 6.11: a Column animating a child 56→0 with `spacing: 12` measures 160px before, 114px mid-animation, then **92px the frame the child reaches 0**). Since `MatusDetailHost` always ends its collapse at exactly 0, any placement where the host (or its zero-height wrapper) sits directly in a `spacing > 0` Column snaps the panel height by one spacing unit at the very end of every collapse — and again on the first frame of expand, when the slot and spacing instantly reappear. Whether this bites depends on the host's context; pick the matching fix:
    *   **Safe by construction — card-embedded hosts (`ControlRow`, `SliderRow`):** the host sits inside the card's internal `Column { spacing: 0 }`, where dropping a zero-height child costs nothing, and the card itself never shrinks to 0 — so the outer Column never re-layouts. This is what the persisted row buys for free.
    *   **Pattern A — Outer Rectangle Bubble (custom expandable rows):** Replace the wrapper `Column` with a single `Rectangle` whose `height` tracks the inner `Column`'s `implicitHeight`. This gives one seamless rounded card that stretches as the detail animates. Set `color: "transparent"` on the row and detail content. (Rows embedding the host internally — CC's `ControlRow`/`SliderRow` — already provide this; use Pattern A only when composing custom rows.)
        ```qml
        Rectangle {
            width: parent.width
            height: pairCol.implicitHeight
            radius: Theming.radius
            color: Theming.surfaceContainerHigh
            Column {
                id: pairCol
                width: parent.width
                spacing: 0
                ControlRow { color: "transparent"; ... }
                MatusDetailHost { ... }
            }
        }
        ```
    *   **Pattern B — Item Wrapper with `childrenRect.height` (for card-embedded hosts):** When the detail host lives inside a card that already has its own outer background, wrap the always-visible sibling and the detail host together in an `Item` with `height` and `implicitHeight` set to `childrenRect.height`. A `Column { spacing: 0 }` sits inside to do the actual layout:
        ```qml
        Item {
            width: parent.width
            height: childrenRect.height
            implicitHeight: childrenRect.height
            Column {
                width: parent.width
                spacing: 0
                Item { ... } // always-visible sibling
                Item { height: Theming.spacing } // permanent spacer
                MatusDetailHost { ... }
            }
        }
        ```
    *   **Pattern C — 1px floor + eased trailing slack (bare trailing host with zero collapsed footprint):** When the host is a direct Column child that must occupy *zero* net space when collapsed (no persisted row above it — a permanent spacer would leave a permanent gap), keep the wrapper's slot alive with a 1px floor and subtract the parked dead space from the binding that feeds the panel height, eased against the host's animated height:
        ```qml
        // Panel root — subtracted wherever the panel height is computed:
        // MediaPlayer subtracts from its root implicitHeight, ControlCenter
        // from its BarPopout.contentHeight binding.
        readonly property real trailingSlack: 1 + Theming.spacingMd * (1 - detailHost.height / Math.max(1, detailHost.effectiveDetailHeight))

        Item { // wrapper: the +1px floor keeps the Column slot (and its spacing) alive
            width: parent.width
            height: detailCol.implicitHeight + 1
            Column {
                id: detailCol
                spacing: 0
                MatusDetailHost { id: detailHost; ... }
            }
        }
        ```
        Collapsed, floor + spacing are exactly cancelled by the slack, so resting heights are identical to a host-free layout; mid-animation the eased subtraction glides with the host's `Behavior on height` — no discontinuity anywhere. `MediaPlayerContent` (lyrics, via a 1px spacer Item inside the wrapper Column + root-level `trailingSlack`) is the original; `ControlCenter`'s recording row (via `+1` on the wrapper height + `recordingTrailingSlack` in the `contentHeight` binding) is the transplanted version.

### 5.5 Native Loaders & `MatusOverlays` Lifecycle Registry
Overlay panels utilize native QtQuick `Loader` / `LazyLoader` components registered with the centralized singleton `MatusOverlays` (`quickshell/Core/MatusOverlays.qml`).
*   **Registration:** Host files call `MatusOverlays.registerOverlay(key, loader, warm)` in `Component.onCompleted`.
*   **Dispatch & Pending Calls:** Toggles dispatch via `MatusOverlays.requestOverlay(key, methodName, args)`. If the target loader is not yet active, it sets `loader.active = true` and queues `pendingMethod`/`pendingArgs` until `loader.onLoaded` triggers `MatusOverlays.notifyLoaded(key)`. Subsequent calls to warm panels dispatch synchronously with 0ms delay.
*   **Warm Retained Panels (`warm: true`):** ControlCenter remains instantiated in RAM on close. A shared 5-minute eviction timer in `MatusOverlays` automatically reclaims inactive instances. Macro lifecycle triggers (system sleep, screen-off, session lock, bar position change) flush warm overlays immediately and trigger a single-shot `gc()`.
*   **Destroy-on-Close Panels (`warm: false`):** MediaPlayer, Dashboard, PowerProfile, Settings Hub, SystemMonitor, ActiveWindow, SystemTray, PowerMenu, Polkit, and AreaPicker tools connect `onCloseFinished` (or hide events) to `loader.active = false` to release memory immediately.

### 5.6 `MatusFloatingWindow`
Styled xdg toplevel window (`quickshell/Components/Overlays/MatusFloatingWindow.qml`) used by the Hub and Polkit dialog — rounded card, optional shadow, themed surface color, with built-in focus-restore and lifecycle handling:
*   **Properties & Signals:**
    *   `isOpen` (`readonly bool`): `true` when the window is visible and not in its 50ms close sequence.
    *   `closeRequested()`: Emitted when a close is requested (e.g. from titlebar close buttons). Defaults to calling `close()`.
    *   `closeFinished()`: Emitted when the window finishes unmapping (after the 50ms IPC delay). Parent loaders hook this to reset `active = false` and reclaim the instance.
*   **Functions:**
    *   `open()`: Cancels any pending close and sets `visible = true`.
    *   `close()`: Anchors the active regular workspace via `ws.activate()`, then sets `visible = false` and emits `closeFinished()` after a 50ms delay (`closeTimer`) so the Hyprland IPC arrives before the Wayland surface unmaps.
    *   `toggle()`: Toggles between open and close based on `isOpen`.
*   **Workspace Anchoring (gotcha #12):** On close, calls `ws.activate()` for the active regular workspace before unmap to prevent Hyprland from falling back to MRU (which would re-open a just-closed special workspace on an empty workspace). Matched by Hyprland window rules (class + title), not a layer surface.

---

## 6. Visual (`quickshell/Components/Visual/`)

### 6.0 `MatusText`
Standard text primitive for every UI label. Extends `Text` with Google Sans Flex variable-axis weight handling and shell-wide defaults. Bare `Text` in new UI is a review failure — intentional exceptions (Titan One display digits, TextArea font-passthrough placeholders, icon-as-text) carry a `// matus-text-keep: <reason>` marker so audits can grep them. See [font-rendering.md](font-rendering.md).
*   **Defaults:** `renderType: NativeRendering`, `verticalAlignment: AlignVCenter`, `font.family: Theming.fontFamily`, `size: Theming.fontSizeSmall`, `color: Theming.surfaceOn`, `linkColor: Theming.primary`.
*   **Public API:**
    *   `weight` (`enum Weight`, Default: `Regular`): `Light`(300) / `Regular`(400) / `Medium`(500) / `DemiBold`(550) / `Bold`(600). Resolves `font.variableAxes` for Flex (`fontAxesBold` = 600) and enum `font.weight` for mono/nerd fonts (`Bold` = 700) automatically.
    *   `size` (alias → `font.pixelSize`): set from `Theming.fontSize*` tokens.
    *   `axes` (`var`, Default: `null`): raw `variableAxes` override for off-ladder values (e.g. `{ "wght": 900, "wdth": 100 }` hero digits); wins over `weight`.
*   **Standard `Text` properties still apply:** `font.features: { "tnum": 1 }` for tabular digits, `font.family: Theming.fontFamilyMono` overrides, `elide`, `wrapMode`, `textFormat`, `Layout.*`.
*   **Scaling/rotating text:** override `renderType: Text.QtRendering` on the instance (font-rendering.md §2).
*   **Size mapping policy:** call-site sizes map to the nearest `Theming.fontSize*` token within ~12%; display heroes beyond the ladder (36–76px) keep raw `× Theming.fontMultiplier` expressions.

### 6.1 `MatusIcon`
Material Symbols icon text element with variable-font axes. Extends `Text`. All icons must use `MatusIcon` instead of bare `Text` — see [font-rendering.md](font-rendering.md).
*   **Properties:**
    *   `fill` (`real`, Default: `0`): 0 = outlined, 1 = filled icon variant.
    *   `grad` (`int`, Default: `Theming.fontIconGrad`): Theme-aware grade (-25 dark / 0 light).
*   **Built-in:** Sets `font.family: Theming.fontFamilyIcon`, `font.hintingPreference: Font.PreferNoHinting`, and `font.variableAxes` with `FILL`/`GRAD`/`opsz`/`wght` (opsz tracks pixel size, wght mirrors inherited weight).
*   **Usage:** Override `text`, `color`, `font.pixelSize`, `Layout.*` as needed. Use `fill: 1` for filled icons.

### 6.2 `RoundCorner`
Shape that renders a precise 90-degree quarter circle. Used for hugging panels.
*   **Properties:**
    *   `corner` (`enum`, Options: `TopLeft`, `TopRight`, `BottomLeft`, `BottomRight`).
    *   `implicitSize` (`int`): Corner radius.
    *   `color` (`color`): Fill color.
*   **Rule:** Always uses `Shape.CurveRenderer` for anti-aliasing. Do not use `layer.enabled` to clip corners.

### 6.3 `MatusRipple`
Shader-driven circular ink ripple overlay.
*   **Pattern:** Attach as `anchors.fill: parent`, call `triggerRipple(mouse.x, mouse.y)` on click. Uses `quickshell/Shaders/qsb/ripple.frag.qsb`.
*   **Slot variant (`MatusSlotRipple`):** Bar-widget subclass owning the seam-aware corner contract — `slotStartRadius`/`slotEndRadius` (height/2 pill defaults) map to the per-corner radii, and `MatusBarSection` injects segmented group radii into the host widget's aliases of them. Widgets never repeat the corner mapping inline.

### 6.4 `MatusCircularProgress`
Determinate or indeterminate circular progress indicator.
*   **Features:** Uses anti-aliased SVG arc parsing. Indeterminate mode uses infinite spinning loop. Center slot customizable via `contentItem` alias (or the lighter built-in `iconName` Material Symbol).
*   **Wavy mode (`type: Type.Wavy`):** Replaces the `Shape` arcs with a GPU procedural fragment shader (`wavyprogress.frag`, SDF arc with a sine-modulated radius — see `quickshell/Shaders/README.md`). Extra properties: `frequency` (wave count around the ring), `amplitudeMultiplier` (wave depth relative to `thickness`), `phase` (static phase offset), `animated` (gates the looping phase flow). The `revealActive`/`revealDelay` reveal gate plays the wavy sweep the same way. No consumer yet — kept as a library primitive like `MatusProgressIndicator`.
*   **Open reveal (`revealActive`, Default: `true`):** Slider-style reveal gate — while `false` the sweep holds at 0; flipping `true` sweeps the arc to its value with the fast spatial spring (`Behavior on _sweepAngle`, overshoots in the Expressive scheme), the same reveal `MatusSlider` plays via `revealActive` when its holder popout opens. Pass the holder's `isOpen` to replay the sweep on every open (used by the SystemMonitor rings). **`revealDelay` (`int`, Default: `0`):** ms (scaled by `MatusConfig.animation.speedScale`) the gate waits after `revealActive` flips true before the sweep plays — set it past the hosting popout's open duration so the panel is visibly on screen first (SystemMonitor cards use `200`); `0` gates instantly. Also handles construction-while-open (delayed hosts kick the timer from `Component.onCompleted`).

### 6.5 `MatusLoadingIndicator`
Linear **indeterminate** loading indicator — the Material Android "disjoint" linear progress (matching MDC-Android's `LinearIndeterminateDisjointAnimatorDelegate`, the same look Caelestia's nexus Wi-Fi page uses). Two `primary` segments sweep left→right with staggered timing over an 1800ms cycle on a `secondaryContainer` track. Used for the Control Center Wi-Fi/Bluetooth scanning state.
*   **Properties:**
    *   `running` (`bool`, Default: `false`): Gates the master 0→1 progress animation and fades the content out when `false`. Height is a constant `barHeight` slot (the surrounding layout never shifts when scanning starts/stops).
    *   `trackColor` (`color`, Default: `Theming.secondaryContainer`): Full-width rounded background track.
    *   `indicatorColor` (`color`, Default: `Theming.primary`): The two sweeping segments.
    *   `barHeight` (`real`, Default: `Theming.spacingSm` = 4px): Track/segment height.
*   **Implementation:** A single `NumberAnimation` drives `_progress` 0→1 (1800ms, linear, looping). Each of the four segment edges (seg1 left/right, seg2 left/right) is computed per-frame from `_progress` via a JS cubic-bezier solver (WebKit `UnitBezier` Newton-Raphson) using the exact MDC constants — durations `[533, 567, 850, 750]`, delays `[1267, 1000, 333, 0]`, curves `[(0.2,0,0.8,1), (0.4,0,1,1), (0.0,0,0.65,1), (0.1,0,0.45,1)]`. This is a pure-QML port (no native plugin). Set `Layout.fillWidth: true` at the use site.

### 6.6 `MatusProgressIndicator`
Determinate M3 linear progress indicator (MDC `LinearProgressIndicator` with `gapSize` + stop indicator): active capsule left, `gapSize` gap, remaining track capsule, second gap, and a round stop dot pinned at the right end. As `progress` grows, the active capsule consumes the track — both gaps and the dot collapse naturally near 1.0 with no special-casing. Currently unused (the notification popup timeout bar that consumed it is disabled); kept as a library primitive.
*   **Properties:**
    *   `progress` (`real`, Default: `0.0`): 0–1 fill level.
    *   `progressColor` (`color`, Default: `Theming.primary`): Active capsule + stop dot.
    *   `trackColor` (`color`, Default: `Theming.withAlpha(progressColor, 0.2)`): Derives from `progressColor` unless overridden.
    *   `thickness` (`real`, Default: `Theming.spacingSm`): Capsule height; bar is vertically centered within the item's `height`.
    *   `showStopIndicator` (`bool`, Default: `true`): Right-end stop dot.
    *   `gapSize` (`real`, Default: `4`): Gap between active/track and track/dot.
    *   `dotSize` (`real`, Default: `thickness`): Stop dot diameter.
    *   `animate` (`bool`, Default: `true`) / `animationDuration` (`int`, Default: `100`): Linear `Behavior on _progress` smoothing discrete progress steps (e.g. `NotifData`'s 100ms countdown ticks interpolate into a continuous sweep). Set `animate: false` for instant jumps.

### 6.7 `MatusSpinner`
Rotating "sync" icon for loading/scanning states. Inherits from `Text`, so `color`, `font.pixelSize`, `opacity`, and `Layout.*` properties can be overridden directly.
*   **Properties:**
    *   `running` (`bool`, Default: `true`): Starts/stops the rotation animation.
    *   `speed` (`int`, Default: `1500`): Full rotation duration in ms.

### 6.8 `MatusDivider`
Thin visual divider line. A `Rectangle` at `1px` height using `Theming.outlineVariant`. Override `width` or `visible` for special cases. Used between sections in the Control Center and Hub.

### 6.9 `MatusWavyDivider`
Sinusoidal flowing divider line rendered by a GPU SDF shader (`wavydivider.frag`): the phase loops continuously so the wave appears to flow along the line (2200 ms cycle, speed-scale aware). Sole consumer: the dashboard weather hero.
*   **Properties:**
    *   `running` (`bool`, Default: `true`): Gates the phase flow animation.
    *   `horizontal` (`bool`, Default: `false`): Lay the wave along the width instead of the height.
    *   `lineColor` (`color`, Default: `Theming.primaryContainerOn`): Wave stroke color.
    *   `thickness` / `amplitude` (Defaults: `2` / `5` × `Theming.paddingMultiplier`): Stroke width and wave height.
    *   `frequency` (`real`, Default: `3.5`): Wave cycles along the line.

### 6.10 `MatusMaskedImage`
Image clipped to a rounded shape via a native `ClippingRectangle` (single FBO allocation — replaced the old multi-pass `MultiEffect` mask workaround). Exists because plain `Item` clipping ignores `radius` — aspect-**crop** images bleed past rounded/circular container corners. Use for any cropped image inside a shaped container (notification previews, avatars, thumbnails). Aspect-*fit* images never bleed and don't need it.
*   **Properties:**
    *   `source` / `sourceSize` / `cache` (aliases to the inner `Image`).
    *   `margins` (`int`, Default: `0`): Inset between the shape bounds and the image content.
    *   `radius` (`real`, Default: `0`): Native `ClippingRectangle` corner radius (bind to the host container's radius, e.g. `width / 2` for circles).
    *   `fallbackIcon` (`string`, Default: `""`): Material Symbol shown centered while the image is absent/loading (`status !== Ready`). Styled by `fallbackIconColor` (Default: `Theming.surfaceOn`), `fallbackIconSize` (Default: `Theming.iconSize`), `fallbackIconFill` (Default: `1`).
*   **Behavior:** Always `PreserveAspectCrop`, `asynchronous`, `smooth` + `mipmap`. Fill and anchor like a plain `Image`; set `background` via the native `ClippingRectangle` `color` (Default: `"transparent"`).

### 6.11 `MatusConcavedRect`
Static concave card primitive (`quickshell/Components/Visual/MatusConcavedRect.qml`). One `Shape`/`ShapePath` fills the rounded body and concave fillets as a single silhouette, with no overlap pixels between separate primitives. It is reserved for static Hub chrome and illustrations, not animated shell backgrounds; those use the shared `BlobField` SDF union. Silhouette system overview and decision rules: [shell-silhouettes.md](shell-silhouettes.md).
*   **Properties:** `color`, `fillets` array, corner radii, and body position/size.
*   **Current use:** `WallpaperFloatingBar.qml` and `HubDockIllustrator.qml` use this component. Parent hover scaling in `HubBentoGrid` scales the complete path without exposing seams.

### 6.12 `MatusScrollBar`
Styled M3 scrollbar indicator (`quickshell/Components/Visual/MatusScrollBar.qml`) with animated handle fade-in on user scrolling and custom track geometry.

### 6.13 `MatusFadeEffect` (`quickshell/Components/Visual/`)
Top and bottom alpha gradient fade shader for scrollable containers. Blends viewport edge boundaries cleanly to transparent, preventing sharp clipping of scrollable list rows.
*   **Properties:**
    *   `source`: Target Item or Flickable to apply edge fading to.
    *   `topFade` / `bottomFade` (`bool`, Default: `true`): Toggle per-edge fade effects.
    *   `fadeSize` (`real`, Default: `32`): Height of the gradient transition in pixels.

### 6.14 `MatusFadeFlickable` (`quickshell/Components/Visual/`)
Composite wrapper combining `Flickable` with `MatusFadeEffect` and `MatusScrollBar` into an out-of-the-box scrollable container with soft top/bottom edge fading.

### 6.15 `MatusSwapText` (`quickshell/Components/Visual/`)
Text label that plays an expressive vertical slide + fade swap whenever its `text` changes: the old text slides up and fades out (fast effects, `curveStandardAccel`), the new text settles in from below (default effects, `curveStandardDecel`) inside a clipped viewport. Wraps a `MatusText` — the standard `MatusText` API passes through (`color`, `weight`, `size`, `family`, `axes`, `features`, `elide`, alignments, `renderType`), plus `swapShift` (slide distance, Default: `6 * paddingMultiplier`). Swap is edge-aware: changes while invisible or before initialization hard-swap silently, and unchanged text never re-triggers. Used by ActiveWindow (app id + title), MediaPlayer labels, and SystemMonitor readouts. Width tracks the elide constraint (`Layout.maximumWidth`) when set.

### 6.16 `MatusWallVisual` (`quickshell/Components/Visual/`)
Wallpaper thumbnail visual — an `Image` that resolves any wallpaper path (local still, video, or Wallpaper Engine item) to its skwd thumb/poster URL via `MatusWallpaperService.thumbUrl()`, decodes bounded at `thumbDecodeSize`, and self-heals: `ensure_thumb` fires on `Image.Error` and the daemon's `thumb_ready` completion forces a source reload (imperative clear + reassign, so `cache: false` is mandatory). Replaces the per-consumer `applySource()`/`thumb_ready` `Connections` boilerplate that was duplicated across `ControlCenterHeader`, `WallpaperPicker` grids, and the launcher `WallpaperView` carousel. Fill/anchor like a plain `Image` (`PreserveAspectCrop` default); consumers wrap it in their own `ClippingRectangle` and add chips/scrims on top. One deliberate behavior note: banners that previously showed the full-res file for static wallpapers now show the skwd thumb (640px webp) — visually identical at thumbnail sizes, with the self-heal regenerating a missing thumb on demand.

### 6.17 `LiquidShape` (`quickshell/Components/Visual/`)
Liquid level indicator inside an M3 Expressive `MaterialShape`: backdrop + live undulating wave surface rendered in a single GPU fragment shader pass (`quickshell/Shaders/qsb/liquidshape.frag.qsb`), masked by a static-grabbed `MaterialShape` texture (`ShaderEffectSource { live: false }`, re-grabbed only on shape/size change). Includes a dual-tone centered `MatusIcon` whose submerged portion uses `accentOn`.
*   **Properties:** `implicitSize` (`real`, Default: `48 * paddingMultiplier`), `fillLevel` (`real`, `0–1`), `shape` (`MaterialShape.Shape`, Default: `Gem`), `iconName` (`string`), `accent` / `accentOn` / `waveColor` / `backdropColor` (`color`), `active` (`bool`, Default: `false` — runs `FrameAnimation` wave + opening splash decay while true; idle renders a static level).

### 6.18 `MatusDitherBlur` (`quickshell/Components/Visual/`)
Single-pass GPU liquid frosted bokeh blur backdrop (`quickshell/Shaders/qsb/ditherglass.frag.qsb`): Golden-Angle Fermat spiral bokeh blur with 4×4 Bayer micro-dither, real-time screen UV tracking, and SDF rounded-box cutout with luminous rim glow. Falls back to a solid `fallbackColor` `Rectangle` while the wallpaper texture loads.
*   **Properties:** `cornerRadius`, `blurRadius` (`0.024`), `ditherStrength` (`0.015`), `frostOpacity` (`0.18`), `brightnessBoost` (`0.08`), `saturation` (`1.25`), `rimGlow` (`0.70`), `tintColor`, `highlightColor`, `fallbackColor`, `wallpaperSource` (Default: `MatusWallpaperService.stillImageUrl`), plus `screenWidth` / `screenHeight` / `canvasX` / `canvasY` / `visualScale` for UV mapping.

### 6.19 `MatusSupersampled` (`quickshell/Components/Visual/`)
Supersampling wrapper for raster/vector content (e.g., `Canvas`, dials): expands an internal `holder` item by `effectiveScale` (`clamp(renderScale, 1.0, 3.0)`) and counter-scales (`1.0 / effectiveScale`) back to natural bounds.
*   **Properties:** `renderScale` (`real`, Default: `1.0`), `content` (default alias → `holder.data`).

---

## 7. Shapes (`quickshell/Components/Shapes/`)

### 7.1 `MaterialShape`
Thin wrapper around the [`M3Shapes`](https://github.com/soramanew/m3shapes) Qt QML plugin (AUR: `qt6-m3shapes-git`), exposing all 35 M3 Expressive shape presets. **No `Matus` prefix** — deliberate, since the wrapper is literally a Material shape. The plugin type is a GPU scene-graph item (`QQuickItem` with analytic-antialiased shaders), imported as `import M3Shapes as M3` inside the wrapper only — consumers keep using `import qs.Components.Shapes`.
*   **Renderer note:** GPU scene-graph with analytic antialiasing (custom `.qsb` shaders) — safe for frequently-animating shapes; no supersampling/multisampling needed (the canvas-era workarounds have been removed). One caveat: when a shape feeds a `MultiEffect` as `maskSource` (e.g. button ripples), Qt requires the mask item to be a flattened texture — keep `layer.enabled: true` (+ `layer.smooth: true`) on the shape for that purpose only.
*   **Morph animation:** the plugin automatically morphs between shapes over 350ms (spring-like default easing) when `shape`/`shapeString` changes. Tunable via inherited `animationDuration`/`animationEasing`; manual morph control via `fromShape`/`toShape`/`morphProgress`.
*   **Properties:**
    *   `shape` (`Shape` enum): One of the 35 `MaterialShape.Shape.<Name>` enum values (plus plugin-only `Custom` for `customShape` polygons). The enum is inherited from the plugin's C++ type — always reference values symbolically, never as ints (`Custom = -1` shifts the numbering).
    *   `shapeString` (`string`): Set shape by name (e.g. `"Pill"`, `"Ghostish"`). Mapped via the wrapper's `shapeMap`; falls back to `Circle` for unknown strings.
    *   *Inherited from the plugin*: `color` (default black — always set it explicitly), `implicitSize` (sets both `implicitWidth` and `implicitHeight`), `strokeColor`, `strokeWidth`, `animationDuration`, `animationEasing`, `fromShape`, `toShape`, `morphProgress`.
*   **Usage:**
    ```qml
    import qs.Components.Shapes

    MaterialShape {
        shapeString: "Clover4Leaf"
        color: Theming.primaryContainer
        implicitSize: 48
    }
    ```
*   **35 available shapes** (enum value / shapeString): `Circle`, `Square`, `Slanted`, `Arch`, `Fan`, `Arrow`, `SemiCircle`, `Oval`, `Pill`, `Triangle`, `Diamond`, `ClamShell`, `Pentagon`, `Gem`, `Sunny`, `VerySunny`, `Cookie4Sided`, `Cookie6Sided`, `Cookie7Sided`, `Cookie9Sided`, `Cookie12Sided`, `Ghostish`, `Clover4Leaf`, `Clover8Leaf`, `Burst`, `SoftBurst`, `Boom`, `SoftBoom`, `Flower`, `Puffy`, `PuffyDiamond`, `PixelCircle`, `PixelTriangle`, `Bun`, `Heart`.

### 7.2 `MaterialWatermark`
The M3 "nothing" empty-state watermark — a static cluster of three `MaterialShape`s (Arrow top-center, SoftBurst bottom-left, mirrored and slightly rotated Slanted bottom-right). Used as a decorative placeholder above empty-state text (e.g. disabled wallpaper preview in StyleHome and WallpaperPicker). **No `Matus` prefix** — matches the `MaterialShape` family naming.
*   **Properties:**
    *   `color` (`color`): Cluster tint. Defaults to `Theming.withAlpha(Theming.surfaceVariantOn, 0.08)` — keep low-contrast against the host surface.
*   **Geometry:** Implicit size `120 × 96` scaled by `Theming.paddingMultiplier`; individual shapes scale with the same multiplier.
*   **Usage:**
    ```qml
    import qs.Components.Shapes

    MaterialWatermark {
        Layout.alignment: Qt.AlignHCenter
    }
    ```

### 7.3 `MaterialStateCookie`
Big state-morphing cookie shape with centered icon/text content — the empty/disabled-state visual for Control Center details (Network, Bluetooth) and the notification panel. Root type is `MaterialShape`; inherits the `MaterialShape.Shape` enum directly. **No `Matus` prefix** — part of the `MaterialShape` family.
*   **Properties:**
    *   `iconName` (`string`, Default: `""`), `labelText` (`string`, Default: `""`): Centered content; visibility gated by `contentMode`.
    *   `shape` (`MaterialShape.Shape` enum, Default: `MaterialShape.Shape.Cookie9Sided`): Inherited from `MaterialShape`. Set to any `MaterialShape.Shape` (e.g. `Cookie7Sided`, `Cookie6Sided`, `SoftBurst`).
    *   `contentMode` (`ContentMode` enum, Default: `IconAndText`): `IconOnly`, `TextOnly`, `IconAndText`.
    *   `containerColor` / `iconColor` / `textColor` (`color`): Defaults follow `Theming.primaryContainer`(+On).
    *   `size` (`real`, Default: `112 * Theming.paddingMultiplier`): Sets `implicitSize`.
    *   `verticalCenterOffset` (`real`), `spacing` (`real`).
*   **Leap animation:** `triggerLeap()` rotates the shape from −35° back to 0 via an underdamped spring (stiffness=180, ζ=0.99); the inner content counter-rotates to stay upright.

### 7.4 `MaterialLoadingIndicator`
Circular loading indicator with a morphing M3 shape inside. Cycles through 6 M3 Expressive shapes (`SoftBurst → Cookie9Sided → Pill → Sunny → Cookie4Sided → Oval`) every 650ms. Pentagon is excluded — its centroid is off-center (AABB-centered ≠ centroid-centered), causing wobble during rotation (Caelestia drops it for the same reason in icon contexts). The shape morph uses the M3Shapes plugin's built-in auto-morph (350ms spring-like easing). A continuous linear base rotation (0→360 over 4666ms) plus a per-leap underdamped spring (stiffness=180, ζ=0.99) drive the twist (`pos * 60°`) and scale pulse (`1 + vel * 0.14 / v_max`) concurrently (Caelestia approach). Uses `MaterialShape` internally. **No `Matus` prefix** — deliberate exception matching the upstream component name (same convention as `MaterialShape` itself). Heavier than `MatusSpinner`; prefer the spinner for compact/list-row contexts and this one for larger placeholder areas (thumbnail grids, media art loading, full-panel loading states).
*   **Properties:**
    *   `loading` (`bool`, Default: `true`): Gates all animations. Set to `false` to stop spin/leap.
    *   `implicitSize` (`real`, Default: `48`): Sets both `implicitWidth` and `implicitHeight`. Inner shape auto-scales to 0.7× this value, pulsing up to ±14% during each leap.
    *   `containerColor` (`color`, Default: `Theming.primaryContainer`): Background circle fill.
    *   `shapeColor` (`color`, Default: `Theming.primary`): Inner morphing shape fill.
*   **Pattern:** Always pair with `visible: loading` so the component both stops animating and unhooks from the render tree when idle — animations stay running otherwise (see `quickshell/Modules/Hub/WallpaperPicker/WallpaperMediaCard.qml` and `WallpaperWorkshopCard.qml` for the reference wiring inside thumbnail cards).

### 7.5 `MaterialShapeIcon`
Compact, expressive spinning and morphing shape icon ported from ii-p3drovfx (`MaterialShapeWrappedMaterialSymbol` + `SearchBar`). Wraps a GPU `MaterialShape` with a centered `MatusIcon` that **counter-rotates** so the glyph remains perfectly upright while the outer shape spins, leaps, or morphs. **No `Matus` prefix** — part of the `MaterialShape` family.
*   **Properties:**
    *   `iconName` (`string`, Default: `""`): Material Symbols icon identifier.
    *   `iconSize` (`real`, Default: `20 * fontSizeMultiplier`): Sizing of the inner glyph.
    *   `iconFill` (`real`, Default: `1.0`): Material Symbols variable axis fill (0 outlined, 1 filled).
    *   `padding` (`real`, Default: `8 * paddingMultiplier`): Inset margin between icon and shape perimeter.
    *   `active` (`bool`, Default: `false`): Toggles morphing between `restShape` and `morphShape` + color change.
    *   `containerColor` / `activeContainerColor` / `inactiveContainerColor` (`color`): Background shape fills (`primaryContainer` / `surfaceContainerHighest`).
    *   `iconColor` / `activeIconColor` / `inactiveIconColor` (`color`): Glyph colors.
    *   `restShape` / `morphShape` (`enum`, Default: `Cookie9Sided` / `SoftBurst`): Rest and active M3 shape presets.
    *   `cycleShapes` (`var`, Default: array of 10 smooth silhouettes): Curated sequence for search/progress cycling.
    *   `cyclingEnabled` (`bool`, Default: `false`), `currentShapeIndex` (`int`, Default: `0`).
    *   `spinVelocity` (`real`, Default: `720`): Angular velocity for continuous rotation tracking via `SmoothedAnimation`.
    *   `leapOnHover` (`bool`, Default: `false`), `leapOnActive` (`bool`, Default: `false`): Triggers underdamped spring leap.
*   **Methods:**
    *   `advanceShape()`: Advances to the next silhouette in `cycleShapes` and spins by one division (`360 / cycleShapes.length`).
    *   `triggerLeap()`: Plays an underdamped spring leap rotation (−35° to 0°).
*   **Usage:** Used in Hub page headers (`HubPageBase.qml`), search bars, and settings row icons.

### 7.6 `ClippingMaterialShape`
Clips arbitrary child content through a `MaterialShape` using Quickshell's native `cliprect.frag.qsb` shader, preserving the shape's analytic anti-aliasing without `MultiEffect` mask-pair overhead.
*   **Properties:** `shape` (`MaterialShape.Shape`, Default: `Circle`), `color` (`color`, Default: `"transparent"`), `implicitSize` (`real`, Default: `56`), `maskX` / `maskY` / `maskWidth` / `maskHeight` / `maskScale` / `maskRotation`, `morphDuration` (`int`, Default: `MatusMotion.durationFastSpatial`), `fromShape` / `toShape` / `morphProgress` (aliases to inner `MaterialShape`), `content` (default alias).

### 7.7 Shape plugin dependency (`qt6-m3shapes-git`)
Shape rendering is provided by the external [`M3Shapes`](https://github.com/soramanew/m3shapes) Qt QML plugin, installed from the AUR as `qt6-m3shapes-git` (Apache 2.0; listed in `install.sh`). It installs to `/usr/lib/qt6/qml/M3Shapes/` with a real `qmldir` + `m3shapes.qmltypes`, so both the QML engine and qmlls resolve `import M3Shapes` through the default system import path — no scanner involvement (Quickshell's scanner only tracks `qs.*` and quoted imports; bare module imports are left to the engine).
*   **Import only inside the wrapper:** `MaterialShape.qml` imports it as `import M3Shapes as M3` — the alias avoids colliding with the wrapper's own type name. Consumers must keep importing `qs.Components.Shapes` instead.
*   **Custom shapes:** the plugin exposes polygon factories directly on the item (`polygon()`, `regularPolygon()`, `star()`, `rectangle()`, `squircle()`, `point()`) for use with the `Custom` enum value and `customShape`/`customFromShape`/`customToShape` properties.
*   **History:** previously vendored as `end-4/rounded-polygon-qmljs` (JS/Canvas port, now removed); replaced by the C++ GPU plugin. The `*/vendor/*` lint exclusions in `scripts/dev/check.sh` + `scripts/dev/qml-lint-conventions.py` remain as the precedent for any future vendored library.

---

## 8. Animations (`quickshell/Components/Animations/`)

Staggered entrance animation presets for panel content. Each is a standalone `SequentialAnimation` taking an unscaled `delayBase` (ms, scaled by `MatusConfig.animation.speedScale` via `MatusMotion.scaledMs()`) plus a `reset()` that stops the animation and restores the target's pre-entrance state. Hosts keep the warm-loader restart pattern: call `reset()` on every element, then `start()` — typically via `Qt.callLater` on open (see `HomeClock`, `WeatherHero`, and the SystemMonitor cards for reference wiring). **No `Matus` prefix on the presets** — short verb-noun names read best at animation call sites. (The folder also hosts the `MatusAnim`/`MatusColorAnim` primitives — preconfigured `NumberAnimation`/`ColorAnimation` types wired to `MatusMotion` token pairs — which keep the standard prefix.)

### 8.1 `PopAnim`
Text pop-in: opacity fade (slow effects) paired with a springy scale settle (fast spatial).
*   **Properties:** `target` (`Item`), `delayBase` (`int`, Default: `0`), `fromScale` (`real`, Default: `0.9`).

### 8.2 `SlideAnim`
Slide-in: opacity fade paired with a horizontal `Translate` settle (fast spatial, decel). The offset sign sets the entry direction — negative slides in from the left, positive from the right.
*   **Properties:** `target` (`Item`, the opacity target), `slide` (`Translate`, the x target), `offset` (`real`, Default: `0` — pre-entrance x), `delayBase` (`int`, Default: `0`).

### 8.3 `ShapeSettleAnim`
M3 shape settle: a long expressive scale spring paired with a rotation decel (~1120ms base — longer than any house motion token, so it stays a raw scaled value).
*   **Properties:** `target` (`Item`), `delayBase` (`int`, Default: `80`), `settleBase` (`int`, Default: `1120`), `fromScale` (`real`, Default: `0.8`), `fromRotation` (`real`, Default: `-15`), `rotating` (`bool`, Default: `true`) — set `false` for scale-only hosts; the rotation leg collapses to zero duration.

### 8.4 `FadeAnim`
Opacity-only fade-in (slow effects) — the lightest entrance, for secondary text.
*   **Properties:** `target` (`Item`), `delayBase` (`int`, Default: `0`).

### 8.5 `RevealAnim`
Trigger-driven reveal: replays fade (slow effects) + scale settle (fast spatial) + optional `Translate` slide every time `trigger` flips true, and auto-resets while false so the next reveal always animates — no manual `reset()`/`start()` wiring. Use it when the *visibility itself* is the event (dashboard tab switches, mode flips like Timer setting→countdown or Alarm list→sheet); use the manual presets above when the host owns the replay lifecycle. A `Component.onCompleted` safety net plays the reveal when constructed while already triggered (same race guard as the warm-loader restart pattern).
*   **Properties:** `target` (`Item`), `trigger` (`bool`, Default: `false`), `slide` (`Translate`, optional), `vertical` (`bool`, Default: `false` — slide on y instead of x), `offset` (`real`, Default: `0` — pre-entrance slide distance; negative enters from the left/top, positive from the right/bottom), `fromScale` (`real`, Default: `1.0`), `delayBase` (`int`, Default: `0`).
*   **Reference wiring:** `ClockTools` (strip drop + pill pop + staggered tab labels on open), `TimerTab`/`AlarmTab` (root reveal on `isOpen`, directional `±offset` reveals on mode flips).

### 8.6 `MatusJelly`
Velocity-driven squash/stretch spring for blob-field feeders (Caelestia `BlobRect` physics: stiffness 200, damping 16, 35% clamp). Feed a pixel extent as `source`; `stretch` peaks above 1 while it **closes** and wobbles back to rest after it settles — opening only deforms at the much smaller `openGain`, so reveals stay clean. Integrates on the window frame clock (`Window.afterAnimating` + `update()` keep-alive) and only while alive — no idle timers. Consumers pass `stretch` through `BlobJelly.rectFor()` for silhouette descriptors and `matrixFor()` to selected content surfaces.
*   **Properties:** `source` (`real`, px extent whose velocity drives the spring), `gain` (`real`, Default: `0.006` — closing velocity→stretch, normalized to the extent), `openGain` (`real`, Default: `0.002`), `maxStretch` (`real`, Default: `0.35`), `stretch` (`readonly real`, the deform output).
*   **Functions:** `stretchFor(intensity)` → the stretch scalar attenuated by `intensity` (Default: `1`); `matrixFor(width, height, motionVertical, atStart, compressPerpendicular, intensity)` → `Qt.matrix4x4` content deformation pinned at the dock edge; perpendicular compression can be disabled for edge-anchored popouts, `intensity` lets content follow its blob at partial strength.
*   **Reference wiring:** the bar (hugging + waterdrop), popouts, launcher drawer, dock preview, island viewport, and waterdrop/hugging sidebar pair content transforms with their close-biased springs; mask hitboxes stay transform-free. The sidebar's connected hugging frame-fill band itself stays rigid.

### 8.7 `MatusSlapJelly`
Slap-class `MatusJelly` preset (`gain: 0.04`, `maxStretch: 0.2` — ~7x the launcher-class gain so a small across extent still reaches a visible wobble; clamped from 0.08/35% after user testing). Use it for springs that also drive a frame-band slap; blob-only springs stay on the `MatusJelly` defaults unless a surface needs its own tuning. Both tuning pairs live in `BlobJelly.js` (`slapGain`/`slapMaxStretch`, `deepSlapGain`/`deepSlapMaxStretch` — the deep pair is preset via `MatusJellySurface.dentSlap`, which also implies `separateDentSpring`). Slap-class springs running at reduced speed (the shared blob reveal recipe: bar pill, drawer reveal, sidebar sheet, Hub preview) use the `MatusNotchJelly` preset.
*   **Reference wiring:** `BarFieldShapes` section springs, `BarPopout`'s dent spring, and the waterdrop sidebar spring.

### 8.8 `MatusNotchJelly`
`MatusSlapJelly` preset at reduced speed (`stiffness: 100`, `damping: 11` — same bounce, slower ring-down) for shared blob reveal surfaces (bar pill, sidebar sheet, Hub preview).

### 8.9 `MatusJellySurface`
Composes a blob `MatusJelly` spring with an optional separately tuned dent `MatusJelly` spring for one closing surface, exposing unified `stretch`, `dentStretch`, `active`, `dent` descriptor, `matrixFor()`, and `rectFor()`.
*   **Properties:** `source` (`real`), `driveGated` (`bool`), `blobSlap` (`bool`), `blobGain` / `blobMaxStretch` / `blobStiffness` / `blobDamping`, `dentEnabled` (`bool`), `dentGain` / `dentMaxStretch`, `dentSlap` (`bool`), `separateDentSpring` (`bool`), `dentX` / `dentY` / `dentReach` / `dentThickness`.

### 8.10 `FrostMorph`
Transition-window `MultiEffect` blur wrapper (`progress`: `0 → 1`): blurs content while a morph or crossfade clock is mid-flight (`layer.enabled: progress < 0.999`) and sharpens it at settle with the layer disabled at rest.
*   **Properties:** `progress` (`real`, Default: `1` — `0` = fully frosted, `1` = sharp/idle), `blurMax` (`int`, Default: `24`).

---

## 9. Related: `MatusOverlays` (Core Singleton)

Inter-module signal hub (`qs.Core`, file `quickshell/Core/MatusOverlays.qml`) that decouples bar toggle widgets from their target panels. Instead of injecting panel references into widgets, widgets emit signals via `MatusOverlays` and the shell root wires them to the appropriate panel's `toggle()`.
*   **Properties:** `barContent` (`var`), `drawersContent` (`var`) — registry slots filled by each module's `Component.onCompleted`; `activePopups` (`int`) — open-panel counter driving bar auto-reveal. `shellReady` (`readonly bool`) — composite readiness gate (`configLoaded && barContent && drawersContent`) that visible shell surfaces gate their reveal on. See [startup-and-boot.md](../architecture/startup-and-boot.md).
*   **Signals:** `toggleControlCenter()`, `togglePowerMenu()`, `toggleNotifPanel()`, `toggleMediaPlayer()`, `togglePowerProfile(var anchorWidget)`, `toggleSystemMonitor()`, `toggleLauncher()`, `toggleWallpaperPicker()` (back-compat — routes through `Hub.toggleWallpaperPicker()`), `toggleHub()`, `pickColor()`, `showTextOsd(string icon, string text)`. Anchor-carrying signals (`togglePowerProfile`, `toggleDashboard`) are routed by the shell root via `loader.toggleAs("toggleWithAnchor", [widget])` so warm loaders receive the triggering widget for `SizeMode.Small` anchoring.
*   **Pattern:** Bar widgets call `MatusOverlays.toggleControlCenter()` in `onClicked`. The shell root has a `Connections { target: MatusOverlays }` that routes each signal to the corresponding panel instance. This avoids tight coupling between widget Loaders and panel singletons.
