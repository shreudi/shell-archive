<!--
Agent Navigation Card:
- Domain: Deferred architecture-deepening candidates from the 2026-12-03 architecture review
- Key Symbols: MatusOverlays.activeOverlay, HubChapters, PageCompRegistry, HubSearchRegistry, BarPopout, Sidebar, BarGeometry, ShellOverlays
- Related Docs: .agents/docs/architecture/unified-shell.md, .agents/docs/architecture/bar-panels.md, .agents/docs/architecture/bar-popouts.md, .agents/docs/architecture/settings-hub.md
- Relevant Skills: codebase-design, code-structure, improve-codebase-architecture
-->

# Deferred Architecture Deepening Candidates

From the 2026-12-03 review (report: `/tmp/architecture-review-*.html`, explorer findings). A second batch of candidates from the 2026-12-04 review lives in [architecture-deepening-2026-12.md](architecture-deepening-2026-12.md). Three candidates landed already: doc-drift repair, ShellMask region predicates (commit `436fddca`), blob-field feeder contract (commit `92990705`). Each feeder now exposes one `fieldFeed` grouping shapes, optional dent, and deformation matrices. The five below are **planned, not done** — each with a current-state check (run the greps before acting; if they come back empty, the work may already be done) and a revisit path.

## 1. Semantic overlay-open queries — *Strong, smallest diff*

`activeOverlay` is a union of three unrelated types (BarPopout | Sidebar | DynamicIsland); consumers each invent a duck-typed probe, and a service reads UI string internals.

**Check:** `grep -rn "activeOverlay" quickshell --include="*.qml" | grep -v "Modules/Bar/\(Popout\|Sidebar\|Island\)/"` — four+ probes is the smell (`MatusResourceService.qml`, `ControlCenterToggle.qml`, `WallpaperParallaxState.qml`, `BarState.qml`).

**Revisit:** Add `isOverlayOpen(key)` / `anyModalOpen` / `overlayKind` to `quickshell/Core/MatusOverlays.qml`; convert consumers to ask by key. Unlocks making `BarState.barReveal` a pure, testable function.

## 2. Hub navigation string ids — *Strong, biggest AI-navigability win*

Three registries correlate by positional integer: chapter model ↔ component registry (`// id: N` comments) ↔ search registry (59 literal `subPageIdx:`). Inserting a page silently rebinds every later id.

**Check:** `grep -c "subPageIdx:" quickshell/Modules/Hub/HubSearchRegistry.qml` and `grep -n "Index-correlated\|subpage .* of Chapter" quickshell/Modules/Hub/*.qml`.

**Revisit:** Introduce stable string ids (`"style/wallpaper"`, `"bar/clock"`) resolved through one registry (`PageCompRegistry.qml` + `HubChapters.qml` + `HubSearchRegistry.qml` merge or share the symbol); `MatusOverlays.toggleWidgetSettings(int)` gains a string path.

## 3. Overlay lifecycle controller — *Strong*

Refcount (`registerPopup`/`unregisterPopup`), the `activeOverlay` slot writes, the Polkit open-guard, and teardown sequencing are hand-rolled in three drifted copies: `BarPopout.qml`, `Sidebar/Sidebar.qml`, `Island/DynamicIsland.qml` (see gotchas §11 for one of the traps).

**Check:** `grep -rn "registerPopup\|MatusPolkitService.isActive\|activeOverlay = " quickshell/Modules/Bar --include="*.qml" | wc -l` — 25+ hits across the three hosts means still duplicated; byte-identical `registerPopup` bodies in two files = still drifted.

**Revisit:** One `MatusOverlayController` (singleton beside `MatusOverlays`) owning refcount + activeOverlay slot + Polkit guard + close sequencing; hosts keep only `open()/close()`/`closeFinished`. Land together with candidate 1 (same slot).

## 4. Declarative overlay list — *Worth exploring, mechanical*

`ShellOverlays.qml` repeats the identical Loader block 7+ times; five popout wrappers differ only in log tag; `MatusOverlays` declares ~22 bespoke toggle signals that funnel into `requestOverlay` anyway.

**Check:** `grep -c "notifyLoaded" quickshell/Modules/UnifiedShell/ShellOverlays.qml` and `grep -c "signal toggle" quickshell/Core/MatusOverlays.qml`.

**Revisit:** Descriptor list (`key`, `component`, `warm`) iterated by an Instantiator in `ShellOverlays.qml`; generic `toggleOverlay(key, …)` replaces the signal bus; wrappers shrink to pure content.

## 5. Null-safe orientation source — *Worth exploring*

`BarGeometry` is the declared single geometry source, yet ~20 files re-derive orientation from `MatusConfig.bar.position` with a hand-copied null-bar fallback; 55 files hold `property var bar` (the whole BarContent surface leaks through the seam).

**Check:** `grep -rn 'position === "left" || ' quickshell --include="*.qml" | wc -l` and `grep -rln "property var bar" quickshell --include="*.qml" | wc -l`.

**Revisit:** Null-safe static path on `BarGeometry` (`orientationFor(position)`-style, or a per-screen shell-context singleton); consumers receive orientation/edge numbers instead of the BarContent root. Migrate file by file — the copied fallbacks are the drift-bug class this kills.

## Also known (lower priority)

- **Frame-fill generalization:** `ShellBackgrounds.qml` `leftThickness`/`rightThickness` hardcode the sidebar band branch next to the hugging-bar blend — two real adapters for "fill a frame edge". Generalize into the feeder contract (`frameFill` member) only if a third filler appears.
- **Silhouette duck-typed read of overlay state:** `BarPopoutBackground`/`SidebarBackground` read ~20 duck-typed members off the active overlay (`_popout`/`_overlay`). Declaring that contract is the big, visually risky slice — do after 1–5 land.
