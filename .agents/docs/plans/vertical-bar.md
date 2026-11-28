<!--
Agent Navigation Card:
- Domain: Vertical Bar (left/right) Architecture & Phased Implementation Plan
- Primary Code Locations: quickshell/Modules/Bar/BarContent.qml, quickshell/Modules/Bar/BarBackground.qml, quickshell/Modules/Bar/Components/, quickshell/Modules/Bar/Widgets/, quickshell/Modules/Bar/Popout/BarPopout.qml, quickshell/Modules/Bar/Popout/BarPopoutBackground.qml, quickshell/Modules/Bar/Popout/Dashboard/, quickshell/Modules/Bar/Island/, quickshell/Modules/UnifiedShell/
- Key Symbols: MatusConfig.bar.position, BarContent.isVertical/isLeftBar/isRightBar, BarPopout.PositionMode.EdgeAnchoredTop, MatusOverlays.toggleDashboard, DynamicIsland
- Related Docs: ../architecture/bar-panels.md, ../architecture/bar-popouts.md, ../architecture/unified-shell.md, ../constraints/performance.md, ../constraints/gotchas.md, ../ui/design-tokens.md, ../ui/motion-and-shapes.md
- Relevant Skills: code-structure, frontend-design, code-convention
-->

# Vertical Bar — Phase-by-Phase Implementation Plan

