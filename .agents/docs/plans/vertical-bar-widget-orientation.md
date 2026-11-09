<!--
Agent Navigation Card:
- Domain: Vertical-Bar Widget Orientation — Phase 6 Remainder + Silhouette Polish (follow-up to vertical-bar-refactor.md Phase 7a)
- Primary Code Locations: quickshell/Modules/Bar/Components/MatusBarSection.qml, MatusBarGroup.qml, MatusBarPillWidget.qml, MatusBarIconWidget.qml, MatusCavaBars.qml, quickshell/Modules/Bar/Widgets/, quickshell/Modules/Bar/BarContent.qml (dual span/edge/size aliases), quickshell/Modules/Bar/Bar*.qml (silhouette dual consumers)
- Key Symbols: MatusBarSection.orientation, Section.vertical (deprecated bridge), `vertical` widget bools, section injection `item.vertical = Qt.binding(...)`, BarGeometry orientation/edge, dual aliases (barWidth/barLength/barTopY/barBottomY/barLeftX/barRightX/contentWidth/contentHeight/pads/clearance/revealTranslate/island widths)
- Related Docs: ./vertical-bar-refactor.md (Phase 7a close-out §14), ../architecture/bar-panels.md, ../architecture/bar-popouts.md, ../architecture/unified-shell.md, ../constraints/performance.md, ../constraints/gotchas.md (§10 hover adjacency, §14 hover-sink poison)
- Relevant Skills: code-structure, frontend-design, refactor-readability, code-review
-->

# Vertical-Bar Widget Orientation + Silhouette Polish — Deferred Follow-Up Plan

> **Status: Plan (not started).** Spun from `vertical-bar-refactor.md` Phase 7a close-out (2026-11-09, base `refactor/improveCode` HEAD `6a15eb27`). **Branch rule: cut the new branch from the Phase 7a merge commit, never from pre-7a HEAD** — otherwise the alias deletions below collide with the widget switch.
> This plan owns two coupled pieces that were deliberately deferred so Phase 7a could merge without breaking widgets: **(A) the Phase 6 remainder** — switch chrome + widgets from `vertical` bool to `orientation` and delete the `MatusBarSection.vertical` bridge; **(B) the silhouette dual cleanup** — delete the span/edge/size aliases (`BarContent`) that silhouettes + `BarPopout`/`ShellBackgrounds` still consume. Widget visual polish rides only in (B) if it needs the silhouette space; otherwise it gets its own plan. Behavior identical except explicitly-marked polish.
> **Do not start (A) before re-reading the code.** `MatusBarSection.orientation` is authoritative and already plumbed to `Group`/`Pill` (`MatusBarSection.qml` passes `orientation: section.orientation` to both collections) — their internals just haven't switched yet. The seam the old plan left is exactly where this plan starts.

## 0. Pre-flight (every phase)

Same discipline as the parent plan §0: verify branch/clean tree, re-measure (`grep -R -c '"vertical" in item' quickshell --include="*.qml"`, `grep -c "property bool vertical" quickshell/Modules/Bar/Widgets/*.qml`), re-read `BarContent.qml`, `MatusBarSection.qml`, `MatusBarGroup.qml`, `MatusBarPillWidget.qml`, one widget per phase, load `code-structure` + `refactor-readability` + `frontend-design` skills, read `performance.md` + `gotchas.md` §10/§14, end each phase with `make qml-lint` green + the phase's left/right visual check. **Never delete `Section.vertical` and the injection lines in a commit that doesn't also migrate every consumer of them.**

## 1. What Phase 7a guarantees (this plan's starting truth)

