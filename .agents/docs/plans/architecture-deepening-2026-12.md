<!--
Agent Navigation Card:
- Domain: Consolidated, prioritized architecture-deepening plan (merges the 2026-12-03 and 2026-12-04 review candidates)
- Key Symbols: MatusOverlays.isOverlayOpen, MatusOverlayController, HubChapters, PageCompRegistry, HubSearchRegistry, BarGeometry, ShellOverlays, WalldSession, WidgetStyleTokens, MatusSwipeDismiss, MatusConfig.services.clock, LauncherCommands, ScanningDeviceDetail, MatusMprisService, NotificationView
- Related Docs: .agents/docs/architecture/unified-shell.md, .agents/docs/architecture/bar-panels.md, .agents/docs/architecture/bar-popouts.md, .agents/docs/architecture/settings-hub.md, .agents/docs/architecture/background-widget-styles.md, .agents/docs/backend/skwd-integration.md
- Relevant Skills: codebase-design, code-structure, improve-codebase-architecture
-->

# Architecture Deepening Plan — consolidated

Merges the deferred candidates from the 2026-12-03 review (formerly [architecture-deepening.md](architecture-deepening.md), now a pointer here) and the 2026-12-04 review (report: `/tmp/architecture-review-20261204-022711.html`, three parallel explorers over Sidebar/Notifications, Drawers/BackgroundWidgets, Config/Services/Wallpaper). Ordered by when to do them: quick wins first, then big rocks needing a dedicated session, then bounded-payoff items, with an explicit defer/avoid list at the end.

**Ordering rationale.** Small-diff candidates in hot areas go first (momentum + immediate locality wins); risky or wide candidates are big rocks that must not be started between features; items whose payoff depends on other candidates landing are sequenced behind them; items failing the rule of three or passing the deletion test already are marked avoid.

**Landed already:**
- 2026-12-03 review: doc-drift repair, ShellMask region predicates (`436fddca`), blob-field feeder contract (`92990705` — each feeder exposes one `fieldFeed` grouping, optional dent, deformation matrices).
- 2026-12-04 review: **BackgroundWidgetEntry** (`0fc0af70`) — the 24 copy-pasted wrapper→config adapters in `BackgroundWidgets.qml` are one adapter component owning persistence/defaults/logging (host −287 lines; landed check: `grep -c "onPositionCommitted" quickshell/Modules/Background/BackgroundWidgets/BackgroundWidgets.qml` → 2, was 24).

Each candidate keeps a current-state check (run the greps before acting; if they come back empty, the work may already be done) and a revisit path.

## Do first — small diffs, low risk

### 1. Semantic overlay-open queries — *Strong, unblocks #2*

`activeOverlay` is a union of three unrelated types (BarPopout | Sidebar | DynamicIsland); consumers each invent a duck-typed probe, and a service reads UI string internals.

**Check:** `grep -rn "activeOverlay" quickshell --include="*.qml" | grep -v "Modules/Bar/\(Popout\|Sidebar\|Island\)/"` — 11 hits; four+ probes is the smell (`MatusResourceService.qml`, `ControlCenterToggle.qml`, `WallpaperParallaxState.qml`, `BarState.qml`).

**Revisit:** Add `isOverlayOpen(key)` / `anyModalOpen` / `overlayKind` to `quickshell/Core/MatusOverlays.qml`; convert consumers to ask by key. Unlocks #2 and making `BarState.barReveal` a pure, testable function.

### 2. Overlay lifecycle controller — *Strong, land with #1*

Refcount (`registerPopup`/`unregisterPopup`), the `activeOverlay` slot writes, the Polkit open-guard, and teardown sequencing are hand-rolled in three drifted copies: `BarPopout.qml`, `Sidebar/Sidebar.qml`, `Island/DynamicIsland.qml` (see gotchas §11 for one of the traps).

**Check:** `grep -rn "registerPopup\|MatusPolkitService.isActive\|activeOverlay = " quickshell/Modules/Bar --include="*.qml" | wc -l` (→ 40); byte-identical `registerPopup` bodies in two files = still drifted.

**Revisit:** One `MatusOverlayController` (singleton beside `MatusOverlays`) owning refcount + activeOverlay slot + Polkit guard + close sequencing; hosts keep only `open()/close()`/`closeFinished`. Land together with #1 (same slot).

### 3. Clock-format semantics derived at the adapter — *Strong, smallest diff overall*

