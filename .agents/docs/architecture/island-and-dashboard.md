<!--
Agent Navigation Card:
- Domain: Dynamic Island and Dashboard anchoring, auto-hide, and hover contracts (vertical and horizontal)
- Primary Code Locations: quickshell/Modules/Bar/Island/, quickshell/Modules/Bar/Popout/Dashboard/, quickshell/Modules/Bar/BarContent.qml, quickshell/Modules/UnifiedShell/ShellMask.qml, quickshell/Modules/UnifiedShell/ShellBackgrounds.qml
- Key Symbols: DynamicIsland, BarContent.islandReveal/islandRevealProgress/islandEffectiveAutoHide, MatusConfig.bar.island.autoHide, BarPopout.PositionMode.EdgeAnchoredTop, dashboardTopHoverArea
- Related Docs: [bar-panels.md](bar-panels.md), [bar-popouts.md](bar-popouts.md), [unified-shell.md](unified-shell.md), [system-services.md](system-services.md) §3, [../constraints/gotchas.md](../constraints/gotchas.md), [../plans/vertical-bar.md](../plans/vertical-bar.md)
- Relevant Skills: code-structure, frontend-design
-->

# Island and Dashboard

Dynamic Island and the Dashboard popout are mutually exclusive hosts for the same panel on a vertical bar. Bar widgets toggle one or the other; the host matters more than the content.

## 1. Top-center anchoring

On `bar.position: "left" | "right"`, neither the Dashboard popout nor the Island lives inside the side-bar column. Both anchor screen **top-center**, independent of bar side.

- `island.enabled` picks the Island (`DynamicIsland`); the Dashboard popout loader early-returns, and `ShellOverlays.onToggleDashboard` early-returns (swallows the toggle) when the island is active — `toggleWithView` is only requested on the non-island path.
- Without the Island, Dashboard opens as `BarPopout.PositionMode.EdgeAnchoredTop` (vertical curtain from the top edge). Horizontal keeps `Centered`.
- Connected mode forces the Island to **notch** (fused to the top bezel, with `IslandConnectedBackground` at z: 1 and the frame-mask cutout). Float/transparent get a floating pill (pill/notch `islandStyle`, default transparent-aware).

## 2. Rest vs expanded

Rest (`IslandRestState`) cycles glances via `MatusOsdModel` (workspaces flash, OSD, media/lyrics, idle clock) without viewport frost. Expanded (`IslandExpandedState`) holds the Dashboard panel, Power Menu grid, or Polkit card via `FrostMorph`.

The Dashboard content (`DashboardContent`) is shared; only the host/anchor changes. Focus engages on click or auth, never on hover alone — dragging across the top-center must not steal keyboard focus from the focused app.

Dashboard settings (`Bar/DashboardSettings`, `bar.dashboard`): `showNav` (default true) controls the 8-view rail in the popout; the island always forces `showNav:false`. `mode` (`float`/`connected`, default `connected`) drives the vertical Dashboard popout independently of the global `appearance.popoutMode` (horizontal follows the global mode). `DashboardHome` always shows the Control Center + quick-actions column in both hosts.

## 3. Separate auto-hide (vertical only)

The vertical Island hides on its own setting, independent of the side bar.

- `MatusConfig.bar.island.autoHide: "off" | "always" | "smart"` (default `"off"`). Hub: IslandSettings → Shape → Auto-hide island (visible only on left/right).
- `BarContent.islandEffectiveAutoHide` mirrors bar math off `island.autoHide` (`fullscreen || always || smart&&hasWindows`). Horizontal islands still follow the bar.
- `islandReveal`/`islandRevealProgress` own the Island clock; `islandRevealTranslateY` slides by `islandFarEdge + 10 * Theming.paddingMultiplier`. Backgrounds follow the same clock in vertical: `IslandConnectedBackground` and the `ShellBackgrounds` island cutout both read `islandRevealProgress` (bar progress is the horizontal owner). Before this split the notch background stayed on the bar clock, which read as "still tied to the bar" even after the content split.
- Notch islands are covered (not pill-only) — connected vertical is always notch, so gating to pill made the split a no-op there.

## 4. Hover contract

- **Top edge → rest.** A full-width strip along the top edge (`islandEdgeHoverArea`, height `frameInset + topPad + 6` while hidden) reveals the Island at rest. Full width on purpose: hovering anywhere along the top, not just above the Island.
- **Body → expanded, immediately (vertical).** Hovering the Island body itself calls `open()` with no 150ms timer delay, so the dashboard face arrives at once; horizontal keeps the timer. Dashboard latched (no hover-out close); it holds until Esc or click-outside (`islandOutsideClickCatcher`), same as BarPopout.
- **Grow, never shrink, on reveal.** The strip extends down to the island bottom (`compactHeight + 6`) once revealed. Growing keeps a stationary cursor hovered; shrinking would drop the bottom edge past a stationary cursor and flap hide/reveal — the mirror of the dock's bottom-anchored shrink (see [gotchas](../constraints/gotchas.md) §10 adjacency).
- **Dashboard without an island.** A second top-edge strip (`dashboardTopHoverArea`, `frameInset + 6`) opens the dashboard popout open-only on enter while no overlay is active; it closes via outside click like any popout. `ShellMask` carries both regions (active only at `activePopups === 0`).

## 5. OSD split

`MatusOsdModel` feeds both the island rest state and the standalone OSD window (`Osd.qml`). When the island owns OSD (`island.osd` + `isIslandActive`), the standalone windows suppress; disabling the add-on falls back to the windows.

Standalone OSD sits **top or bottom only** (`OsdPanelWindow`, never sideways). With a vertical bar, top OSD clears only the frame plus the Island far edge when a pill is up (`effectiveClearanceBottomY`); without a pill it clears just `frameInset + spacingMd`. Charging the horizontal bar's thickness into that vertical clearance is the excess-spacing bug the frame-only case exists to avoid.

## 6. What to verify when changing this

- `bar.position ∈ {top, bottom, left, right}` × `island ∈ {on, off}` × `island.autoHide ∈ {off, always, smart}`: bar and island hide/reveal independently; top-center stays centered in both.
- Hover at top edge (rest), then into the Island body (immediate expand), then leave both (stays open); Esc or click-outside returns to rest. Dashboard top hover without an island; no flap while the cursor sits on the strip.
- Connected vertical (notch + backgrounds): hide must melt background and cutout together with the content.