- No `bar.isVertical` / `bar.isBottom` / `bar.isLeftBar` / `bar.isRightBar` / `bar.getSectionAnchor*` reads anywhere (verified 2026-11-09; only history comments name the deleted symbols). `isLeftBar`/`isRightBar` survive only in `BarGeometry.qml` (the single source) + `SnipThumbnail.qml` (`MatusConfig`-local — deliberately not imported across modules; leave alone or revisit as a standalone Hub/Snip cleanup, not here).
- `BarState` has no derived bools; reveal rides `orientation`/`edge` ints.
- `MatusBarSection.vertical` = `orientation === 1` computed alias; widgets + `Group`/`Pill`/`IconWidget`/`CavaBars` still branch on `vertical`. `Section` already pushes `orientation` into `Group`/`Pill` — both properties arrive, only `vertical` is read.
- Dual span/edge/size aliases (`barWidth`/`barLength`, `barTopY`/`barBottomY`, `barLeftX`/`barRightX`, `contentWidth`/`contentHeight`, `leftPad`/`rightPad`/`topPad`/`bottomPad`, `clearanceDistance*`, `revealTranslate*`, island section sizes) still exist because silhouettes + `BarPopout` + `ShellBackgrounds` consume them. `BarGeometry` has no island-section sizes (they're content-driven) — (B) must decide per alias whether it becomes an along/across `BarGeometry` prop or dies at each call site; do not rename-for-rename's-sake.

## 2. Phase A — Chrome internals to `orientation` (no widget changes yet)

- `MatusBarGroup.qml`, `MatusBarPillWidget.qml`, `MatusBarIconWidget.qml`, `MatusCavaBars.qml`: replace every internal `root.vertical` read with `root.orientation === 1` (they all already declare `property int orientation` and receive it from `Section`). Keep the `vertical` bool declaration as a deprecated alias of `orientation` until every widget in Phase A2 lands — `Section` still pushes `vertical: section.vertical` to them, so deleting the declaration first breaks the push.
- Verify seam radii pass-through sums still hold in vertical (end4 model, unchanged in intent).
- Gate: `make qml-lint` + left/right pill/hover seam check.

## 3. Phase A2 — Widgets one by one (the long pole)

Per-widget order from the parent plan §10 — squares first, then `Clock`/`SystemTray`/`SystemMonitor` redesigns: replace `vertical` reads with `orientation === Vertical` (use the qualified enum where the file imports the type; otherwise raw `=== 1` to match `BarContent` house style — do not mix both in one file), keep icon-only collapse, grid transpose, and badge positions identical. Each widget is one commit with its own left/right check (pill/hover seams, tray menus, workspace wheel).

- `grep -R "property bool vertical" quickshell/Modules/Bar/Widgets/` must end empty.
- Polish is **not** in this phase by default: if a widget migration uncovers a visual bug, land the behavior-preserving migration alone and file the polish as its own commit or plan (scope-creep rule, parent plan §13).

## 4. Phase A3 — Delete the bridge

- Delete `MatusBarSection.vertical`, both `"vertical" in item` injection lines, and the `vertical` declarations left in chrome. Delete the double-push in `Section` (`vertical:` + `orientation:`) down to the single `orientation:`.
- Gate: `grep -Rn '"vertical" in item' quickshell --include="*.qml"` empty; `make qml-lint` + full widget left/right matrix.

## 5. Phase B — Silhouette dual cleanup (delete the span/edge/size aliases)

- Per alias, grep every `bar.*` reader and migrate in the same commit (silhouettes `BarFloatPill`/`BarFloatIsolated`/`BarWaterdrop`/`BarConnectedIsolated`/`BarHugging`, plus `BarPopout` `targetMargin`/`barAlongSize`, `ShellBackgrounds` cutouts, `Notifications` clearances, `SystemTrayPopup` sizing, `AdaptiveShadow` pads, `OsdPanelWindow` clearances). Along/across law from the parent plan §1.3 applies: sizes become `*Along*`/`*Across*`, positions become `startPos`/`endPos`/projected rects; content-driven island sizes stay content-driven (they move with their layout owner, not into `BarGeometry`).
- Convert each silhouette's local `isVertical` mirror (currently `bar.geometry.orientation === 1`) into direct `orientation`/`edge` reads as you touch the file — no third naming world.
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