The config adapter owns the format string and its 3 presets, but 8 clock surfaces re-derive 12-hour semantics from the raw string: `format.toLowerCase().indexOf("ap")` verbatim in 5 files, `indexOf("AP")` in 3, `h % 12 || 12` meridian math duplicated. The repo's own natural experiment: deepening at the seam (#265 temperature) touched 3 files; centralizing without depth (#266 clock) touched 13.

**Check:** `grep -rln 'toLowerCase().indexOf("ap")' quickshell --include="*.qml" | wc -l` (→ 5).

**Revisit:** Add `is12Hour` / `meridiemUppercase` / `formatTime(date)` to the `services.clock` adapter object in `MatusConfig.qml` (validation handler already lives there, ~L923-931); consumers drop their copies. Preset → derived-semantics table becomes unit-testable.

### 4. Swipe-to-dismiss gesture module — *Strong*

The DragHandler + threshold (`width * 0.35`) + snapback + exit-anim quartet exists three times (`NotificationPopupCard.qml`, `NotificationGroupedCard.qml` group-level and item-level). Drifted: PopupCard has `_snapping`/`_removing` guards and pauses the countdown on exit; the two GroupedCard copies have neither and reset swipe state by hand in `onGroupDataChanged`. A #295-class gesture fix must land three times.

**Check:** `grep -rn "0.35" quickshell/Modules/Notifications --include="*.qml"` (→ 3 copies).

**Revisit:** One `MatusSwipeDismiss` delegate (module Components dir) owning the machine, emitting `dismissRequested(left)`; cards supply exit direction/target and their own policy. Commit decision becomes assertable without dragging cards in a live session. Bundles with the countdown-pause invariant in Defer (same files).

## Big rocks — schedule a dedicated session, don't start between features

### 5. Walld session state machine extraction — *Strong, hottest area, riskiest*

`MatusWallpaperService` (1371 lines) fuses policy (config, battery, session lock, eco, preview) with the walld transport FSM: 7 interlocked flags mutated at ~30 sites, driven by a 12-branch raw `messageReceived` if-chain, with the "surface never unmaps over a dead walld / re-assert pause on every apply" invariant enforced only by hand-placed `syncWalldPause` (5 sites) / `syncWalldBattery` (6) / `syncWalldUnload` (8) calls. Zero tests on the QML side; 9 of the last 15 commits touch this area — the payoff grows every week it stays fused.

**Check:** `wc -l quickshell/Services/MatusWallpaperService.qml` (→ 1371) and `grep -c "walldConnected\|RenderReady\|ApplyPending\|Degraded\|Unloaded\|AppliedPath" quickshell/Services/MatusWallpaperService.qml` (→ 42); 12-branch chain at ~L1136-1367.

**Revisit:** One `WalldSession` module (internal singleton beside the service) exposing `apply/setPaused/setUnloaded/rendering/degraded`; owns the 7 flags, converts raw `skwd_*` replies into typed signals, holds the re-assert invariants in one place. First slice: adopt the proven `MatusDaemonService` typed-signal seam for `skwd_*` (same regression exists in `MatusMatugenService` and snip/color events). Also give the `cleanPath` QML↔Go mirror (`MatusWallpaperService.qml:1012-1026` ↔ `backend/internal/matugen/hash.go`) one shared fixture table.

### 6. Style-token module is a doc, not code — *Strong, hottest files, live bug*

Seven styleable widgets (~8.1k lines) each re-derive the flag + token block from `background-widget-styles.md` by copy-paste: 83 style ternaries (Todo 23, Notes 20, Calendar 13, UserCard 10, Timers 10, Media 4, ImageConverter 3), ~50 raw `#ffffff` literals. Drift already happened: the blur-style control wash role sits at `#ffffff@0.14` (Calendar), `@0.16` (Media), `@0.18` (UserCard). `ImageConverterWidget.qml:27` derives `isGlass: !isMaterial && !isBlur`, violating the doc's fail-loudly rule — a typo'd style string silently renders glass.

**Check:** `grep -rcE 'root\.(isMaterial|isBlur|isGlass) \?' quickshell/Modules/Background/BackgroundWidgets/Misc/*.qml` and `sed -n '27p' quickshell/Modules/Background/BackgroundWidgets/Misc/ImageConverterWidget.qml`.

**Revisit:** A `WidgetStyleTokens` singleton (input: style string) resolving flags + backdrop picker + semantic tokens; widgets bind `tokens: WidgetStyleTokens.resolve(style)`. Smallest first step: flags + backdrop picker + shared core tokens (`onSurface`, `cardBorderWidth`, card fills) before per-widget roles. Bundles with the widget-side scale double reads in Defer (same files).

### 7. Hub navigation string ids — *Strong, biggest AI-navigability win*

