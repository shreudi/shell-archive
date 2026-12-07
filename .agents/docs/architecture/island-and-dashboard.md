<!--
Agent Navigation Card:
- Domain: Dynamic Island and Dashboard anchoring, auto-hide, and hover contracts (vertical and horizontal)
- Primary Code Locations: quickshell/Modules/Bar/Island/, quickshell/Modules/Bar/Popout/Dashboard/, quickshell/Modules/Bar/BarContent.qml, quickshell/Modules/UnifiedShell/ShellMask.qml, quickshell/Modules/UnifiedShell/ShellBackgrounds.qml
- Key Symbols: DynamicIsland, BarState.dynamicIslandReveal/dynamicIslandRevealProgress/dynamicIslandEffectiveAutoHide, MatusConfig.bar.island.autoHide, BarPopout.PositionMode.EdgeAnchoredTop, dashboardTopHoverArea, DashboardContent.backStack/goBack, MatusConfig.bar.dashboard.showNav/mode
- Related Docs: [bar-panels.md](bar-panels.md), [bar-popouts.md](bar-popouts.md), [unified-shell.md](unified-shell.md), [system-services.md](system-services.md) §3, [../constraints/gotchas.md](../constraints/gotchas.md), [../plans/vertical-bar.md](../plans/vertical-bar.md)
- Relevant Skills: code-structure, frontend-design
-->

# Island and Dashboard

Dynamic Island and the Dashboard popout are mutually exclusive hosts for the same panel on a vertical bar. Bar widgets toggle one or the other; the host matters more than the content.

## 1. Top-center anchoring

On `bar.position: "left" | "right"`, neither the Dashboard popout nor the Island lives inside the side-bar column. Both anchor screen **top-center**, independent of bar side.
Pill islands use `bar.island.edgeMargin` for their top-edge gap, independently of the vertical bar's `floatEdgeMargin`.

- `island.enabled` picks the Island (`DynamicIsland`); the Dashboard popout loader early-returns, and `ShellOverlays.onToggleDashboard` early-returns (swallows the toggle) when the island is active — `toggleWithView` is only requested on the non-island path.
- Without the Island, Dashboard opens as `BarPopout.PositionMode.EdgeAnchoredTop` (vertical curtain from the top edge). Horizontal keeps `Centered`.
- A connected notch is rendered by `IslandConnectedBackground` in the shared blob field and joins the frame; the shell applies its single base-transparency fade, while the independent transparency option is ignored and hidden in connected mode. The Island's free-edge radius and fuse always follow `bar.island.roundCornerSize`, independently of the connected frame's `bar.roundCornerSize`. Independent notches use a local `BlobField` with a synthetic edge strip, outside the shell background's global fade, so the island's opaque/transparent override works without splitting the silhouette into separate primitives. Pills remain local standalone capsules.

## 2. Rest vs expanded

Rest (`IslandRestState`) cycles glances via `MatusOsdModel` (workspaces flash, OSD, media/lyrics, idle clock) without viewport frost. Expanded (`IslandExpandedState`) holds the Dashboard panel, Power Menu grid, or Polkit card via `FrostMorph`.

The Dashboard content (`DashboardContent`) is shared; only the host/anchor changes. Focus engages on click or auth, never on hover alone — dragging across the top-center must not steal keyboard focus from the focused app.

Dashboard settings (`Bar/Subpages/DashboardSettings`, `bar.dashboard`): `showNav` (default true) controls the vertical rail on the right of the active view in the popout; the island always forces `showNav:false`. The rail shows a 5-view subset in view order (Home, Weather, Music, Clock, Notes) for now — Notifications/Battery/Control Center (`5/6/7`) are hidden in the nav and show no active pill when open; they stay reachable via Home cards/quick actions and shortcuts. `mode` (`float`/`connected`, default `connected`) drives the vertical Dashboard popout independently of the global `appearance.popoutMode` (horizontal follows the global mode); `BarPopout.isConnected` ignores the bar `isIsolated` gate when `EdgeAnchoredTop` so the top-anchored Dashboard can fuse to the top frame even on `Float/Isolated` bars. `DashboardHome` always shows the Control Center + quick-actions column in both hosts. The rail column carries a back button on top (`dashboardHome`-style `Primary` container, `arrow_back` icon) that pops `DashboardContent.backStack` (top is the active view; `canGoBack` = stack depth > 1). `closeSession()` resets the stack to `[0]`. At Home the button is dimmed (`opacity 0.4`) and no-ops; it hides together with the rail.

## 3. Separate auto-hide (vertical only)

The vertical Island hides on its own setting, independent of the side bar.

