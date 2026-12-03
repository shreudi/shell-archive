<!--
Agent Navigation Card:
- Domain: Deferred architecture-deepening candidates from the 2026-12-04 architecture review (complements architecture-deepening.md)
- Key Symbols: MatusWallpaperService, BackgroundWidgetEntry, WidgetStyleTokens, MatusSwipeDismiss, MatusConfig.services.clock, LauncherCommands, ScanningDeviceDetail, MatusMprisService, NotificationView
- Related Docs: .agents/docs/plans/architecture-deepening.md, .agents/docs/architecture/background-widgets.md, .agents/docs/architecture/background-widget-styles.md, .agents/docs/architecture/system-services.md, .agents/docs/backend/skwd-integration.md
- Relevant Skills: codebase-design, code-structure, improve-codebase-architecture
-->

# Deferred Architecture Deepening Candidates — 2026-12-04 review

From the 2026-12-04 review (report: `/tmp/architecture-review-20261204-022711.html`, three parallel explorers over Sidebar/Notifications, Drawers/BackgroundWidgets, Config/Services/Wallpaper). Areas already covered by [architecture-deepening.md](architecture-deepening.md) were excluded — all five of its candidates re-verified as still pending.

One candidate landed from this review already: **BackgroundWidgetEntry** (commit `0fc0af70`) — the 24 copy-pasted wrapper→config adapters in `BackgroundWidgets.qml` are now one adapter component owning position/scale/mode persistence, defaults and logging (host −287 lines; landed check: `grep -c "onPositionCommitted" quickshell/Modules/Background/BackgroundWidgets/BackgroundWidgets.qml` → 2, was 24).

The eight below are **planned, not done** — each with a current-state check (run the greps before acting; if they come back empty, the work may already be done) and a revisit path.

## 1. Walld session state machine extraction — *Strong, hottest area*

`MatusWallpaperService` (1371 lines) fuses policy (config, battery, session lock, eco, preview) with the walld transport FSM: 7 interlocked flags mutated at ~30 sites, driven by a 12-branch raw `messageReceived` if-chain, with the "surface never unmaps over a dead walld / re-assert pause on every apply" invariant enforced only by hand-placed `syncWalldPause` (5 sites) / `syncWalldBattery` (6) / `syncWalldUnload` (8) calls. Zero tests on the QML side; 9 of the last 15 commits touch this area.

**Check:** `wc -l quickshell/Services/MatusWallpaperService.qml` (→ 1371) and `grep -c "walldConnected\|RenderReady\|ApplyPending\|Degraded\|Unloaded\|AppliedPath" quickshell/Services/MatusWallpaperService.qml` (→ 42); 12-branch chain at ~L1136-1367.

**Revisit:** One `WalldSession` module (internal singleton beside the service) exposing `apply/setPaused/setUnloaded/rendering/degraded`; owns the 7 flags, converts raw `skwd_*` replies into typed signals, holds the re-assert invariants in one place. First slice: adopt the proven `MatusDaemonService` typed-signal seam for `skwd_*` (same regression exists in `MatusMatugenService` and snip/color events). Also give the `cleanPath` QML↔Go mirror (`MatusWallpaperService.qml:1012-1026` ↔ `backend/internal/matugen/hash.go`) one shared fixture table.

## 2. Style-token module is a doc, not code — *Strong*

Seven styleable widgets (~8.1k lines) each re-derive the flag + token block from `background-widget-styles.md` by copy-paste: 83 style ternaries (Todo 23, Notes 20, Calendar 13, UserCard 10, Timers 10, Media 4, ImageConverter 3), ~50 raw `#ffffff` literals. Drift already happened: the blur-style control wash role sits at `#ffffff@0.14` (Calendar), `@0.16` (Media), `@0.18` (UserCard). `ImageConverterWidget.qml:27` derives `isGlass: !isMaterial && !isBlur`, violating the doc's fail-loudly rule — a typo'd style string silently renders glass.

