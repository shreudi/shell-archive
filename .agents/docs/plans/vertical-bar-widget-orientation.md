<!--
Agent Navigation Card:
- Domain: Vertical-Bar Widget Orientation — Phase 6 Remainder + Silhouette Polish (follow-up to vertical-bar-refactor.md Phase 7a)
- Primary Code Locations: quickshell/Modules/Bar/Components/MatusBarSection.qml, MatusBarGroup.qml, MatusBarPillWidget.qml, MatusBarIconWidget.qml, MatusCavaBars.qml, quickshell/Modules/Bar/Widgets/, quickshell/Modules/Bar/BarContent.qml (dual span/edge/size aliases), quickshell/Modules/Bar/Bar*.qml (silhouette dual consumers)
- Key Symbols: MatusBarSection.orientation (sole feed since A3), BarGeometry orientation/edge, along/across sizes (barAlongLength/barAcrossThickness, left/middle/rightSectionAlongSize), BarState alongOffset/acrossOffset/offsetDelta, BarPopout.PositionMode.SideOpen / isSideOpen canonical projection
- Related Docs: [./vertical-bar-refactor.md](./vertical-bar-refactor.md) (Phase 7a close-out §14), ../architecture/bar-panels.md, ../architecture/bar-popouts.md, ../architecture/unified-shell.md, ../constraints/performance.md, ../constraints/gotchas.md (§10 hover adjacency, §14 hover-sink poison)
- Relevant Skills: code-structure, frontend-design, refactor-readability, code-review
-->

# Vertical-Bar Widget Orientation + Silhouette Polish — Deferred Follow-Up Plan

> **Status: Complete — migration + vertical-polish combined + silhouette/hide-offset cleanups landed on `refactor/polishVerticalWidget` (A2/A3/B + docs §6 + 2026-11-10 optional cleanups); §12 visual matrix signed off by user (2026-11-10, looks good).** Spun from `vertical-bar-refactor.md` Phase 7a close-out (2026-11-09, base `refactor/improveCode` HEAD `6a15eb27`), then updated after the enum-dialect purge (`ee7e9774` + 12-file purge: `BarGeometry.Orientation/Edge` + `geometry.isVertical` dialect, §1) and later amendments (`ace6480f` base). **Branch rule: cut the new branch from current `refactor/improveCode` HEAD (post-7a + purge), never from pre-7a HEAD.** **Scope amendment (user requirement): vertical bar polish rides Phase A2, per widget, migration + polish in the same commit. Track B remains a separate PR.**
> This plan owns two coupled pieces that were deliberately deferred so Phase 7a could merge without breaking widgets: **(A) the Phase 6 remainder** — switch chrome + widgets from `vertical` bool to `orientation` and delete the `MatusBarSection.vertical` bridge; **(B) the silhouette dual cleanup** — delete the span/edge/size aliases (`BarContent`) that silhouettes + `BarPopout`/`ShellBackgrounds` still consume. Widget visual polish rides Phase A2, per widget, in the same commit as the enum migration; Track B remains a separate PR.
> **Do not start (A) before re-reading the code.** `MatusBarSection.orientation` is authoritative and already plumbed to `Group`/`Pill` (`MatusBarSection.qml` passes `orientation: section.orientation` to both collections) — their internals just haven't switched yet. The seam the old plan left is exactly where this plan starts.

## 0. Pre-flight (every phase)

Same discipline as the parent plan §0: verify branch/clean tree, re-measure (`grep -R -c '"vertical" in item' quickshell --include="*.qml"`, `grep -c "property bool vertical" quickshell/Modules/Bar/Widgets/*.qml`), re-read `BarContent.qml`, `MatusBarSection.qml`, `MatusBarGroup.qml`, `MatusBarPillWidget.qml`, one widget per phase, load `code-structure` + `refactor-readability` + `frontend-design` skills, read `performance.md` + `gotchas.md` §10/§14, end each phase with `make qml-lint` green + the phase's left/right visual check. **Never delete `Section.vertical` and the injection lines in a commit that doesn't also migrate every consumer of them.**