Three registries correlate by positional integer: chapter model ↔ component registry (`// id: N` comments) ↔ search registry (59 literal `subPageIdx:`). Inserting a page silently rebinds every later id.

**Check:** `grep -c "subPageIdx:" quickshell/Modules/Hub/HubSearchRegistry.qml` (→ 59) and `grep -n "Index-correlated\|subpage .* of Chapter" quickshell/Modules/Hub/*.qml`.

**Revisit:** Stable string ids (`"style/wallpaper"`, `"bar/clock"`) resolved through one registry (`PageCompRegistry.qml` + `HubChapters.qml` + `HubSearchRegistry.qml` merge or share the symbol); `MatusOverlays.toggleWidgetSettings(int)` gains a string path.

## Worth exploring — bounded payoff, do when convenient

### 8. Shared scan-progress base for Network/Bluetooth details — *Strong, contained*

The 4-state scan machine (700 ms reveal delay, 7 s cap, `manualScan` flag, reset, `openLifecycle` warm-revive, status/error maps) is copy-pasted between `NetworkDetail.qml` and `BluetoothDetail.qml` — 13 pattern matches each, identical handler bodies, only service names changed. Only testable with live radios; the Audio details already model the right thin-wrapper discipline.

**Check:** `grep -c "progressShowDelay\|progressHideTimer\|manualScan" quickshell/Modules/Bar/Sidebar/Dialogs/Details/NetworkDetail.qml quickshell/Modules/Bar/Sidebar/Dialogs/Details/BluetoothDetail.qml`.

**Revisit:** A `ScanningDeviceDetail` base parameterized by `scanActive/startScan()/stopScan()/offState`; the two details shrink to device list + credential flows (~150 lines each) and the timer machine becomes assertable with a fake `scanActive` toggle.

### 9. Launcher command registry owns its machinery — *Strong*

`LauncherCommands` is a data array; the registry behaviour is re-implemented across `LauncherContent`: 18 duck-typed `activeItem.*` capability probes, loader list literals duplicated at `cancelAllPending`/`notifyClosed`, a third iteration in `cycleMode`, and mode-string coupling in `Launcher.qml:37`. Worst failure is silent: a registered command without a hand-added loader renders the app view with the command's placeholder, no error.

**Check:** `grep -c "activeItem" quickshell/Modules/Drawers/Launcher/LauncherContent.qml` (→ 18) and the duplicated `[appLoader, …]` literals (~L57, ~L136).

**Revisit:** Registry gains `viewFor(name)` owning the Component→loader mapping; `LauncherContent` derives loaders, mode list and cancel fan-out by iteration; views share one small contract replacing capability probes. "Every `.view` command has a loader" becomes an executable invariant.

### 10. Declarative overlay list — *Worth exploring, after #2*

`ShellOverlays.qml` repeats the identical Loader block 7+ times; five popout wrappers differ only in log tag; `MatusOverlays` declares ~22 bespoke toggle signals that funnel into `requestOverlay` anyway. Sequenced behind #2 because the lifecycle controller changes the same hosts.

**Check:** `grep -c "notifyLoaded" quickshell/Modules/UnifiedShell/ShellOverlays.qml` (→ 7) and `grep -c "signal toggle" quickshell/Core/MatusOverlays.qml` (→ 14+).

**Revisit:** Descriptor list (`key`, `component`, `warm`) iterated by an Instantiator in `ShellOverlays.qml`; generic `toggleOverlay(key, …)` replaces the signal bus; wrappers shrink to pure content.

### 11. Null-safe orientation source — *Worth exploring, file-by-file migration*

`BarGeometry` is the declared single geometry source, yet ~20 files re-derive orientation from `MatusConfig.bar.position` with a hand-copied null-bar fallback; 52 files hold `property var bar` (the whole BarContent surface leaks through the seam).

**Check:** `grep -rn 'position === "left" || ' quickshell --include="*.qml" | wc -l` (→ 20) and `grep -rln "property var bar" quickshell --include="*.qml" | wc -l` (→ 52).

**Revisit:** Null-safe static path on `BarGeometry` (`orientationFor(position)`-style, or a per-screen shell-context singleton); consumers receive orientation/edge numbers instead of the BarContent root. Migrate file by file — the copied fallbacks are the drift-bug class this kills.

### 12. Config defaults declared once — *Worth exploring, rides the BackgroundWidgetEntry seam*