**Check:** `grep -rcE 'root\.(isMaterial|isBlur|isGlass) \?' quickshell/Modules/Background/BackgroundWidgets/Misc/*.qml` and `sed -n '27p' quickshell/Modules/Background/BackgroundWidgets/Misc/ImageConverterWidget.qml`.

**Revisit:** A `WidgetStyleTokens` singleton (input: style string) resolving flags + backdrop picker + semantic tokens; widgets bind `tokens: WidgetStyleTokens.resolve(style)`. Smallest first step: flags + backdrop picker + shared core tokens (`onSurface`, `cardBorderWidth`, card fills) before per-widget roles; token resolution is then a pure table-testable function.

## 3. Swipe-to-dismiss gesture module — *Strong*

The DragHandler + threshold (`width * 0.35`) + snapback + exit-anim quartet exists three times (`NotificationPopupCard.qml`, `NotificationGroupedCard.qml` group-level and item-level). Drifted: PopupCard has `_snapping`/`_removing` guards and pauses the countdown on exit; the two GroupedCard copies have neither and reset swipe state by hand in `onGroupDataChanged`. A #295-class gesture fix must land three times.

**Check:** `grep -rn "0.35" quickshell/Modules/Notifications --include="*.qml"` (→ 3 copies).

**Revisit:** One `MatusSwipeDismiss` delegate (module Components dir) owning the machine, emitting `dismissRequested(left)`; cards supply exit direction/target and their own policy. Commit decision becomes assertable without dragging cards in a live session.

## 4. Clock-format semantics derived at the adapter — *Strong, smallest diff*

The config adapter owns the format string and its 3 presets, but 8 clock surfaces re-derive 12-hour semantics from the raw string: `format.toLowerCase().indexOf("ap")` verbatim in 5 files, `indexOf("AP")` in 3, `h % 12 || 12` meridian math duplicated. The repo's own natural experiment: deepening at the seam (#265 temperature) touched 3 files; centralizing without depth (#266 clock) touched 13.

**Check:** `grep -rln 'toLowerCase().indexOf("ap")' quickshell --include="*.qml" | wc -l` (→ 5).

**Revisit:** Add `is12Hour` / `meridiemUppercase` / `formatTime(date)` to the `services.clock` adapter object in `MatusConfig.qml` (validation handler already lives there, ~L923-931); consumers drop their copies. Preset → derived-semantics table becomes unit-testable.

## 5. Launcher command registry owns its machinery — *Strong*

`LauncherCommands` is a data array; the registry behaviour is re-implemented across `LauncherContent`: 18 duck-typed `activeItem.*` capability probes, loader list literals duplicated at `cancelAllPending`/`notifyClosed`, a third iteration in `cycleMode`, and mode-string coupling in `Launcher.qml:37`. Worst failure is silent: a registered command without a hand-added loader renders the app view with the command's placeholder, no error.

**Check:** `grep -c "activeItem" quickshell/Modules/Drawers/Launcher/LauncherContent.qml` (→ 18) and the duplicated `[appLoader, …]` literals (~L57, ~L136).

**Revisit:** Registry gains `viewFor(name)` owning the Component→loader mapping; `LauncherContent` derives loaders, mode list and cancel fan-out by iteration; views share one small contract replacing capability probes. "Every `.view` command has a loader" becomes an executable invariant.

## 6. Shared scan-progress base for Network/Bluetooth details — *Strong*

The 4-state scan machine (700 ms reveal delay, 7 s cap, `manualScan` flag, reset, `openLifecycle` warm-revive, status/error maps) is copy-pasted between `NetworkDetail.qml` and `BluetoothDetail.qml` — 13 pattern matches each, identical handler bodies, only service names changed. Only testable with live radios; the Audio details already model the right thin-wrapper discipline.