## 1. What Phase 7a guarantees (this plan's starting truth)

- No `bar.isVertical` / `bar.isBottom` / `bar.isLeftBar` / `bar.isRightBar` / `bar.getSectionAnchor*` reads anywhere (verified 2026-11-09; only history comments name the deleted symbols). `isLeftBar`/`isRightBar` survive only in `BarGeometry.qml` (the single source) + `SnipThumbnail.qml` (`MatusConfig`-local — deliberately not imported across modules; leave alone or revisit as a standalone Hub/Snip cleanup, not here).
- `BarState` has no derived bools; reveal rides `orientation`/`edge` ints.
- `MatusBarSection.vertical` = `orientation === BarGeometry.Orientation.Vertical` computed alias (enum-dialect purge landed first); widgets + `Group`/`Pill`/`IconWidget`/`CavaBars` still branch on `vertical`. `Section` already pushes `orientation` into `Group`/`Pill` — both properties arrive, only `vertical` is read.
- All `barOrientation`/`barEdge` mirror fallbacks now return `Orientation.Vertical/Horizontal` + `Edge.End/Start` (enum-dialect purge); `geometry.orientation === 1` sites read `geometry.isVertical`. `BarPopoutBackground`'s own seam ints are not BarGeometry — excluded from every dialect sweep.
- Dual span/edge/size aliases (`barWidth`/`barLength`, `barTopY`/`barBottomY`, `barLeftX`/`barRightX`, `contentWidth`/`contentHeight`, `leftPad`/`rightPad`/`topPad`/`bottomPad`, `clearanceDistance*`, `revealTranslate*`, island section sizes) still exist because silhouettes + `BarPopout` + `ShellBackgrounds` consume them. `BarGeometry` has no island-section sizes (they're content-driven) — (B) must decide per alias whether it becomes an along/across `BarGeometry` prop or dies at each call site; do not rename-for-rename's-sake.

## 2. Phase A — Chrome internals to `orientation` (no widget changes yet)

- `MatusBarGroup.qml`, `MatusBarPillWidget.qml`, `MatusBarIconWidget.qml`, `MatusCavaBars.qml`: replace every internal `root.vertical` read with `root.orientation === BarGeometry.Orientation.Vertical` (they all already declare `property int orientation` and receive it from `Section`). Keep the `vertical` bool declaration as a deprecated alias of `orientation` until every widget in Phase A2 lands — `Section` still pushes `vertical: section.vertical` to them, so deleting the declaration first breaks the push.
- Verify seam radii pass-through sums still hold in vertical (end4 model, unchanged in intent).
- Gate: `make qml-lint` + left/right pill/hover seam check.

## 3. Phase A2 — Widgets one by one (the long pole)

Per-widget order from the parent plan §10 — squares first, then `Clock`/`SystemTray`/`SystemMonitor` redesigns: replace `vertical` reads with `orientation === BarGeometry.Orientation.Vertical` (always the qualified enum — the enum-dialect purge established it; `BarGeometry` imports only `QtQuick`/`qs.Core`, so no import cycle. Do not add raw `=== 1` compares in Bar-domain files), keep icon-only collapse, grid transpose, and badge positions identical. Each widget is one commit with its own left/right check (pill/hover seams, tray menus, workspace wheel).

- `grep -R "property bool vertical" quickshell/Modules/Bar/Widgets/` must end empty.
- Polish is **in scope** per widget (user override of the parent plan's no-polish rule): migrate `vertical` → `orientation` and rework the vertical layout to match Horizontal / taste in the same commit; Horizontal output stays pixel-identical. Dialect is `BarGeometry.Orientation`/`geometry.isVertical` everywhere — no raw `=== 1`. Track B (dual-alias cleanup) remains a separate PR.

## 4. Phase A3 — Delete the bridge

- Delete `MatusBarSection.vertical`, both `"vertical" in item` injection lines, and the `vertical` declarations left in chrome. Delete the double-push in `Section` (`vertical:` + `orientation:`) down to the single `orientation:`.
- Gate: `grep -Rn '"vertical" in item' quickshell --include="*.qml"` empty; `make qml-lint` + full widget left/right matrix.

## 5. Phase B — Silhouette dual cleanup (delete the span/edge/size aliases)

- Per alias, grep every `bar.*` reader and migrate in the same commit (silhouettes `BarFloatPill`/`BarFloatIsolated`/`BarWaterdrop`/`BarConnectedIsolated`/`BarHugging`, plus `BarPopout` `targetMargin`/`barAlongSize`, `ShellBackgrounds` cutouts, `Notifications` clearances, `SystemTrayPopup` sizing, `AdaptiveShadow` pads, `OsdPanelWindow` clearances). Along/across law from the parent plan §1.3 applies: sizes become `*Along*`/`*Across*`, positions become `startPos`/`endPos`/projected rects; content-driven island sizes stay content-driven (they move with their layout owner, not into `BarGeometry`).
- Convert each silhouette's local `isVertical` mirror (currently `bar.geometry.isVertical`) into direct `orientation`/`edge` reads as you touch the file — no third naming world.
- Delete the alias only in the commit that removes its last reader. The bar must build (`make qml-lint`) with the alias gone.

## 6. Docs (final pass, after A3+B)

- `bar-panels.md`: widget-orientation table + dual-name tables become along/across + `Orientation`/`Edge`; remove the §1 widget-bridge note added by 7a; link both plans from each other.
- `bar-popouts.md` / `unified-shell.md` / `island-and-dashboard.md`: sweep for any residual deleted symbol (`isVertical`/`isBottom`/`getSectionAnchor*`/`computeTargetXVertical`), confirm zero.
- `make qml-fmt` once → `make qml-lint` green → parent plan §12 full matrix sign-off (with widget left/right + all-silhouette quadrants).

## 7. Risks & traps (watch these first)

- **Bridge deletion order:** `Section.vertical` is the only feed widgets have today. Deleting it before Phase A2 lands breaks every widget at once — the exact failure Phase 7a was scoped to avoid. One commit per widget is the bisect strategy; don't batch.
- **Hover adjacency (§10):** chrome width/height swaps (`Row`↔`Column`, `implicitWidth`↔`implicitHeight`) must stop exactly at the projected content rect; one overlap kills widget hover.
- **Hover-sink poison (§14):** widget chrome changes that materialize hover-enabled items under a stationary cursor need the same full-surface sink; re-verify (BackgrounWidgets clock popups were the canary).
- **Silhouette duals are load-bearing:** `BarConnectedIsolated` etc. read island sizes off the bar. Deleting a dual in a commit without migrating its last reader produces the §14 island-width-0 fillet collapse; `make qml-lint` won't catch a runtime-only missing property on a `var bar`.
- **Don't import `BarGeometry` across modules to kill locals:** `SnipThumbnail`/`Hub` `isVerticalBar` (MatusConfig-derived) are fine as-is. Cross-module singletons belong in this plan only if they're bar aliases, which they aren't.

## 8. Close-out (2026-11-10)

- Parent plan §12 full matrix (top/bottom/left/right × modes × silhouettes × autoHide × island × popouts) signed off by user — looks good (user-run).
- Optional cleanups landed same branch, behavior-preserving: silhouette `isVertical`/`isStartEdge` mirrors → `orientation`/`edge` in `BarFloatIsolated`/`BarWaterdrop`/`BarConnectedIsolated` (`Background/*.qml` `isVertical` grep = 0); `BarState` `revealTranslateX/Y` → single `acrossOffset` with external readers on `alongOffset`/`acrossOffset`/`offsetDelta` (`AdaptiveShadow`, `IslandConnectedBackground`, `BarDynamicIslandHitbox`); `BarPopout.isSideOpen`/`isEdgeAnchored` kept as canonical `positionMode` projections. `make qml-lint` green. See parent plan §14.