> **Status: Implemented (PR #262 `feat/verticalBar`, Phases 0–8 live).** This file is the as-built record now, not a pre-code proposal.
> Post-plan nitpicks landed in-session and are logged in [§14](#14-as-built-follow-up-nitpicks-from-implementation). New dedicated doc: `../architecture/island-and-dashboard.md`. Code is the source of truth — if this plan and the code disagree, trust the code and update this plan.
> Before every edit: check `git status`, read the actual file you are about to touch, diff the
> current API against the line numbers/names below (they drift), run `make qml-lint` after
> each QML phase, and update this plan or the architecture docs if the code turns out different.
> For every widget task, re-check the reference shell first (see [§1.4](#14-reference-shell-end4-pc--how-to-use-it))
> — do not copy widget geometry from memory.

## 0. How to use this plan (mandatory pre-flight)

Per `AGENTS.md` "Start here", every phase starts with:

1. Load the relevant skills by reading their `SKILL.md`:
   - `.agents/skills/code-structure/SKILL.md` (where each piece belongs: Core vs Services vs Components vs Modules vs Backend).
   - `.agents/skills/frontend-design/SKILL.md` (M3 Expressive, tokens, component catalog, bar-widget chrome ownership).
   - `.agents/skills/code-convention/SKILL.md` for any QML refactor (authoritative style rules).
2. Read the mandatory constraint docs **in full** before touching layout code:
   - `.agents/docs/constraints/performance.md` (8 ms frame budget, `layer.enabled`, `ClippingRectangle`, `Process` costs).
   - `.agents/docs/constraints/gotchas.md` (§7 double-blend fade rule, §10 hover-zone adjacency, §14 hover-sink poison, §27 opposing-anchor stretch).
3. Read the domain docs for the phase you are in:
   - Bar/widgets: `.agents/docs/architecture/bar-panels.md` + `.agents/docs/architecture/unified-shell.md` + `.agents/docs/ui/design-tokens.md`.
   - Popouts/Dashboard/Island: `.agents/docs/architecture/bar-popouts.md` + `.agents/docs/architecture/unified-shell.md` + `.agents/docs/ui/motion-and-shapes.md`.
   - Stacks/lifecycle: `.agents/docs/architecture/imports-and-vfs.md` if adding folders/files (no `qmldir` files, absolute `qs.*` imports, scanner anchor imports with `as` aliases).
4. Re-research the reference shell before widget/backdrop work (see §1.4). Never guess a Quickshell API — search the quickshell source via `opensrc` first.
5. **Current-state check**: run `git status`, re-list `quickshell/Modules/Bar/Widgets/`, `quickshell/Modules/Bar/Popout/`, `quickshell/Modules/Bar/Island/`, and re-read `BarContent.qml`, `BarPopout.qml`, `MatusConfig.qml` (`bar` adapter), `ShellBackgrounds.qml`, and `ShellOverlays.qml` from disk. If any assumption below no longer matches, stop and revise the plan before proceeding — the code is the source of truth.
6. End each phase with: `make qml-lint` (or `make qml-check`) + the phase's manual matrix (§10). Do **not** run `scripts/dev/test-shortcuts.sh` yourself.

---

## 1. Decisions locked (do not relitigate without the user)

### 1.1 Q1 — Position is a 4-way enum, default top

- `MatusConfig.bar.position: "top" | "bottom" | "left" | "right"`, default `"top"`.
- `bar.width` keeps its JSON key. Axis-swapped meaning: **horizontal = % of screen width (length); vertical = % of screen height (length)**. `bar.height` is always the bar thickness (px, `Theming.barHeight`).
- `BarContent` derives `isVertical`, `isLeftBar`, `isRightBar` (keep `isBottom`). No second boolean pair. This improves on end4's `vertical × bottom` double-duty (`bottom` repurposed as the left/right selector), which the scout flagged as fragile.
- Dock stays at the bottom (own `dock.position` logic, `DrawersContent` `dockAtTop = isBottom` remains the horizontal rule). Vertical bar must inset the dock corner so it never slides under the side bar (Phase 1.4).

### 1.2 Q2 — Port every widget, using end4 as the vertical reference

- Ship all Matushell widgets in vertical mode. No allowlist v1.
- For each widget, follow the end4 vertical variant named in §5.4's table (same-name widgets first: `Clock`, `Workspaces`, `MediaPlayer`, `Weather`, `SystemTray`, `ActiveWindow`, `AudioVisualiser`, `SystemMonitor`, `PowerMenuToggle`, `OsIcon`, `DotSpacer`, `WallpaperToggle`). Copy the *idiom* (Row→Column, icon-only collapse, grid transpose), not end4's code verbatim — Matushell chrome/ripples/tokens differ.
- Widgets with no end4 counterpart (`ClockTools`, `IdleToggle`, `SettingsToggle`, `ThemeToggle`, badge-carrying toggles) follow the `SystemIcons` Flow pattern (`Flow{flow: vertical?TopToBottom:LeftToRight}`) and collapse to a vertical icon stack. There is no text rotation anywhere (except end4's one `BatteryGlyph` progress rotation; do not copy rotation for labels).

### 1.3 Q3 + Q4 — Dashboard and Island anchor top-center; user picks one

- On a vertical bar, **neither** Dashboard nor Island lives inside the vertical column. Both anchor **screen top-center**, independent of bar side. The user chooses which one exists via `MatusConfig.bar.island.enabled` (see §7).
- Floating vs connected follows `appearance.popoutMode` exactly as in `bar-popouts.md` §2 (connected concave fillets to the screen edge vs detached float card). Animation is the **same vertical curtain**, now from the top edge instead of from the bar. No lateral Dashboard curtain.
- **Mutual exclusion:** when `isVertical && bar.island.enabled`, the Dashboard popout loader early-returns and `MatusOverlays.toggleDashboard(view, anchor)` routes into `DynamicIsland.toggleWithView(view)` — mirroring today's horizontal `isIslandActive` routing in `ShellOverlays.qml`. `DashboardContent` stays shared by both hosts; only the host/anchor changes.
- **Connected Island merges with the frame:** when `bar.mode == "connected"` and the island is active on vertical, the island is **forced to notch** (fused to the top bezel) regardless of `bar.islandStyle`, via the existing `IslandBackground` notch branch + `IslandConnectedBackground` + `ShellBackgrounds.frameMask` top-center cutout (mirror of today's connected-isolated cutout, with the `width>0 ? width : currentWidth` fallback). In `float`/`transparent` it is a floating **pill**. Lock this unless the user explicitly overrides.
- **Consequence for `BarContent`:** the `dynamicIslandLoader` stays inside `BarContent` (still `anchors.fill: parent` on the shell) but its anchor becomes **top-center** when `isVertical`, not `horizontalCenter` inside the row. `middleSection.visible` no longer consults `isIslandActive` when `isVertical`, so the middle widgets never disappear. No new top-level `Modules/Dashboard` or `Modules/Island` — this violates the `code-structure` tiers and orphans the two-part render contract/registry.

### 1.4 Reference shell (end4-pC) — how to use it

- Fresh-refetch rule: `rm -rf ~/.opensrc/repos/github.com/pctrade/end4-pC/ && npx opensrc fetch https://github.com/pctrade/end4-pC`, then verify with `npx opensrc path https://github.com/pctrade/end4-pC`.
- Explore via `scout` subagents only (per `AGENTS.md`); do not `grep`/read the whole end4 tree in the main context.
- Key files to re-read per phase:
  - Bar core / position / backgrounds / auto-hide: `modules/common/Config.qml`, `modules/common/Appearance.qml`, `panelFamilies/IllogicalImpulseFamily.qml`, `modules/ii/bar/Bar.qml + BarContent.qml`, `modules/ii/verticalBar/VerticalBar.qml + VerticalBarContent.qml`, `modules/ii/frame/ScreenFrame.qml`, `modules/ii/bar/BarGroup.qml`.
  - Widgets: `modules/ii/bar/<Name>.qml` (catalogue in §5.4) + shared `modules/common/widgets/BarWidgetSwitcher.qml`, `Box.qml`.
  - Popouts: `modules/common/widgets/StyledPopup.qml` (`barEdge` derivation, scale origin, `cardLeft/cardTop` clamp, `flat()`/`filletSpec()`, `morphEdge`), `BarGroup.qml` (`flatTL/TR/BL/BR`).
  - Notifications/Dock (what **not** to copy): `modules/ii/notificationPopup/NotificationPopup.qml` (corner-string, *not* vertical-aware — overlaps a side bar), `modules/ii/dock/Dock.qml`, `modules/common/DockStyle.qml`, sidebars `modules/ii/sidebarLeft/SidebarLeft.qml`, `modules/ii/sidebarRight/SidebarRight.qml` (hard physical edges).
  - Deliberate divergence: end4 hides Dynamic Island in vertical (`DynamicIsland.qml` `visible/active: !vertical`, filtered in `BarConfig.qml`). **Do not copy that.** Matushell Q3/Q4 keeps the island as the top-center Dashboard alternative.

---

## 2. Current architecture (what you are modifying)

**Unified shell.** One fullscreen `matushell:shell` `PanelWindow` per screen (`UnifiedShell.qml` → `ShellWindow.qml`). Z-stack: z0 hover sink, z1 `ShellBackgrounds.qml` (single blur/shadow layer: frame ring + `BarBackground` + `DrawerBackground` + `BarPopoutBackground` + `IslandConnectedBackground`), z2 `BarContent`, z3 `ShellOverlays` (popout loaders + persistent `Notifications` toast surface), z4 `DrawersContent` (dock/launcher), z5 `ShellShortcuts`. `ShellWindow.mask = activePopups>0 ? null : ShellMask`. External surfaces by namespace: `matushell:reservation`, `matushell:notifpopup`, `matushell:snippreview`, `matushell:osd`, `matushell:adaptiveshadow` (see `AGENTS.md` Wayland namespaces table). Chrome fade rule: connected silhouette fades **once** at the `shellBackground` layer (`Theming.connectedSurfaceOpacity`), detached chrome self-fades (`Theming.floatSurfaceOpacity`) — never fade connected containers per-piece (gotchas §7).

**Bar.** `BarContent.qml` is the axis authority today but only knows `isBottom`. Length `barWidth = insetWidth × bar.width/100`, thickness `contentHeight = Theming.barHeight + Theming.barPadding`, three `MatusBarSection`s (`leftLayout/middleLayout/rightLayout`), hover zones, `revealProgress`/`revealTranslateY`, `barTopY/barBottomY/clearanceTopY/clearanceBottomY/clearanceDistance/barReservationZone`, `isFloat/isWaterdrop/isHugging/isConnectedIsolated`, island `Loader` that replaces the middle section when active. `MatusOverlays.barContent` is the single instance.

**Widget engine.** `getWidgetUrl(id) → Widgets/<Id>.qml`, `isWidgetVisible(id)`, `getSectionForWidget/getWidgetItem` (parent-chain walk). `MatusBarSection` owns a `Row` per section + `GroupSlot` (`MatusBarGroup` + `Loader` duck-types `selfChrome/noChrome/groupColor/groupStyle/slotStartRadius/slotEndRadius`). `MatusBarGroup` owns all chrome (`pills`/`segmented`/`none`, `startRadius/endRadius` from `positionIndex/positionCount`). Widgets inherit `MatusBarPillWidget` (`RowLayout`, `padLeft/padRight`, `slotStart/EndRadius`) or `MatusBarIconWidget` (square). Widgets never paint chrome.

**Popouts.** `BarPopout` (z3 content) + `BarPopoutBackground` (z1 silhouette). Geometry contract `bgX/bgY/bgWidth/bgHeight` + `isRight/isLeft`, `doubleRoundedCorners`, `contentSpatialProgress` curtain. Connected background geometry meets the bar/frame exactly and joins through the shared blob field. `computeTargetX()` (section/widget/middle + hugging docking + float safe margins), `computeTargetY()` (bar edge pin), `PositionMode` anchored/sectioned/centered, `SizeMode` small/normal/big (Dashboard always centered), `isPendingBarReveal` parking, idempotent `popupRegistered` guard, `Behavior`s on `popupWidth/popupHeight`, `MatusDetailHost`. `ShellOverlays` registers loaders by key (`dashboard`, `controlCenter` warm, …) and routes `MatusOverlays.toggleDashboard` (early-return when island active).

**Dashboard / Island.** `Dashboard.qml` is a thin `BarPopout{positionMode: Centered}` over `DashboardContent.qml` (nav rail + lazy views, shared by both hosts). `DynamicIsland.qml` hosts `IslandRestState` (workspace/OSD/media/idle crossfades) + `IslandExpandedState` (which hosts `DashboardContent{showNav:false, island:true}` + `IslandPowerMenu` + `PolkitAuthCard` + `IslandNotificationPopup`), `IslandBackground` (pill/notch), `FrostMorph` viewport, `HyprlandFocusGrab`, warm `islandDashboard` loader. Horizontal island replaces the middle section and sits at `anchors.horizontalCenter` inside `BarContent`.

**Config.** `MatusConfig.bar` adapter (`position`, `mode`, `floatStyle`, `connectedShape`, `leftLayout/middleLayout/rightLayout`, `width`, `height`, `island.*`, `widgets.*`). `Theming.barHeight = bar.height × paddingMultiplier`, `Theming.barPadding`, radii tokens, `MatusMotion.*` tokens only for animation. Hub selectors live in `Hub/Pages/Bar/Subpages/BarLookSettings.qml`, `IslandSettings.qml`, `WidgetStylingSettings.qml`, `Pages/Bar/Components/BarWidgetRegistry.qml`.

Deliberately not in scope: Go backend (`backend/`), `DrawersContent` dock logic beyond corner insets, `AreaPicker` capture chain, lockscreen.

---

## 3. Target architecture (end state)

**One shell, axis-swapped.** No `VerticalBarContent` duplicate. Every consumer reads derived `BarContent` geometry (`isVertical`, `barLeftX/barRightX`, `clearanceDistanceX`, `revealTranslateX`) instead of raw `position`. The end4 `barEdge` derivation (`vertical ? (bottom?"right":"left") : (bottom?"bottom":"top")`) is the mental model, but Matushell uses a single enum instead of `bottom` moonlighting.

**Derived API to expose (proposed, verify naming during Phase 1 — keep horizontal names stable):**

- `BarContent`: `isVertical`, `isLeftBar`, `isRightBar` (+ keep `isBottom`), `barLeftX`, `barRightX`, `barLength`, `barThickness` (= `Theming.barHeight`), `contentWidth`, `clearanceLeftX`, `clearanceRightX`, `clearanceDistanceX`, `revealTranslateX`, `orientationOffsetY`, `getSectionAnchorY(section, panelWidth, overshootBuffer)`.
- `BarPopout`: `isVertical`, `isLeftBar`, `isTopDocked/isBottomDocked` (analog of `isDockedLeft/Right` on the along-bar axis), lateral `bgX/bgWidth` driven by `contentSpatialProgress`, `PositionMode.EdgeAnchoredTop` with `isEdgeAnchored`.
- `MatusBarSection`/`MatusBarGroup`/`MatusBarPillWidget`/`MatusBarIconWidget`: `vertical` flag (duck-typed injection), `contentHeight`, `Column` layout, seam radii rotated.
- `BarBackground`/`ShellBackgrounds`: vertical duals of every silhouette + frame-ring morph moved to `leftThickness/rightThickness`.

**Explicit non-goals:**

- No top-level `Modules/Dashboard` / `Modules/Island`. Dashboard stays at `Bar/Popout/Dashboard`, Island at `Bar/Island`.
- No rectangle/`GraphicObject` text rotation (except end4's one battery progress bar); no whole-bar 90° transform.
- No per-container chrome fade; no `layer.enabled` on resizing items; no raw millisecond/`Easing.*` (use `MatusMotion.*`/`MatusAnim`); no unscaled literals (always `× Theming.*Multiplier` per `design-tokens.md`/`frontend-design` §3); no bare `Text` (use `MatusText`) or bare icon text (`MatusIcon`).
- No duplication of `BarContent` for a `VerticalBarContent`.

---

## 4. Phase 0 — Baseline scaffolding (no visual change)

**Goal:** land the config enum and derived geometry without moving a single pixel on `top/bottom`.

**Files:** `quickshell/Core/MatusConfig.qml` (`bar.position`), `quickshell/Modules/Bar/BarContent.qml`, `quickshell/Core/MatusOverlays.qml` (verify `onPositionChanged` still fires — it closes `activeOverlay` + flushes warm), `quickshell/Modules/Hub/Pages/Bar/Subpages/BarLookSettings.qml` (preview options only, do not ship the selector yet).

**Steps:**

1. Extend `bar.position` to `"top"|"bottom"|"left"|"right"` (default `"top"`). Backfill: existing `top/bottom` configs must load unchanged. Document the axis-swapped `bar.width` meaning in a comment and in `BarLookSettings` (label changes land in Phase 8).
2. In `BarContent`, add `isVertical isLeftBar isRightBar` from `position` only. Add the §3 geometry properties as **additive** members (e.g. `barLeftX` returns the same anchor point `barTopY` would on the other axis; keep `barTopY/barBottomY` untouched for horizontal).
3. Add `getSectionAnchorY` as an axis-swapped twin of `getSectionAnchorX` (calls with `isVertical` branch, or parameterize the axis — pick the smaller diff and keep the old call sites working). Keep `getSectionAnchorX` semantics for horizontal callers (`BarPopout`, `ShellBackgrounds` cutouts).
4. Verify nothing renders differently on `top`/`bottom`: same `barWidth`, same hover zones, same hitboxes.

**Definition of done:** `make qml-lint` green; manual: top/bottom bars unchanged; `matus logs` shows no `Bar`/`Ovl` warnings; flipping `position` to `left`/`right` (pre-Phase 1) renders an empty/degenerate bar but does not crash (geometry resolves to 0, no anchor loops).

---

## 5. Phase 1 — Bar core (float capsules, no connected/island yet)

**Goal:** a left/right float bar that slides, reserves space, and receives input correctly.

### 5.1 `contentArea` + sections

- Swap `width↔height`: vertical `width = contentWidth`, `height = barLength`, `x = isLeftBar ? (frameInset + sidePad) : (root.width - width - (frameInset + sidePad))`. Use arithmetic `x/y` (gotchas §27), never `anchors.left: vertical ? parent.left : undefined` toggles with explicit `width/height`.
- `leftSection/middleSection/rightSection` keep JSON keys/layouts; horizontal anchors become vertical centers, vertical anchors become horizontal centers. `MatusBarSection` already centers removed middle halves symmetrically — keep `pinCenterWidget` logic identical, only the axis changes (implemented in Phase 3).
- `orientationAnim`/`orientationOffsetX`/`orientationOffsetY` handle the position flip slide: vertical flip animates `y`-offset (or keep `x` for top↔bottom — verify current `orientationAnim` target and add the twin only if the flip looks broken).

### 5.2 Hover zones + reveal

- `topHoverArea` → side edge strip (`width = frameInset + (reveal? sidePad:0) + barPadding/2`, `x = isLeftBar?0:parent.width-width`). `contentHoverZone`/`bottomHoverZone`/`islandHoverBridge` rotated: buffer **to the right of** a left bar / **to the left of** a right bar, adjacent with zero overlap (gotchas §10). `revealTranslateX = (1-min(1,revealProgress)) × (isLeftBar?-1:+1) × (barThickness + sidePad + 10*paddingMultiplier)`, mirror `revealTranslateY`.
- Mirror for auto-hide: `effectiveAutoHide`/`hasWindows`/`fullscreen` logic is axis-agnostic (reuse `MatusHyprlandState.isMonitorFullscreen`), only the translate axis changes.

### 5.3 `ShellMask` + reservations

- `ShellMask.qml`: no new Region kinds; hitboxes follow the swapped `contentArea`/hover items. Gate visibility on `!isVertical` vs `isVertical` only where the *shape* differs (isolated per-island Regions swap `width↔height`).
- `ReservationWindows.qml`: top/bottom reservations stay; left/right windows gain `exclusiveZone = barReservationZone` when `isVertical` (mirror the top/bottom `bz/dz` computation). Frame-only zones remain when the bar is hidden.

### 5.4 Widget-chrome prep (interface only)

- Add `vertical` to `MatusBarSection`/`MatusBarGroup`/`MatusBarPillWidget` with **no behavior change** on horizontal (default `false`). Keep the `slotStartRadius/slotEndRadius` ripple contract identical. (Real column swap lands in Phase 3.)

**Done when:** `make qml-lint` green; manual matrix: left bar + right bar × float/free × auto-hide off/always/smart × fullscreen; hover reveal works from both left/right edge and buffer; `hyprctl clients` shows tiling inset equals bar thickness (not 0); clicking desktop through empty areas still passes through (`ShellMask`).

---

## 6. Phase 2 — Background silhouettes + frame ring

**Goal:** every bar mode renders on left/right with seamless bezel/frame fusion.

**Files:** `quickshell/Modules/Bar/BarBackground.qml`, `quickshell/Modules/UnifiedShell/ShellBackgrounds.qml`, `quickshell/Components/Visual/MatusConcavedRect.qml` (no change expected — verify `connectLeft/connectRight` + 4 diagonal corners suffice; only extend if a fillet geometry truly cannot be expressed), `quickshell/Modules/Bar/Island/IslandConnectedBackground.qml` (Phase 6 hook, lay the frame cutout here).

- Float free capsule: vertical pill (`floatRadius`, `floatSurfaceOpacity`, centered along the length, `x = isLeftBar? … : …`). Float isolated: 3 vertical islands (`top/middle/bottomIslandHeight` from `contentHeight`).
- Waterdrop: pill fused into the left/right frame ring (`bodyX/bodyY` + `TopLeft/BottomLeft` (or `TopRight/BottomRight` for right) fillets, **width-animated clip** for melt-hide, `connectLeft/Right`). Connected-isolated: 3 islands flush to the ring with drip `RoundCorner`s + width melt-hide. Hugging: full-height strip; `ShellBackgrounds.leftThickness/rightThickness = barThickness × revealProgress + baseThickness × hoverProgress × (1 - revealProgress)` mirroring `topThickness/bottomThickness`.
- `ShellBackgrounds.frameMask` cutouts: same rectangles, `width↔height` swapped; the bar-side frame strip for hugging becomes `left/rightThickness`; waterdrop/isolated cutouts use the vertical island heights. Keep the one-layer fade at `shellBackground` (local `1` on connected chrome).
- `Theming.bezelActive` already gates on `bar.mode == "connected"` — verify it engages for vertical-connected (no change needed unless the gate reads `isBottom`).

**Done when:** `make qml-lint` green; manual: each mode/blend (float/transparent/connected × free/isolated/waterdrop/hugging/isolated) at left and right; bezel on/off; `baseTransparency` < 1 (no dark 1px junctions — gotchas §7); auto-hide melt-hide does not tear islands from the ring.

---

## 7. Phase 3 — Shared widget chrome (`MatusBarSection` / `MatusBarGroup` / primitives)

**Goal:** every widget slot gets correct vertical chrome before touching individual widgets.

- `MatusBarSection`: `Row`→`Column` when `bar.isVertical` (creation `topCol/middleCol/bottomCol` conceptually). `contentWidth`→`contentHeight` (sum of children + `groupSpacing` along Y). `pinCenterWidget` stacks left/right halves above/below the pinned middle widget (same symmetric max-side math along Y). `GroupSlot.y = (parent.height-height)/2` → `GroupSlot.x = (parent.width-width)/2`. Inject `vertical` into loaded items: `if(item && "vertical" in item) item.vertical = bar.isVertical` (end4 `VerticalBarContent` pattern) — keep `selfChrome/noChrome/groupColor/groupStyle/slotStartRadius/slotEndRadius` duck-types unchanged.
- `MatusBarGroup`: seam radii rotate — `startRadius` flattens the **top** edge, `endRadius` the **bottom** edge when vertical: `topLeftRadius/bottomLeftRadius = startRadius`, `topRightRadius/bottomRightRadius = endRadius`. `merged` (`segmented`) logic unchanged.
- `MatusBarPillWidget`: inner `RowLayout`→`ColumnLayout`, `padLeft/padRight`→`padTop/padBottom` (same base `× paddingMultiplier`), `spacing` unchanged, `Behavior on implicitWidth`→`implicitHeight`, `Layout.alignment: AlignVCenter→AlignHCenter`. `MatusBarIconWidget` is square — only `height: grouped ? barPillHeight : buttonSize` needs no axis swap; verify `slotStartRadius/slotEndRadius` pass-through renders identically.

**Done when:** `make qml-lint` green; manual: `pills`/`segmented`/`none` × isolate `unifyGroupStyle` on/off at left/right; segmented seams continuous top→bottom, no 1px gaps; ripple clips to the pill in vertical.

---

## 8. Phase 4 — All widgets vertical port (Q2)

Order: trivial squares → layout swaps → content redesigns. For each row, re-read the cited end4 file from disk first (see §1.4); do not paste end4 code — adapt the idiom to our `MatusBar*` primitives, `Theming` tokens, `MatusMotion` tokens, and `MatusLogger` tags. End every widget with `make qml-lint` and a left/right visual check.

| Matushell widget | Vertical variant | end4 model (re-read before editing) |
|---|---|---|
| `Workspaces.qml` + `WorkspacesAlt.qml` / `WorkspacesIndex.qml` / `WorkspacesMaterial.qml` | Full transpose: `barThickness` swap, `position = vertical ? mouseY : mouseX`, set `vertical: true` (wires the dead `vertical:false` branch in Alt), `Box`/`Grid` transpose, special-ws label `S` or hidden | `Workspaces.qml` (`undirectionalWidth/Length`), `WorkspacesAlt.qml` |
| `Clock.qml` | Row→Column swap via two components behind `Loader` (end4's `BarWidgetSwitcher`): stacked time over date, centered | `ClockWidget.qml` + `BarWidgetSwitcher.qml` |
| `MediaPlayer.qml` | Icon-only (ring + play/pause, hide title/artist) | `Media.qml` (circular progress) |
| `AudioVisualiser.qml` | Bars transpose Row→Column (`pointValue` axis swap; mirroring off in vertical) or icon-only fallback | `Visualizer.qml` |
| `Weather.qml` | `colContent` (icon over temp, suffix stripped) | `WeatherBar.qml` |
| `SystemTray.qml` (+`ItemWidget`) | `Grid{columns: vertical?1:-1}`, chevron `rotation: -90×vertical`, expand `Row→Column` | `SysTray.qml` |
| `SystemMonitor.qml` | Stacked circular-progress icons only along Y | `Resources.qml` + `Resource.qml` `vertical` |
| `ActiveWindow.qml` | Icon-only (hide 2-line text) | `ActiveWindow.qml` |
| `PowerProfileToggle.qml` | Icon/profile stack, gauge stays circular (no -90° progress unless needed) | `BatteryIndicator/BatteryGlyph.qml` (consult, probably skip the rotation) |
| `DotSpacer.qml` / `VerticalSpacer.qml` | w↔h swap; `VerticalSpacer` becomes the flexible column spacer | `Divisor.qml` |
| `OsIcon.qml`, `PowerMenuToggle.qml`, `WallpaperToggle.qml`, `ColorPicker.qml`, `Notes.qml`, `IdleToggle.qml`, `SettingsToggle.qml`, `ThemeToggle.qml` (squares) | No visual change; verify badge positions | `LauncherButton.qml`, `PowerButton.qml`, `UtilButton.qml` trivial references |
| `ClockTools.qml`, `NotificationToggle.qml` (badge), `ControlCenterToggle.qml` | Vertical icon stack, `Flow{flow:TopToBottom}` for clusters, badge top-right | `SystemIcons.qml`, `UtilButtons.qml` |

Per-widget verification: keyboard/mouse parity (click targets, wheel workspace switching, tray menus), `slotStartRadius/slotEndRadius` seam still connected, hover ripple not clipped by `MatusBarPillWidget.clip`, no `Layout` binding loops (gotchas §21 — never `implicitWidth/Height` on a `Layout` root), badge `z` order.

---

## 9. Phase 5 — `BarPopout` lateral curtain + `BarPopoutBackground`

**Goal:** CC / Media / NotificationPanel / PowerProfile / SystemMonitor / ActiveWindow / Tray open sideways from a left/right bar, same fade/curve tokens.

- `computeTargetY` becomes primary for vertical (widget center Y + `shadowMargin + popupWidth/2`, clamped; width analog for `SizeMode.Small` widget-anchored II / `Normal` section / `Big` middle). `computeTargetX` becomes screen-center/wide placement. Keep `targetMargin`/`safeFloatMargin` semantics on the along-bar axis; keep hugging docking (`isDockedTop/Bottom` analog of `isDockedLeft/Right`).
- Curtain: `animatedWrapper.x` slides (`isLeftBar ? shadowMargin + popupWidth×(1-progress) : shadowMargin − popupWidth×(1-progress)` or `+ popupWidth×progress` — pick the sign that keeps the bar edge pinned, document it), `contentClip.width = popupWidth×progress`, `FrostMorph.x` offsets, `bgWidth = popupWidth×progress + connectionPadding + tuck`, `bgHeight = contentHeight + bottomCornerSize×progress`. `transformOrigin` flips to `Right/Left` (§3.2 `BarPopout` `overshootBuffer` direction).
- `BarPopoutBackground`: fillets on the **bar-facing edge** only (`connectLeft/connectRight`, `bodyX/bodyY` + flare radii swapped, extra hugging `RoundCorner`s rotated 90°). Chrome follows the bar (`chromeColor = barConnected ? Theming.connectedSurface : Theming.surface`, `chromeOpacity` one-layer rule).
- `SystemTrayPopup.qml` available-space: use `barLeftX/barRightX` (mirror `barTopY/barBottomY` width math). Grep every popout wrapper for `barTopY/barBottomY` (`PowerProfile`, `SystemMonitor`, `ActiveWindow`, `ControlCenter`, `MediaPlayer`, `NotificationPanel`, `SystemTrayPopup`) and add the X twin — do not touch the shared `BarPopout` size math twice.

**Done when:** left + right × connected/float × anchored/sectioned/size-modes; auto-hide reveal parking (`isPendingBarReveal`); mutual exclusion (`activeOverlay`); escape/scrim close; `MatusDetailHost` details still expand without moving the curtain anchor.

---

## 10. Phase 6 — Dashboard + Island top-center (Q3/Q4)

**Goal:** on vertical, TOP-center Dashboard/Island, mutually exclusive, connected Island fused to the frame.

### 10.1 Dashboard — `PositionMode.EdgeAnchoredTop`

- Add mode to `BarPopout.PositionMode` (keep `Anchored/Sectioned/Centered`). When `isEdgeAnchored`: `computeTargetX = (screen.width − popupWidth)/2`, `computeTargetY = frameInset + (connected ? 0 : floatRadius/barPadding)` (top edge; no bottom-edge setting — top is locked per Q4). Curtain stays **vertical** (`y`-slide), existing `connectTop/connectBottom` silhouette branches are reused as-is. `fixedMiddlePan` keeps `parallaxPanX = screen.width/2`.
- `Dashboard.qml` selects `EdgeAnchoredTop` when `bar.isVertical`, else `Centered`. No change to `DashboardContent`.

### 10.2 Island — top-center loader, middle section preserved

- `BarContent.dynamicIslandLoader`: keep the `Loader` (gated `active: isIslandActive`), keep `dynamicIslandHitbox` + `islandOutsideClickCatcher` + `IslandBackground`/`IslandConnectedBackground` wiring, but position at top-center when `isVertical`: `anchors.horizontalCenter`, `y = frameInset` (connected) or `floatEdgeMargin` (float/pill). Keep `islandFarEdge`/`islandRevealTranslateY` single-source: for vertical, "far edge" is the **top** edge distance (not the side bar). Do not nest the island inside `contentArea`'s column.
- `hasMiddleSection`/`middleSection.visible`: when `isVertical`, never suppress the middle section for the island. When horizontal, keep today's replace-middle behavior.
- **Connected merge:** when `bar.mode == "connected"` + island active (vertical): force notch (`IslandBackground` notch branch `connectTop`, `TopLeft/TopRight` fillets at `y≈-1`), `IslandConnectedBackground` top flavor, and `ShellBackgrounds.frameMask` top-center cutout `(panelWidth - islandW)/2`, `height = (topThickness + 2) × revealProgress`, with the `width>0 ? width : currentWidth` fallback. Verify `Theming.bezelActive` engages (it already gates on `bar.mode == "connected"`). When float/transparent: floating pill `Rectangle{borderRadius = effectiveRadius}` with its own shadow (z2 `IslandBackground` branch).
- **Routing:** `ShellOverlays.onToggleDashboard` + `MatusOverlays.toggleDashboard` → when `isVertical && isIslandActive`, call `dynamicIsland.toggleWithView(view)` instead of requesting `dashboardLoader`. When island disabled, call `requestOverlay("dashboard", "toggleWithView", …)` (EdgeAnchored path). `DynamicIsland.open/close/power/polkit` lifecycle, `MatusOverlays.activeOverlay`, `activePopups` registration, `HyprlandFocusGrab`, and `notifPopupActive` suppression stay as-is — only the anchor changes.
- **Rest state on vertical:** unchanged horizontal capsule at top-center (clock/weather/OSD/media glances, `OsdProgress`/`OsdText` reused). No vertical column rest state is needed since the island no longer lives in the side bar.

**Done when:** vertical × island on/off × connected/float/transparent × width-morphs (view switches, media/lyric states, polkit, power menu, notification popup): island morphs from pill→expanded panel, top edge never tears, frame ring contemporaneous, escape/outside-click close, `toggleDashboard("home"|"music"|"clock"|…)` lands in the right view, no double-open with the Dashboard popout.

---

## 11. Phase 7 — Edge surfaces (Notifications / Snip / OSD / Adaptive Shadow)

- **Notifications** (`Popout/Notifications/Notifications.qml`): deck stays vertical. Add horizontal clearance twin: when `bar.isVertical` and anchor side matches bar side, `sideMargin`/`WlrLayershell.margins.left/right` grows by `barRightX`/`screen.width − barLeftX` × `revealProgress` (mirror `barClearance`). `barOnSameSide`, `baseVerticalMargin`, `mask`/`stackTopY`/`stackBottomY`, swipe buffers unchanged. Do not copy end4's corner-string overlap.
- **SnipThumbnail** (`AreaPicker/ScreenSnip/SnipThumbnail.qml`): anchor left/right when `isVertical`, `sideMargin` from `barRightX/barLeftX` (mirror `bottomMargin`/`barClearance`/`flipRight`), keep horizontal slide `Behavior on x`, keep toolbar column unchanged.
- **OSD** (`Osd/OsdPanelWindow.qml`): `anchors.left/right`, `margins.left/right` from `clearanceLeftX/clearanceRightX` (mirror `clearanceTopY/clearanceBottomY`).
- **AdaptiveShadow** (`Bar/AdaptiveShadow.qml`): `anchors.left/right`, `implicitWidth`↔`implicitHeight`, gradient rotated 90° (swap start/end color ramps), `barPad` from side pad.
- **Dock corner**: `DrawersContent` dock offsets inset by bar thickness at the bar-side corner when `isVertical` (no dock re-anchor to the side bar).

**Done when:** left/right × notification position (all corners) × snip flip/hover × volume/brightness OSD × adaptive shadow on/off; no overlap with the side bar at any `revealProgress`; HD/battery text OSD inside island still works.

---

## 12. Phase 8 — Hub, docs, and final matrix

- **Hub:** `BarLookSettings.qml` position → 4 options (Top/Bottom/Left/Right), subtitle + dock text updated for side bars; `IslandSettings.qml` island support predicate gains `|| isVertical` (any `mode`), popout-mode lock (`WidgetStylingSettings.qml`: isolated + vertical → Float only, same as horizontal isolated); `BarWidgetRegistry` palette filters nothing (full parity ported) but labels sections Top/Middle/Bottom when vertical; `Dashboard` vs Island choice is the existing `bar.island.enabled` toggle (no new page unless the user asks).
- **Docs:** update `bar-panels.md` (geometry/modes/removal of "horizontal-only" assumptions), `bar-popouts.md` (§2 silhouette table + §3 anchoring axis table), `unified-shell.md` (if any z-stack/host notes change). Cross-link this plan from the plans index.
- **Lint/format:** `make qml-fmt` once at the end (runs `qmlformat.py` → `qml-lint-conventions.py`), then `make qml-lint`. Never invoke `qmlformat`/lint scripts directly.

**Full matrix (do not merge without it):** `position ∈ {top,bottom,left,right}` × `mode ∈ {float,transparent,connected}` × `floatStyle/connectedShape ∈ {free,isolated,waterdrop,hugging}` × `autoHide ∈ {off,always,smart}` × `fullscreen` × `island ∈ {on,off}` × `popoutMode ∈ {connected,float}` × `bezelMode ∈ {on,off}`. Spot-check every popout + toast + snip + OSD in each quadrant that can overlap the bar.

---

## 13. Risks & traps (from scouting, watch these first)

- **Anchor-race stretch (§27):** any `anchors.top/bottom` or `anchors.left/right` ternary with `undefined` on an explicit-size item stretches to full-parent. Use arithmetic `x/y` everywhere new.
- **Hover adjacency (§10):** side hover strips must stop exactly where `contentArea` starts; overlap kills widget `MouseArea` hover. Adjacent, zero overlap.
- **Layer-once fade (§7):** vertical connected chrome at local `1`, fade at `shellBackground` once; detached at `floatSurfaceOpacity`. Per-container fades double-blend into dark junctions.
- **Island width fallback:** during `Loader` incubation `dynamicIsland.width` is momentarily 0 — keep `width>0 ? width : currentWidth` for the frame cutout and connected background or the fillets collapse to `><`.
- **Active-popups idempotence:** keep `popupRegistered` guard; `open()` → pending-reveal → `performOpen()` must register at most once or the bar never re-hides.
- **Hover-sink poison (§14):** keep `hoverEnabled: true` on `BarPopout` click-consume areas and shell/notification sinks; new vertical content that materializes hover items under a stationary cursor needs the same sink.
- **Margin throttling:** integer-round `WlrLayershell.margins` updates; do not animate margins per-frame (perf §9).
- **SystemTrayPopup sizing:** hardcoded `barTopY/barBottomY` available-height math silently breaks on side bars — grep all popout wrappers for those symbols in Phase 5.

---
Skipped: re-reading every end4 widget file in this plan (the implementing agent must re-fetch and re-read per §1.4 — line numbers drift); no screenshots/renders. Risk: Phase 4 widget count is the long pole — ~25 files where `Clock`/`SystemMonitor`/`SystemTray` need redesign, not just transposition, and will dominate the timeline.

## 14. As-built follow-up nitpicks (from implementation)

Small post-plan fixes, each committed separately. New island/dashboard detail lives in `../architecture/island-and-dashboard.md`; this section is the commit log, not design docs.

- **Clock vertical stack (P0).** `colForm` binds `implicitWidth: Theming.barPillHeight` (~32px) — single-line `ddd, MMM d` / `h:mm AM` painted ~55px outside the pill. Fix stacks short tokens (`ddd` over `d`, zero-padded `HH` over `MM` over lowercase `meridian`, material pill content+6px) so every child fits the pill. Reuses the pre-existing `hourDigits`/`minuteDigits`/`meridian` bindings; horizontal forms untouched.
- **Snip preview sizing.** `SnipThumbnail` card `x` added `sideBarClearance` for left/right bars but the window `implicitWidth` did not include it, so the card overflowed the window when anchored on the bar's side. Fix adds conditional `sideBarClearancePadding` (same-side anchors only) to the width. Follow-up: `sideBarClearance` drops its connected frame term (already in `edgeMargin`) so the gap matches the bottom-bar gap.
- **OSD top/bottom only.** `OsdPanelWindow` side-anchored for vertical bars; refactor anchors it top/bottom only, clearing via `clearanceBottomY`/`clearanceTopY`. Follow-up: vertical without a floating island clears just `frameInset + spacingMd` — the horizontal bar's thickness (`barBottomY`) is not a vertical obstacle.
- **Island auto-hide (dock twin).** Vertical pill island gets its own top-edge trigger (`islandEdgeHoverArea`) and hide clock (`islandRevealProgress`/`islandReveal`), independent of side hover. Notch islands are included (connected vertical is always notch); backgrounds (`IslandConnectedBackground`, frame cutout) follow the island clock in vertical, not the bar clock. Settings wiring (`bar.island.autoHide` Off/Always/Smart, default Off, Hub row vertical-only) landed after the first split.
- **Hover shape.** Top strip is full-screen-width, constant height while hidden, then **grows** down to the island bottom on reveal. Growing (never shrinking) on a top-anchored strip is what avoids the reveal flap; the dock can shrink because it is bottom-anchored. Island body hover opens immediately (no timer) in vertical; horizontal keeps 150ms. Non-island vertical reuses the same idea: a second top strip opens the dashboard popout open-only (closes via outside click).
- **Orientation slide.** `orientationAnim` only animated `orientationOffsetX` on `isBottom` flips. Vertical now animates `orientationOffsetY` from screen height to 0 (bottom→top, `durationDefaultSpatial`/`curveDefaultSpatial`) on `isBottom`/`isVertical`/`isLeftBar` flips; island hitbox and background ride the symmetric axis.
- **Notifications side margin.** `Notifications.qml sideMargin` added `frameInset` twice when the bar shared the side (once in the base, once inside `clearanceDistanceX`). Fix skips the base frame term when `barOnSideSide`, so the gap beyond the bar matches the frame-only gap.
- **Widget/Hub polish.** `DotSpacer`/`VerticalSpacer` gained the `// --- Public API ---` header; `BarLookSettings` island subtitle and `WidgetStylingSettings` Left/Right→Top/Bottom titles now follow the vertical labels in `BarHome` (icons unchanged); `bar-popouts.md` Dashboard anchor wording now says `EdgeAnchoredTop` only when vertical (otherwise `Centered`).