**Check:** `grep -c "progressShowDelay\|progressHideTimer\|manualScan" quickshell/Modules/Bar/Sidebar/Dialogs/Details/NetworkDetail.qml quickshell/Modules/Bar/Sidebar/Dialogs/Details/BluetoothDetail.qml`.

**Revisit:** A `ScanningDeviceDetail` base parameterized by `scanActive/startScan()/stopScan()/offState`; the two details shrink to device list + credential flows (~150 lines each) and the timer machine becomes assertable with a fake `scanActive` toggle.

## 7. Null-safe Mpris facade — *Worth exploring*

`MatusMprisService` owns player resolution and position re-notify but exposes the raw nullable `MprisPlayer`; media UIs carry 12+ `player ? … : fallback` guards, re-derive `canSeek && positionSupported`, and seek clamping already diverged (lyrics service clamps at 99%, media sliders don't).

**Check:** `grep -c "player ? " quickshell/Modules/Bar/Popout/MediaPlayer/MediaPlayerContent.qml quickshell/Modules/Bar/Popout/Dashboard/Music/MusicControlsDeck.qml` (→ 8 + 4).

**Revisit:** Facade on the existing service (`positionStr/durationStr/seek(pos)/canSeek/safe accessors`, clamp in the seam); UIs bind without guards.

## 8. NotificationView: delete the hand mirror, lift the grouping — *Worth exploring*

`NotificationView._notifModel` hand-mirrors the capped service list via a 5-site diff-apply state machine (open-time sync, onAdded concat, onRemoved splice, onChanged clear, clear-button reset) — the drift class behind the #295 fixes. A pure ~40-line `groupByApp` transform lives inside the `NotificationTab` visual component; card actions route the panel close through the service singleton (`closeListRequested`, one consumer) where the view is both sender and receiver.

**Check:** `grep -n "_syncModel\|onNotificationAdded\|onNotificationRemoved\|onNotificationsChanged" quickshell/Modules/Notifications/NotificationView.qml` (→ 5 mirror sites).

**Revisit:** Service exposes derived `activeNotifications` + pure `groupByApp(list)`; view binds and emits `closeRequested` directly. The mirror disappears; grouping becomes assertable without instantiating the view.

## Also known (lower priority)

- **Popup countdown pause invariant:** "when must the auto-dismiss countdown not run" is encoded at 7 sites across `Notifications.qml` / `NotificationPopupCard.qml` / `IslandNotificationPopup.qml` with two overlapping mechanisms (service-wide `setPopupsPaused` vs per-card `NotifData.pauseTimer`), including a card duck-typing into its host list. Deepen: cards report semantic events; the deck host owns one `paused` output.
- **Config defaults declared twice:** every adapter default is restated at consumers — 178 `||` fallback sites (34 in `BackgroundWidgets.qml` alone, pre-`BackgroundWidgetEntry`); changing an adapter default leaves copied literals silently disagreeing. Deepen at the adapter (normalize on load) or a typed accessor layer; rides the same seam as BackgroundWidgetEntry.
- **DrawerMotion latch state machine:** reveal/latch/slide-geometry split across `DrawersContent.qml`, `DrawerMotion.qml`, `Launcher.qml` with 8 duck-typed `launcherLoader.item.*` reaches, caller-ordered `latchMotion()`, and mirror properties the convention file bans. Deepen: DrawerMotion observes a small typed launcher seam (`isOpen`, `geometryHint`) and owns latch + slide snapshot itself.
- **Widget-side scale double reads:** each styleable widget re-reads its config node's `scale ?? 1.0` + `globalScale` (e.g. `TodoWidget.qml:37`) duplicating the wrapper's `settledScale` math — the wrapper-side half was fixed by BackgroundWidgetEntry; the widget-side half should follow (widgets take scale from the wrapper, WeatherCard's `cfg:`-wholesale read is a third idiom to unify).
- **QuickToggleEditController interface widening:** `previewReorderAt(…)` accepts two call signatures (object-or-positional metrics) to serve two callers; collapse to the object form. Module passes the deletion test as-is.