Every adapter default is restated at consumers: 178 `||` fallback sites (34 in `BackgroundWidgets.qml` pre-BackgroundWidgetEntry, fewer now); changing an adapter default leaves copied literals silently disagreeing. `anyWidgetEnabled` hand-enumerates all 19 widget enable flags in one OR-chain — the widget registry exists in config nodes, that OR-chain, and the host's entry list.

**Check:** `grep -rn "MatusConfig\.\w+\.[\w.]*\s*(|||??)" quickshell --include="*.qml" | wc -l` (→ ~178; worst: `LyricsSettings.qml` 11, `LyricsWidget.qml:8-15` 7).

**Revisit:** Normalize/verify once on load in `MatusConfig`'s adapter (`onLoaded`) or a typed accessor layer, so consumers read config bare; `anyWidgetEnabled` becomes a loop over the host's entry list.

### 13. NotificationView: delete the hand mirror, lift the grouping — *Worth exploring*

`NotificationView._notifModel` hand-mirrors the capped service list via a 5-site diff-apply state machine (open-time sync, onAdded concat, onRemoved splice, onChanged clear, clear-button reset) — the drift class behind the #295 fixes. A pure ~40-line `groupByApp` transform lives inside the `NotificationTab` visual component; card actions route the panel close through the service singleton (`closeListRequested`, one consumer) where the view is both sender and receiver.

**Check:** `grep -n "_syncModel\|onNotificationAdded\|onNotificationRemoved\|onNotificationsChanged" quickshell/Modules/Notifications/NotificationView.qml` (→ 5 mirror sites).

**Revisit:** Service exposes derived `activeNotifications` + pure `groupByApp(list)`; view binds and emits `closeRequested` directly. The mirror disappears; grouping becomes assertable without instantiating the view.

### 14. Null-safe Mpris facade — *Worth exploring*

`MatusMprisService` owns player resolution and position re-notify but exposes the raw nullable `MprisPlayer`; media UIs carry 12+ `player ? … : fallback` guards, re-derive `canSeek && positionSupported`, and seek clamping already diverged (lyrics service clamps at 99%, media sliders don't).

**Check:** `grep -c "player ? " quickshell/Modules/Bar/Popout/MediaPlayer/MediaPlayerContent.qml quickshell/Modules/Bar/Popout/Dashboard/Music/MusicControlsDeck.qml` (→ 8 + 4).

**Revisit:** Facade on the existing service (`positionStr/durationStr/seek(pos)/canSeek/safe accessors`, clamp in the seam); UIs bind without guards.

## Defer or avoid

- **Silhouette duck-typed overlay contract** — *defer, do last.* `BarPopoutBackground`/`SidebarBackground` read ~20 duck-typed members off the active overlay (`_popout`/`_overlay`). Real, but the big visually-risky slice; declaring that contract only pays once #1/#2/#10 have settled the overlay hosts.
- **Frame-fill generalization** — *avoid until a third filler appears.* `ShellBackgrounds.qml` `leftThickness`/`rightThickness` hardcode the sidebar band branch next to the hugging-bar blend — two real adapters for "fill a frame edge". Rule of three not met; generalize into the feeder contract (`frameFill` member) only if a third filler shows up.
- **Popup countdown pause invariant** — *defer, bundle with #4.* "When must the auto-dismiss countdown not run" is encoded at 7 sites across `Notifications.qml` / `NotificationPopupCard.qml` / `IslandNotificationPopup.qml` with two overlapping mechanisms (service-wide `setPopupsPaused` vs per-card `NotifData.pauseTimer`), including a card duck-typing into its host list. Touch the same files as the swipe-dismiss module — do them together.
- **Widget-side scale double reads** — *defer, bundle with #6.* Each styleable widget re-reads its config node's `scale ?? 1.0` + `globalScale` (e.g. `TodoWidget.qml:37`) duplicating the wrapper's `settledScale` math; WeatherCard reads `cfg:` wholesale — a third idiom. Same files as the style-token module.
- **DrawerMotion latch state machine** — *defer, smallest payoff.* Reveal/latch/slide-geometry split across `DrawersContent.qml`, `DrawerMotion.qml`, `Launcher.qml` with 8 duck-typed `launcherLoader.item.*` reaches, caller-ordered `latchMotion()`, and mirror properties the convention file bans. Real, but nothing has churned there recently; revisit when drawer feature work touches those files.
- **QuickToggleEditController signature collapse** — *not worth doing.* `previewReorderAt(…)` accepts two call signatures (object-or-positional metrics) to serve two callers, but the module is the area's model deep module (transactional begin/preview/commit/cancel, logic in testable `.js` siblings) and passes the deletion test as-is. Collapse to the object form only if a third caller appears.