- `MatusConfig.bar.island.autoHide: "off" | "always" | "smart"` (default `"off"`). Hub: IslandSettings → General → Auto-hide island (visible only on left/right).
- `BarState.dynamicIslandEffectiveAutoHide` mirrors bar math off `island.autoHide` (`fullscreen || always || smart&&hasWindows`). Horizontal islands still follow the bar.
- `dynamicIslandReveal`/`dynamicIslandRevealProgress` own the Island clock; `dynamicIslandRevealTranslateY` slides by `dynamicIslandFarEdge + 10 * Theming.paddingMultiplier`. Backgrounds follow the same clock in vertical: `IslandConnectedBackground` reads `dynamicIslandRevealProgress` and uses `BarDynamicIslandHitbox.hitboxRect`/`offsetDelta` for screen-space geometry. The Island stays top-centered even on a vertical bar, so projecting its shape through the bar's orientation would move the background to the side edge. Horizontal bars use the same hitbox source to keep the background aligned with the content during reveal.
- Notch islands are covered (not pill-only) — connected vertical is always notch, so gating to pill made the split a no-op there.

## 4. Hover contract

- **Top edge → rest.** A centered DashHome-width strip along the top edge (`dynamicIslandEdgeHoverArea`, height `frameInset + padAlong + 6` while hidden) reveals the Island at rest. Centered on purpose: hovering anywhere above the Island/dashboard footprint reveals it.
- **Body → expanded, immediately (vertical).** Hovering the Island body itself calls `open()` with no 150ms timer delay, so the dashboard face arrives at once; horizontal keeps the timer. Any Dashboard view latches — there is no hover-out `closeTimer` (removed with the old `isHomeView` gate); hover-out only cancels a pending `openTimer`. Close paths are Esc (`focusCatcher` `Keys.onEscapePressed`), click-outside (`BarDynamicIslandHitbox.outsideCatcher`, swallow-click like `BarPopout`), toggling the same view, or the `HyprlandFocusGrab` clearing. The mask stays held (`activePopups=1`) until one fires, so app clicks behind the shell are consumed.
- **Grow, never shrink, on reveal.** The strip extends down to the island bottom (`compactHeight + 6`) once revealed. Growing keeps a stationary cursor hovered; shrinking would drop the bottom edge past a stationary cursor and flap hide/reveal — the mirror of the dock's bottom-anchored shrink (see [gotchas](../constraints/gotchas.md) §10 adjacency).
- **Dashboard without an island.** A second top-edge strip (`dashboardTopHoverArea`, `frameInset + 6`) opens the dashboard popout open-only on enter while no overlay is active; it closes via outside click like any popout. `ShellMask` carries both regions (active only at `activePopups === 0`).
- **Vertical decoupling (top edge = island/dashboard only).** The top-centered island/dashboard never parks on or forces the side bar: `BarPopout` skips pending-bar-reveal for `EdgeAnchoredTop`, `BarState.barReveal` ignores `activePopups` from an island/dashboard overlay while `MatusOverlays.pendingBarReveals === 0`, and the side bar's own left-edge hover zone starts below the top strip (adjacent, never overlapping). Top-edge hover therefore reveals only the island/dashboard; the side bar reveals only from its left/right edge and body.

## 5. OSD split

`MatusOsdModel` feeds both the island rest state and the standalone OSD window (`Osd.qml`). When the island owns OSD (`island.osd` + `isIslandActive`), the standalone windows suppress; disabling the add-on falls back to the windows.

Standalone OSD sits **top or bottom only** (`OsdPanelWindow`, never sideways). With a vertical bar, top OSD clears only the frame plus the Island far edge when a pill is up (`effectiveClearanceBottomY`); without a pill it clears just `frameInset + spacingMd`. Charging the horizontal bar's thickness into that vertical clearance is the excess-spacing bug the frame-only case exists to avoid.

## 6. What to verify when changing this

- `bar.position ∈ {top, bottom, left, right}` × `island ∈ {on, off}` × `island.autoHide ∈ {off, always, smart}`: bar and island hide/reveal independently; top-center stays centered in both.
- Hover at top edge (rest), then into the Island body (immediate expand), then leave both (stays open); Esc or click-outside returns to rest. Dashboard top hover without an island; no flap while the cursor sits on the strip.
- Rail + back: nav to a view, Back pops to the previous view, Back again returns Home; open Notifications/Battery/Control Center — rail shows no active pill — then Back returns. Vertical Dashboard style toggles Float/Connected on a `Float/Isolated` bar (EdgeAnchoredTop fuses to the top frame).
- Connected vertical (notch + backgrounds): hide must melt background and cutout together with the content.
