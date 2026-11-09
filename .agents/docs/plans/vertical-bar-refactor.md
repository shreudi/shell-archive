<!--
Agent Navigation Card:
- Domain: Vertical-Bar Refactor — Property/Binding Hell Remediation (PR #262 follow-up)
- Primary Code Locations: quickshell/Modules/Bar/BarContent.qml, quickshell/Modules/Bar/BarBackground.qml, quickshell/Modules/Bar/Popout/BarPopout.qml, quickshell/Modules/Bar/Popout/BarPopoutBackground.qml, quickshell/Modules/UnifiedShell/ShellBackgrounds.qml, quickshell/Modules/Bar/Components/, quickshell/Modules/Bar/Widgets/
- Key Symbols: MatusConfig.bar.position, BarGeometry (new), orientation/edge enums (new), along/across properties (new), BarState (new), BarPopout.PositionMode.SideOpen (new), MatusOverlays.activePopups/pendingBarReveals
- Related Docs: ../architecture/bar-panels.md, ../architecture/bar-popouts.md, ../architecture/unified-shell.md, ../architecture/island-and-dashboard.md, ../constraints/performance.md, ../constraints/gotchas.md, ../ui/design-tokens.md, ../ui/motion-and-shapes.md, plans/vertical-bar.md (implementation record for PR #262)
- Relevant Skills: code-structure, frontend-design, refactor-readability, code-review
-->

# Vertical-Bar Refactor — Property-Hell Remediation Plan

> **Status: Complete — Phases 1-7 + 7a/purge + widget-orientation A2/A3/B done on `refactor/polishVerticalWidget`; §12 visual matrix signed off by user (2026-11-10, looks good); optional silhouette/hide-offset cleanups landed (same branch).** Target branch: `refactor/polishVerticalWidget` (spun from `refactor/improveCode` post-7a/purge, itself spun from `feat/verticalBar` / PR #262, HEAD `34bbb7a8 feat: vertical bar (#262)`).
> This plan does not change behavior. It converts the vertical-bar implementation from `isVertical`/`isBottom`/`isLeftBar`/`isRightBar` ternary soup into one geometry source, explicit along/across math, split silhouettes, unified popout anchoring, and a single reveal state machine — without adding features.
> It is the follow-up to [vertical-bar.md](vertical-bar.md), which remains the as-built record of PR #262. If this plan and the code disagree, **trust the code**.

## 0. How to use this plan — read the code first, then the plan (mandatory pre-flight)

> **STOP. Before executing any phase, you must understand the current state of the codebase first, and only then follow this plan. The plan is a hypothesis about the codebase — the codebase is the truth. Line numbers, property names, and file layouts below WILL have drifted.**

Every phase starts with this pre-flight, in this order:

1. **Verify the branch and baseline:**
   - `git status`, `git rev-parse --abbrev-ref HEAD`, `git log --oneline -5`.
   - Confirm you are on `refactor/improveCode` (or the explicitly named refactor branch given for this session). Do not start on `feat/verticalBar` with uncommitted diffs still present — commit or stash them first.
2. **Re-read the current state from disk** (do not trust the counts in §2, re-measure them):
   - `grep -R -c "isVertical" quickshell --include="*.qml" | sort -t: -k2 -nr | head -25`
   - `grep -c "readonly property\|^    property " quickshell/Modules/Bar/BarContent.qml`
   - Re-read the actual files you are about to touch: `BarContent.qml`, `BarBackground.qml`, `BarPopout.qml`, `MatusConfig.qml` (`bar` adapter, esp. `position` at ~L166 + `onPositionChanged` validator ~L366), `ShellBackgrounds.qml`, `ShellMask.qml`, `ReservationWindows.qml`, the two `MatusBarSection`/`MatusBarGroup` files, and any widget file in scope for the phase.
   - If any assumption in the phase does not match what you just read, **stop, revise the phase, and update this plan** before writing code. Do not guess around the mismatch.
3. **Load the relevant skills by reading their `SKILL.md`:**
   - `.agents/skills/code-structure/SKILL.md` (where each piece belongs — geometry/state live in `Modules/Bar`, not `Core/`, because only Bar uses them).
   - `.agents/skills/refactor-readability/SKILL.md` (authoritative style rules: no `_` prefixes, property grouping, section ordering, separation of concerns).
   - `.agents/skills/frontend-design/SKILL.md` (tokens, multipliers, component reuse) when touching widgets/chrome.
4. **Read the mandatory constraint docs in full before touching layout code:**
   - `.agents/docs/constraints/performance.md` (8ms budget, `layer.enabled` gating, `ClippingRectangle` vs `MultiEffect`, FBO discipline).
   - `.agents/docs/constraints/gotchas.md` (§7 layer-once fade, §10 hover-zone adjacency, §11 `activePopups` leak, §14 hover-sink poison, §21 layout implicit overwrite, §27 opposing-anchor stretch).
5. **Read the implementation record + domain docs for the phase:**
   - [vertical-bar.md](vertical-bar.md) — what PR #262 did and why (locked decisions §1.1–1.3; traps §13; as-built nitpicks §14).
   - `.agents/docs/architecture/bar-panels.md`, `bar-popouts.md`, `unified-shell.md`, `island-and-dashboard.md`, `imports-and-vfs.md` (scanner anchor imports — no `qmldir` files, absolute `qs.*` imports).
6. **Release discipline:**
   - One surface per commit. Never a whole-file rewrite in one commit unless the file is being split (Phases 3–5 say which).
   - End every phase with `make qml-lint` green + the phase's manual matrix (§12). `make qml-fmt` once at the end only (never system `qmlformat`).
   - Do **not** run `scripts/dev/test-shortcuts.sh` yourself — add tests if the phase adds shortcuts, and let the user run them.
   - If a phase ships no behavior change, say so in the commit message (`refactor(bar): …`).

If you are mid-phase and the code changes underneath you (e.g. user rebases, PR #262 gets new commits), restart the phase from step 1.

---

## 1. Decisions locked (do not relitigate without the user)

### 1.1 Normalize coordinates, never rotate pixels
- Do not 90°-rotate the bar, its viewport, or widget content. Text rotation is prohibited (except the single end4 battery-glyph exception, which we do not copy). Rotation breaks `Row`/`Column` semantics, hover delivery (gotchas §10), ripple clipping, and input masks, and forces per-widget special cases forever.
- The refactor **rotates the math**: one geometry object owns the axis swap; all other code speaks along/across only.
- The existing single `MatusConfig.bar.position` 4-way enum (`"top" | "bottom" | "left" | "right"`, default `"top"`, validated) stays. No second enum, no boolean pair. New `Orientation`/`Edge` enums are derived from it inside geometry only.

### 1.2 Two enums replace four bools
- `Orientation { Horizontal, Vertical }` and `Edge { Start, End }` (top/left→Start, bottom/right→End).
- `isBottom/isVertical/isLeftBar/isRightBar` become **deprecated aliases** for one release (1-line computed wrappers), then deleted in Phase 7. No consumer keeps all four.

### 1.3 Along/across naming is the law
- `along` = bar length axis (horizontal: screen X; vertical: screen Y). `across` = thickness axis (horizontal: screen Y; vertical: screen X).
- New names: `barAlongLength`, `barAcrossThickness`, `startPos`, `endPos`, `padStart/padEnd`, `sectionAlongSize`, `islandAlongSize`, `clearanceAlong`, `revealOffset`, `anchorFor(section, size, overshoot)`.
- Old duals (`barWidth/barLength`, `barTopY/barBottomY`, `barLeftX/barRightX`, `contentWidth/contentHeight`, `leftIslandWidth/Height`, `clearanceDistance/X`, `revealTranslateX/Y`, `leftPad/rightPad/topPad/bottomPad`, `getSectionAnchorX/Y`) become deprecated aliases, then deleted.

### 1.4 Where new code lives (per `code-structure`)
- `BarGeometry` and `BarState` are **module-scoped** (`quickshell/Modules/Bar/`), because only Bar consumes them. They do not go in `quickshell/Core/` (those are cross-layer singletons) and not in `Components/` (they hold bar state — `Components` must never import services or hold system state).
- If VFS/imports need scanner anchors, add `import qs.Modules.Bar.X as X` to `BarContent.qml` with the `as` alias (mandatory — see `imports-and-vfs.md`).

---

## 2. Diagnosis — the property/binding hell (measured on `feat/verticalBar`)

Re-measure these yourself in pre-flight (§0 step 2); they are a snapshot, not a contract.

- **Branch-site count:** `isVertical` 315 hits, `isLeftBar`/`isRightBar` 116, `isBottom` 142 across `quickshell/`. Worst file: `BarBackground.qml` **111** (`x: root.isVertical ? … : …` on nearly every rectangle), then `BarContent.qml` **65**, `ShellBackgrounds.qml` 34, `BarPopoutBackground.qml` 22.
- **Property sprawl:** `BarContent.qml` (628 lines) declares **93** properties — position bools, mode bools (`isFloat`/`isWaterdrop`/`isHugging`/`isConnectedIsolated`/`isIsolated`/`isIsland*`), four pads, two bar sizes, two icon sizes, six island sizes, eight edge coordinates, four clearance coordinates, two reveal translates, two orientation offsets, and more. Consumers read whichever twin they need; nothing is canonical.
- **Twin duplication (behavior-identical code, twice the maintenance surface):**
  - `getSectionAnchorX` vs `getSectionAnchorY` (`BarContent.qml`) — same shape, different axis.
  - `computeTargetX` vs `computeTargetXVertical`, `computeTargetY` vs `computeTargetYVertical` (`BarPopout.qml`) — same clamping logic, different axis.
  - `barLeftX/barRightX` vs `barTopY/barBottomY`, `clearanceDistance` vs `clearanceDistanceX`, `revealTranslateX` vs `revealTranslateY`, `leftPad/rightPad` vs `topPad/bottomPad`.
  - Connected-isolated cutouts in `ShellBackgrounds.qml` repeat the same `orientationOffsetX/Y` block per rect.
- **Ternary-per-rectangle:** every `BarBackground` rect branches x/y/width/height on `isVertical` **and** translates on `barTranslateX/Y` **and** connects on `connectLeft/Right/Top/Bottom` — three axis decisions per rect, each easy to break in isolation (all four connected-isolated blocks previously had dead identical branches, §14 of `vertical-bar.md`).
- **State scattered, no machine:** `reveal` vs `islandReveal` (two expressions over the same hover/active inputs, differing only by axis), `revealProgress` vs `islandRevealProgress`, `orientationOffsetX/Y`, `MatusOverlays.activePopups`/`pendingBarReveals` parking, `DynamicIsland.isHovered`/`isExpanded`, `BarPopout.PositionMode` + `isSideOpen`/`isEdgeAnchored`. No one place can answer "what visibility state is the bar in".
- **Duck-typed vertical:** `MatusBarSection` injects `vertical: bool` into widget items (`if (item && "vertical" in item)`); each widget re-branches on it.

**Root causes, in order:** (1) no geometry object — the axis swap is re-derived per consumer; (2) dual naming preserved instead of replaced — both worlds kept alive; (3) state machine left implicit — reveal logic duplicated instead of centralized.

---

## 3. Target architecture (end state)

**One shell, one geometry, one state owner.** Behavior identical; only derivation moves.

### 3.1 `BarGeometry` (`Modules/Bar/BarGeometry.qml`, instantiable `Item` owned by `BarContent`)
- Single reader of `MatusConfig.bar.position`; exposes `orientation`, `edge`, `isVertical` (deprecated alias), `isBottom` (deprecated alias).
- Single source of all geometry: `length`, `thickness`, `startPos`, `endPos`, `padStart`, `padEnd`, `frameInset`, `barRect` (along/across rect, not `Qt.rect` — see §3.2), `clearance`, `reservationZone`, `revealOffset`.
- Single anchor function `anchorFor(section, size, overshoot)` — `getSectionAnchorX/Y` deleted.
- Single projector `project(alongRect) -> Qt.rect` mapping an along/across rectangle to screen `x/y/width/height`. Consumers bind `x: geo.project(r).x` — one line, zero ternaries.
- Pure: no visual children, no hover, no `activePopups`. Testable values only. Uses `Theming.*` tokens exactly as today (no new magic numbers).
- Accepted shape (pick the smaller diff during Phase 1, keep it):
  ```qml
  // --- Orientation ---
  enum Orientation { Horizontal, Vertical }
  enum Edge { Start, End }
  readonly property int orientation: MatusConfig.bar.position === "left" || MatusConfig.bar.position === "right" ? Orientation.Vertical : Orientation.Horizontal
  readonly property int edge: (MatusConfig.bar.position === "bottom" || MatusConfig.bar.position === "right") ? Edge.End : Edge.Start
  ``` (exact names finalized in Phase 1, keep the two-enum shape).

### 3.2 Along/across property law (no new duals)
- Every geometric property is named `*Along*` or `*Across*`: `barAlongLength`, `barAcrossThickness`, `sectionAlongSize`, `islandAlongSize`, `clearanceAlong`, `padStart/padEnd`, `revealOffset`.
- Mixed-axis values keep explicit axis suffixes only where along/across is genuinely ambiguous (`frameInset` stays — it is a thickness scalar).
- Legacy duals remain as `readonly property …: geo.…` one-line aliases until Phase 7 deletes them.

### 3.3 Silhouette split (`Modules/Bar/` — four files, one writer each)
- `FloatPill` (free capsule), `Waterdrop`, `ConnectedIsolated`, `Hugging` — each written **once in along/across space**, projected through `geo.project()`.
- Each takes `(geometry: BarGeometry, rect: alongRect)` and owns one silhouette. The 4-way `mode`/`floatStyle`/`connectedShape` dispatch in `BarBackground.qml` becomes a `Loader` switch on mode, not 111 inline branches.
- Fade discipline unchanged: connected chrome at local `1`, fade once at `shellBackground` (`Theming.connectedSurfaceOpacity`); detached at `Theming.floatSurfaceOpacity` (gotchas §7). No per-silhouette fade.

### 3.4 Popout unification (`BarPopout.qml` + `BarPopoutBackground.qml`)
- One `computeAnchor(alongSize, acrossSize)` driven by `PositionMode { Anchored, Sectioned, Centered, SideOpen, EdgeAnchoredTop }`; the four `computeTarget*` functions are deleted. `SideOpen` is today's side-open policy (bar edge pinned, section Y/Z centered along it), named as a mode instead of the derived `isSideOpen` bool.
- `BarPopoutBackground` fillets keyed by `(orientation, edge)` — one branch, not eight `connect*` ternaries.
- `activePopups`/`pendingBarReveals` idempotent register/unregister guard (gotchas §11 `popupRegistered` pattern) is preserved verbatim and **moved to `BarState`** (Phase 5), not duplicated.

### 3.5 `BarState` (`Modules/Bar/BarState.qml`, owned by `BarContent`)
- Finite-state owner for visibility: `Visibility { Hidden, Revealing, Visible, Parked }` per surface (bar, island) — replaces inline `reveal`/`islandReveal` expressions.
- Owns `revealProgress`/`islandRevealProgress` animation drivers, `pendingBarReveals` parking, and `orientationOffset` animation. `BarContent` keeps only the layout tree.
- No child items; subscribers read `state.barReveal` / `state.islandReveal` (MatusMotion tokens only, never raw ms).
- Click-scrim / input-mask gating stays in `ShellMask.qml` — `BarState` publishes, mask subscribes. Do not inline masks into state or vice versa (`refactor-readability` §1).

### 3.6 Widget chrome — orientation enum (no `vertical: bool`)
- `MatusBarSection`/`MatusBarGroup`/`MatusBarPillWidget` expose `orientation: BarGeometry.Orientation` (or a plain `int` mirror with the same values). `Row↔Column`, `padLeft/padRight↔padTop/padBottom`, `ImplicitWidth↔ImplicitHeight` decisions derive in exactly one place per component.
- `MatusBarIconWidget` (square) is unchanged in behavior — verify seam radii pass-through sums still hold in vertical.
- Widgets keep **no chrome** of their own (end4 model, unchanged).

---

## 4. Phase 0 — Baseline characterization (no code)

**Goal:** a bisectable before-picture so every later phase can prove "no behavior change".

- [x] `git status` clean; record HEAD SHA in this plan's as-built log (§14).
- [x] Re-run §0 step 2 measurements and paste the real counts here (replace the snapshot in §2 with dated numbers).
- [x] Record the full camera matrix (§12) for `top/bottom/left/right × float/transparent/connected × free/isolated/waterdrop/hugging × autoHide off/always/smart × island on/off`.
- [x] For each quadrant, capture: bar position/thickness, popout open/close, tray menu ≥6 items, auto-hide reveal from edge, island open on vertical.
- [x] `make qml-lint` green on baseline (record exit code).

**Done when:** dated baseline numbers + images + lint exit are stored alongside this plan (append to §14) before Phase 1 starts.

---

## 5. Phase 1 — Extract `BarGeometry` (additive, zero behavior change)

**Goal:** introduce the single geometry source beside the existing properties; nothing consumes it yet.

- [x] Create `quickshell/Modules/Bar/BarGeometry.qml` (new `Item`, `pragma` not needed — instantiated, not singleton). Follow `code-structure`: module-scoped, no service imports beyond `MatusConfig`/`Theming`.
- [x] Implement §3.1 props in order: enums → `length`/`thickness`/`startPos`/`endPos` → `padStart`/`padEnd` → `clearance`/`reservationZone` → `anchorFor()` → `project()`.
- [x] Every prop forwards from the same `MatusConfig.bar` fields `BarContent` reads today (`position`, `width`, `height`, `floatEdgeMargin`, `floatSideMargin`, `floatRadius`, `connectedFrameThickness`, `island.edgeMargin`). No new magic numbers; reuse today's expressions verbatim.
- [x] Add scanner anchor import to `BarContent.qml` (`import qs.Modules.Bar as BarGeo // scanner anchor` or the parent file that instantiates it — per `imports-and-vfs.md`).
- [x] `BarContent` instantiates `BarGeometry { id: geometry }`; **no binding swaps yet**. Legacy props stay.
- [x] `make qml-lint` green. Manual spot-check: top/bottom unchanged (geometry unused).

**Done when:** geometry exists, lint green, pixel-identical (unused code is the point).

---

## 6. Phase 2 — Route `BarContent` through geometry (aliases only)

**Goal:** every geometric property in `BarContent` becomes a 1-line alias to `geometry.*`; duals survive as aliases, not math.

- [x] Replace, in order, one commit per group (never all at once): position bools → pads → bar sizes → island (width/height) sizes → edge coords (`barTopY`…) → clearance/reservation → `getSectionAnchor*` → `revealTranslate*`/`orientationOffset*`.
- [x] For each replacement, grep the callers of the old prop and update them to the new name in the **same commit** (no mixed reads of both worlds).
- [x] Keep the deprecated aliases (`barWidth`, `barLength`, `barTopY`, `getSectionAnchorX`, …) forwarding to `geometry` until Phase 7. Mark each with `// deprecated: use geometry.barAlongLength` (one line).
- [x] Delete the shadowed duplicate math as you go (e.g. `islandFarEdge` recomputes fold into geometry).

**Done when:** `grep -c "isVertical" BarContent.qml` drops to ≤ 5 (geometry alias only); `make qml-lint` green; per-group matrix passes.

---

## 7. Phase 3 — Split silhouettes (kill the 111-site file)

**Goal:** `BarBackground.qml` stops branching per-rectangle.

- [x] Create one silhouette file per mode (`FloatPill.qml`, `Waterdrop.qml`, `ConnectedIsolated.qml`, `Hugging.qml` — exact filenames set in pre-flight; keep flat, shallow structure per `refactor-readability` §6).
- [x] Each file: written once in along/across space, projected via `geometry.project()`; owns its own radii/connection flags from `(orientation, edge)`.
- [x] `BarBackground.qml` becomes a dispatcher: `Loader` on `mode`/`floatStyle`/`connectedShape`, binding only `geometry` + window size.
- [x] Preserve: single-fade rule (§7), bezel gating (`mode === "connected"`), melt-hide width animation, island `width>0` fallback (do not regress — see `vertical-bar.md` §13).
- [x] Update `ShellBackgrounds.qml` frame cutouts to the same projector where the rect is bar-derived (do not touch drawer/popout cutouts in this phase).
- [x] One commit per silhouette (4 commits), lint green after each.

**Done when:** `grep -c "isVertical" BarBackground.qml` ≤ 5; one mode visually broken = one commit to revert; full silhouette matrix passes.

---

## 8. Phase 4 — Unify popout anchoring

**Goal:** delete the four `computeTarget*` functions; one anchor calculator.

- [x] Add `PositionMode.SideOpen` (and keep `EdgeAnchoredTop`); delete derived `isSideOpen`/`isEdgeAnchored` bools — branch on `positionMode` directly.
- [x] Implement `computeAnchor(alongSize, acrossSize)` per §3.4: reused `targetMargin`/`safeFloatMargin`/`overshootBuffer` semantics verbatim from today's functions (copy behavior, not code).
- [x] Migrate callers in order: `reanchor()` → `performOpen()` → `Dashboard.qml` mode selection → `SystemTrayPopup.qml` `maxHeight` (vertical branch → `geometry` clearance).
- [x] `BarPopoutBackground.qml`: reconnect fillets to `(orientation, edge)`; delete the 22-site ternary block.
- [x] Verify `fixedMiddlePan` parallax and `contentSpatialProgress` curtain unchanged (sign of slide documented with `// why` comment).

**Done when:** `grep -n "computeTarget" BarPopout.qml` returns only the unified function; side-open + edge-anchored + centered matrix passes; lint green.

---

## 9. Phase 5 — Centralize reveal state (`BarState`)

**Goal:** `BarContent` no longer computes visibility inline.

- [x] Create `BarState.qml`: `Visibility` enum, `barReveal`/`islandReveal` bools, progress drivers (`Behavior` on `revealProgress` from `MatusMotion` tokens only).
- [x] Move `reveal`/`islandReveal` expressions + `activePopups`/`pendingBarReveals` parking + `orientationOffset` animation into it. Keep the §11 idempotent guard and the vertical island/dashboard exclusion (`pendingBarReveals === 0` when top-anchored) verbatim.
- [x] `BarContent`, `ShellMask.qml`, `ShellBackgrounds.qml`, `DynamicIsland.qml` subscribe. No logic left in `BarContent` for visibility.
- [x] Confirm hover adjacency (gotchas §10): side strips stop exactly at `geometry.startPos`/`endPos`; zero overlap — record adjacency arithmetic in a comment.

**Done when:** one state machine answers all visibility questions; auto-hide × fullscreen × popout-parking matrix passes; lint green.

---

## 10. Phase 6 — Widget orientation enum

**Goal:** `vertical: bool` duck-typing replaced by `Orientation`.

- [x] Propagate `orientation` through `MatusBarSection` → `MatusBarGroup` → `MatusBarPillWidget` (and `MatusBarIconWidget` passthrough, no behavior change).
- [x] Per widget (Phase 4 order from `vertical-bar.md` §8 — squares first, then `Clock`/`SystemTray`/`SystemMonitor` redesigns): replace `vertical` reads with `orientation === Vertical`; keep icon-only collapse, grid transpose, and badge positions identical.
- [x] Delete `vertical` from every widget + the inject-if-exists line in `MatusBarSection`.
- [x] Per-widget gate: `make qml-lint` + left/right visual check (pill/hover seams, tray menus, workspace wheel).

**Done when:** `grep -R "vertical" quickshell/Modules/Bar/Widgets/` returns only history comments + `orientation` enum cases; lint green.

---

## 11. Phase 7 — Hub, docs, and legacy-alias deletion

**Goal:** the old world is gone; docs match the new names.

- [x] Delete deprecated aliases (`isBottom`/`isLeftBar`/`isRightBar` outside geometry, dual sizes/coords, `getSectionAnchorX/Y`; `geometry.isVertical` inside `BarGeometry` is retained as the canonical bool projection per 7a + purge).
- [x] Rename Hub rows/labels already handled in PR #262 (`BarLookSettings`, `WidgetStylingSettings` pill-width) — verify they read `geometry` equivalents, not deleted names.
- [x] Update `bar-panels.md`, `bar-popouts.md`, `unified-shell.md`, `island-and-dashboard.md`: replace dual-name tables with along/across + `Orientation`/`Edge`; link this plan from `plans/vertical-bar.md` §14.
- [x] `make qml-fmt` (once) → `make qml-lint` green → full matrix (§12) sign-off.

**Done when:** zero `isLeftBar`/`isRightBar` outside `BarGeometry.qml`; docs reference only real code symbols; lint green.

---

## 12. Full verification matrix (run before merge — do not skip)

- `position` ∈ {top, bottom, left, right} × `mode` ∈ {float, transparent, connected} × `floatStyle/connectedShape` ∈ {free, isolated, waterdrop, hugging} × `autoHide` ∈ {off, always, smart} × `fullscreen` × `island` ∈ {on, off} × `popoutMode` ∈ {connected, float} × `bezelMode` ∈ {on, off}.
- Spot-check per quadrant: every popout (CC, Media, Notifications, PowerProfile, SystemMonitor, ActiveWindow, Tray), toast, snip, OSD, adaptive shadow — no overlap with the bar at any `revealProgress`.
- `make qml-lint` exit code recorded; `matus logs` shows no `Bar`/`Ovl`/`Cfg` warnings (invalid `position` must still clamp + log).
- Characterization images (§4) compared: top/bottom byte-identical to baseline; left/right identical to PR #262 behavior.

---

## 13. Risks & traps (watch these first — from `gotchas.md` / `vertical-bar.md` §13)

- **Anchor-race stretch (§27):** never `anchors.top: X ? parent.top : undefined` on explicit-size items. Projector returns arithmetic `x/y` only.
- **Hover adjacency (§10):** strips must stop at `geometry.startPos`/`endPos`; one overlap kills widget hover.
- **Layer-once fade (§7):** connected chrome local `1`, fade at `shellBackground` once; detached self-fade. Per-container fade = dark seams. Same for every split silhouette.
- **Island width 0 fallback:** keep `width>0 ? width : currentWidth` in frame cutouts during loader incubation, or fillets collapse.
- **`activePopups` idempotence (§11):** keep `popupRegistered` guard across the `BarState` move, or the bar never re-hides.
- **Hover-sink poison (§14):** keep `hoverEnabled: true` sinks in `BarPopout`/`ShellWindow`/notification surfaces; new materialized hover items need the same sink.
- **Margin throttling (`performance.md` §9):** integer-round `WlrLayershell.margins`; never animate margins per-frame.
- **`SystemTrayPopup` sizing:** re-verify the vertical `maxHeight` cap from PR #262's fix (it uses screen-height clearance, not `barTopY`) after Phase 4.
- **Scope creep:** any phase that wants to "also fix" widget behavior or add a feature stops; that belongs in a new plan. This refactor is behavior-preserving.

---

## 14. As-built log (append as phases land)

- 2026-11-08, HEAD 73aeada2 (branch `refactor/improveCode`): baseline re-measured — `isVertical` 315, `isBottom` 142, `isLeftBar/isRightBar` 116, `BarBackground.qml` 111, `BarContent.qml` 65, 93 props. Matches §2 snapshot; no drift. Lint green.
- Phase 1 (c1abac19 `refactor: extract BarGeometry as bar geometry source`): new `BarGeometry.qml` (Orientation/Edge enums, along/across sizes+positions, `anchorFor()`, `project()`, `barRect`) instantiated in `BarContent`, unused. Lint green, pixel-identical.
- Phase 2 (84aba26d position/mode, a7ef1d71 pads/sizes, 5ab1cd88 edge coords, f0108bed anchors): `BarContent` geometry props now alias `geometry.*`; `getSectionAnchorX/Y` are 1-line `anchorFor()` wrappers. Lint green after each.
- Phase 3 (6a81aaf5 float pill, 86b697d1 float isolated, 22471fc2 waterdrop, 3d594af5 connected isolated, ed3ab08e hugging): silhouettes split to `BarFloatPill/BarFloatIsolated/BarWaterdrop/BarConnectedIsolated/BarHugging.qml`; `BarBackground.qml` is a ~100-line dispatcher (`isVertical` 111→0). Lint green after each. Note: total `isVertical` rose to 329 temporarily because each split file carries its own mapping block — the next refactor slice (silhouette projector conversion) removes those.
- Phase 4 (f794fad3 `refactor: unify popout anchoring on along and across`): `PositionMode.SideOpen` added; four `computeTarget*` deleted, replaced by `targetAlong()/targetAcross()` sharing `targetMargin()`; `reanchor()/performOpen()` call unified `computeTargetX/Y`. −92/+64 lines. Lint green.
- Phase 5 (05afe12a `refactor: centralize bar reveal state in BarState`): new `BarState.qml` (Visibility enum, progress drivers, orientation offsets, translates); `BarContent` aliases preserve all readers. Lint green.
- Phase 6 (943845ba `refactor: add orientation port to bar chrome components`): `orientation` port added to `MatusBarSection` (authoritative, `vertical` = computed alias) → `MatusBarGroup`/`MatusBarPillWidget` (additive ports). Widget bool declarations untouched by design — next pass migrates each widget per plan §10.
- 2026-11-09, Phase 7a close-out (on top of HEAD 6a15eb27, branch `refactor/improveCode`, working tree at log time): scoped Phase 7 — deleted `BarContent` position-bool aliases (`isBottom`/`isVertical`/`isLeftBar`/`isRightBar`) and `getSectionAnchorX/Y`; `BarState` derived bools inlined to `orientation`/`edge`; migrated every `bar.*` alias reader (`BarPopout`, `BarPopoutBackground`, `ShellBackgrounds`, `AdaptiveShadow`, `IslandBackground`, `IslandConnectedBackground`, `DynamicIsland`, `Dashboard`, `Notifications`, `SystemTrayPopup`, `OsdPanelWindow`, `ShellMask`, `ReservationWindows`, `WallpaperContent`) to `geometry.orientation`/`geometry.edge` (int mirrors with `MatusConfig` null-bar fallbacks). Bar orientation/edge flip anims now listen to `geometry` via `Connections` (same restart semantics); `BarPopout` reanchors on `geometry` orientation/edge changes. `bar.*` alias reads are now zero (only a historical comment in `BarGeometry.qml` names `getSectionAnchorY`); `isLeftBar`/`isRightBar` remain only in `BarGeometry.qml` (allowed) + `SnipThumbnail.qml` (`MatusConfig`-local, exempt — cross-module `BarGeometry` import deliberately avoided). `MatusBarSection.vertical` re-labelled as deferred-widget-plan bridge (widgets still read it). Docs updated: `bar-panels.md` (geometry/BarState + widget bridge), `bar-popouts.md` (`targetAlong`/`targetAcross` + `anchorFor`). Deliberately kept for the deferred plan: dual span/edge/size aliases consumed by silhouettes + `BarPopout`/`ShellBackgrounds`, silhouette local `isVertical` mirrors (already derived from `orientation`), `Hub`/`SnipThumbnail`/`OsdPanelWindow`-local `MatusConfig` bools, `Drawers` `isBottom` (MatusConfig-derived dock side), `BarPopout.isSideOpen`/`isEdgeAnchored` conveniences, `PixelClock` (unrelated bgwidget config).
- 2026-11-09, enum-dialect purge (follow-up to Phase 7a, landed as `9995a5ba` on `refactor/improveCode`): migrated the 12 remaining raw-int files to `BarGeometry.Orientation/Edge` + `geometry.isVertical` (`ReservationWindows`, `DynamicIsland`, `Dashboard`, `Notifications`, `SystemTrayPopup`, `MatusBarSection`, `WallpaperContent`, `OsdPanelWindow`, `IslandBackground`, `IslandConnectedBackground`, `BarPopout`, `AdaptiveShadow`). `MatusConfig` null-bar fallbacks return `Orientation.Vertical/Horizontal` + `Edge.End/Start` instead of `1/0`; `MatusBarSection.vertical` now compares against `Orientation.Vertical` (callers already pass `geometry.orientation`, int port unchanged). `BarPopoutBackground` left untouched — its `orientation/edge` are the popout opening-direction seam, not bar position. `geometry.isVertical` retained as the canonical bool projection (comment re-labelled; not deleted in Phase 7 — deletion applies to `isBottom`/`isLeftBar`/`isRightBar` outside geometry). Gate note: `? 1 : 0` greps must scope to `bar.position` fallback lines (unscoped matches opacity ternaries). `make qml-fmt` + `make qml-lint` exit 0; runtime import resolution unverified (no shell run).
- **Deferred (new plan):** [vertical-bar-widget-orientation.md](./vertical-bar-widget-orientation.md) — Phase 6 remainder + silhouette dual cleanup + widget polish. This branch must not delete `Section.vertical` first.
- 2026-11-09→10, widget-orientation branch `refactor/polishVerticalWidget` close-out: A2 (chrome `MatusCavaBars` + `DotSpacer`/`VerticalSpacer`/`WorkspacesAlt`/pass-throughs migrated; 14 widgets + polish), A3 (`Section.vertical` + 2 injection lines + 17 aliases deleted; `orientation` is now the sole feed), B (9 `BarContent` island duals → `left/middle/rightSectionAlongSize`, readers in silhouettes/`ShellBackgrounds`/hitboxes), docs §6 (bridge note removed, `computeTargetX`/`targetAlong`/`targetAcross` + `padAlong` + `alongOffset/acrossOffset` language, both plans cross-linked). Runtime visual matrix (§12) signed off by user 2026-11-10 (looks good, user-run).
- 2026-11-10, optional cleanups (same branch, behavior-preserving): silhouette local `isVertical`/`isStartEdge` mirrors deleted in `BarFloatIsolated`/`BarWaterdrop`/`BarConnectedIsolated` → `orientation`/`edge` int mirrors (`BarFloatPill`/`BarHugging` already clean; `grep -c isVertical Background/*.qml` = 0). `BarState` `revealTranslateX/Y` collapsed to single `acrossOffset` (verified sign/pad parity for all 4 quadrants; `dynamicIslandRevealTranslateY` fallback → `acrossOffset`, horizontal-only so identical); external dual readers migrated to `alongOffset`/`acrossOffset`/`offsetDelta(0, acrossOffset)` (`AdaptiveShadow`, `IslandConnectedBackground`, `BarDynamicIslandHitbox`); `DrawersContent` curtain comment updated to `acrossOffset`; `BarPopout.isSideOpen`/`isEdgeAnchored` kept as canonical `positionMode` projections (comment added, 30+ call sites left intact). Counts after: `isVertical` 315 (baseline) → ~90 (remainder is `BarGeometry` source + canonical `geometry.isVertical` projections + exempt `Hub`/`SnipThumbnail`/`PixelClock` `MatusConfig` locals); `BarContent` 93 → 36 props; `isLeftBar`/`isRightBar` only in `SnipThumbnail` + history; `revealTranslateX/Y` = 0 in `quickshell/`. `make qml-lint` green.

---
Skipped: reference-shell re-reads (end4/ii) — the refactor copies no new widget geometry, so they are not needed. Risk: Phase 6 (`Clock`/`SystemTray`/`SystemMonitor` redesign parity) is the long pole — ~25 widget files; land it per-widget or not at all.
