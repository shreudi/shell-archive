# DMS Lifecycle Migration — Results

Phase 6 report skeleton (plan §6.5), filled incrementally as phases land.

## Baseline (Phase 0)

Captured 2026-06, branch `revamp/lifecycleImprovement`, pre-Phase-1 tree.

| Capture point (plan §7.2) | RSS (KB) | Notes |
|---|---|---|
| (a) boot settle | 1,038,452 | `qs` pid, ~57 min uptime, live session with the user's normal workload — NOT a controlled cold boot; the Phase 6 comparison must re-capture (a) the same way |
| (b) after opening+closing every warm panel once | TODO(user) | |
| (c) after lock/unlock | TODO(user) | |
| (d) after sleep/wake | TODO(user) | if available |

Method: `pid=$(pgrep -f 'qs -p' | head -1); ps -o pid,rss,vsz,etime -p "$pid"` — same wallpaper, same monitor count for all future captures.

## DMS re-verification (Phase 0 scout)

All four §3 references CONFIRMED on `master` (fresh fetch). Drift found and amended into §3:

- `DgopService`: `releaseUnusedData()` now at L171, polling timer at L690–696, power-saver 6s/60s interval variants.
- `WeatherService`: timer at L1046–1055, 15-min+jitter interval (not 3s/30s adaptive), `addRef()` fetches on first consumer.
- `Ref.qml` confirmed; carries a `_held` idempotency guard — ported into `MatusServiceRef` as `held`.

## Phase deviations (plan amendments)

- **Weather gating skipped (Phase 1 step 3):** `MatusWeatherService` has no QML timer — fetching is daemon-driven (`get_weather` request + daemon-side 30-min poller). Nothing QML-side to gate; DMS refcounts weather only because their QML owns the fetch timer. Unanchoring the service would additionally starve NightLight `autoSchedule` of real sunrise/sunset in configs with no weather widgets. Stays anchored; revisit under Phase 5d. **MatusStartService therefore shrinks by one (night light), not two.**
- **NightLight zero-consumer semantics:** the 60s `scheduleTimer` is the schedule-transition applier (day↔night → `applySettings()` → daemon push), not a passive refresh loop. Gating adds a `retain()` catch-up (`applySettings()` on the 0→1 transition when enabled) so opening any consumer instantly re-syncs a missed transition. Accepted semantics (plan Phase 1 step 2): with zero consumers the schedule pauses; the default bar config holds a standing ref via the CC-toggle widget, preserving today's behavior exactly. Edge case: a config with the CC-toggle widget removed also loses boot-time state re-assertion until a consumer opens (re-sync on daemon reconnect and consumer open cover it).

## Phase 2 — divergence report (phase skipped, no code changes)

The mandated consumer/timer sweep (two scout subagents, full consumer tables with
load-lifetime classification preserved in the scout artifacts) plus direct reads
of all six service files found **no gate targets**: no ungated polling timers, no
growing history buffers. The §4.3 classifications predate the SystemMonitor
revamp (which also orphaned `MatusNetworkUsageService`). Per-service evidence:

| Service | §4.3 claim | Verified reality |
|---|---|---|
| `MatusGpuService` | GATE (highest value): pre-warmed detection + history buffers | No Timers, no Processes, no growing buffers. Passive receiver of daemon `metrics` broadcasts; `gpuList` wholesale-replaced. "History buffers" do not exist QML-side anywhere (rg across SystemMonitor files). Pre-warm = `MatusStartService` anchor only; standing consumer = bar SystemMonitor widget |
| `MatusSystemService` | GATE: metrics for SystemMonitor | Not metrics — identity (username/uptime/distro). Two one-shot blocking FileViews at construction + event-driven `SystemClock.Minutes`. Consumers: OsIcon bar widget, CC UserSection, Hub, Lockscreen |
| `MatusFaceService` | GATE: SystemMonitor surfaces | User avatar; zero SystemMonitor ties. No timers, one on-demand `cp` Process, scalar URL |
| `MatusMprisService` | GATE: 1500ms timer | Position polling, already `running: Playing` (0.67 Hz during playback only). Position readers (MediaPlayerContent, MusicControlsDeck) are warm-loader content — retained ~5 min after close, so panel gating would engage rarely and save ~one DBus position read/1.5s |
| `MatusBluetoothService` | GATE: 6 discovery/reconnect timers | All 6 timers (`pairVerify` 250ms, `pairConnectRetry`, `bondHoldVerify` 5s, `operationTimeout` 20s/60s, `statusClearTimer` 3s, `discoveryPendingFallback` 2s) are operation-scoped one-shots in the pair/connect state machine. Discovery is a DBus latch, already scoped by `startDiscovery`/`stopDiscovery` from the CC Bluetooth detail |
| `MatusNetworkService` | GATE: 30s/3s scan + 150ms | No scan polling — NM reactive (`scannerEnabled`). 150ms = `wifiListModel` rebuild debounce (plan predicted: leave); 3s/30s = one-shot status-clear + connect-timeout backstops |
| `MatusCavaService` | check consumer gating | Already fully refcounted (daemon `cava_retain`/`cava_release` + QML mirror in AudioVisualiser, IslandMedia, VinylDisc, BackgroundVisualiser). 200ms timer = config debounce only |
| `MatusMatugenService` | VERIFY 5000ms timer | `previewHoldTimer` — one-shot gotcha §20 backstop, armed only during wallpaper apply |

Also verified: `MatusResourceService` (not in §4.3) is a passive broadcast receiver that
already adapts the daemon interval (`set_metrics_interval` 1000↔2000 ms on popout open/close).

**Where the real idle cost lives:** the daemon's unconditional 2s metrics ticker
(`backend/internal/metrics/collector.go` defaults `n = 2s`) sampling GPU/CPU/disk and
broadcasting to every client regardless of consumers. QML-side parse-once dispatch is
trivial. The fix is daemon-side subscription/idle-interval — **Phase 5d**, which needs
no protocol change (`set_metrics_interval` already exists; an idle/locked slow interval
is a policy addition). Unanchoring Gpu/System/Face was also rejected: OsIcon and the
bar SystemMonitor widget are standing boot-loaded consumers (zero gain in default
columns), and the AGENTS.md documents the eager reads deliberately hiding CC's
first-open stall.

## Phase 3 — lifecycle policy centralization (executed)

Landed on top of the Phase 2 skip, one commit. Changes:

- **`MatusOverlays` gains the lifecycle registry** (§5.3): `registry`/`lastUsed`/`evictionInterval` (300000 default) + `registerOverlay`/`unregisterOverlay`/`touchOverlay`/`requestOverlay`/`flushOverlay`/`flushWarmOverlays`/`evictStaleOverlays`, a 60s shared eviction timer (zero-cost while `warmCount == 0`), and the macro-transition flush policy moved from `ShellOverlays` (sleep / lock / screen-off / `flushOverlays` signal with `gc()`; bar-position close+flush without gc). First Core→Services import (`qs.Services` for `MatusIdleService`); no construction cycle (MatusIdleService never references MatusOverlays). DMS `PopoutService` policy re-verified by scout — only their flush-on-lock/monitors-off shape is copied; rewarm stays a non-goal.
- **`ShellOverlays`** lost `flushWarmLoaders()` and its three flush Connections; all toggle handlers dispatch through `MatusOverlays.requestOverlay(key, method, args)` (tray keeps its pending-args `toggleWithArgs` + explicit `touchOverlay`). All 10 loaders self-register in `Component.onCompleted`.
- **`MatusDestroyableLoader` untouched** — its per-loader inactivity timers shadow-run beside the registry eviction (both flush paths idempotent); deleted in Phase 4.

**User-directed deviation (confirmed in review):** `mediaPlayer`, `dashboard` and `powerProfile` are registered with `warm: false` — only `controlCenter` + `notificationPanel` are macro-flushed and registry-evicted (mirrors DMS's selective 3-popout lock-flush). Those three keep today's 5-min wrapper-timer eviction until Phase 4 deletes the wrapper — **at which point they must either register warm or accept permanently-warm behavior; decide at Phase 4 start.**

**Runtime catch:** the first hot reload crashed the live shell (`ReferenceError: root is not defined` — moved Connections referenced `root` but the Singleton had no id). Fixed by adding `id: root`; all gates re-run green. Daemon log had captured the old session's termination; user relaunched the shell.

## Post-Phase-3 retention hardening (user-directed, DMS-evidenced)

Scout verification of DMS master settled what DMS actually retains: **OSD windows are
PERSISTENT** (one PanelWindow per screen × type, lazy-inited after boot, visibility-
toggled — matushell already matches), **toasts are per-event windows** (createObject +
queued destroy + zombie sweeper), and the **notification center is WARM** (lock-flush +
1.5s rewarm — stickier than matushell). Decisions taken against that evidence:

- **Notification panel → destroy-on-close** (user choice, against DMS's warm):
  `notificationPanelLoader` lost `retainOnClose`; registry entry non-warm. Only
  `controlCenter` remains a warm/registry-evicted entry.
- **OSD stays lazy-init-then-persist** (user confirmed recommendation) — per-event
  destroy would recreate the OSD Wayland surface on every volume/brightness keypress
  (performance.md §8).
- **Toast host unchanged** — per-event toast windows remain plan §5c (default skip);
  invariant 5.5.1 (boot preload) intact.
- **AreaPicker fully destroy-on-close** (user direction): all three hosts
  (ScreenSnip/ScreenRecorder/ColorPicker) now reset `initialized = false` on every
  normal close path (fade completion + closeInstant), not just sleep/lock/screen-off;
  `SnipThumbnail` is wrapped in a destroy-on-close loader and emits `closeFinished`
  when its hide animation completes. Overlay windows now exist only during an active
  session; each new snip/pick/record re-inits (accepted surface-creation latency).
- AreaPicker hosts stay in `shell.qml` (user reverted the centralization idea).

**Phase 4 note:** with the notification panel now destroy-on-close, plan §4 Phase 4
step 5's "5 warm panels" group is CC + MediaPlayer + Dashboard + PowerProfile only —
and the wrapper-death warmth decision for media/dashboard/powerProfile (registered
`warm: false` since Phase 3) is still open: register them warm at Phase 4 or accept
permanently-warm stock loaders.

## Phase 4 — Native Loader Migration & Wrapper Deletion (executed)

Landed across all 6 host files + deleted `MatusDestroyableLoader.qml`. Changes:

- **Wrapper deleted:** `quickshell/Components/Overlays/MatusDestroyableLoader.qml` completely removed from tree (`rg -l MatusDestroyableLoader quickshell/` is empty).
- **Registry dispatch (`MatusOverlays`):** `requestOverlay(key, method, args)` handles cold asynchronous loads by capturing `pendingMethod` / `pendingArgs` and setting `active = true`, dispatched via `notifyLoaded(key)` on `onLoaded`. Once warm/instantiated, subsequent requests invoke the target item method immediately with 0ms delay.
- **Warm overlays (`controlCenter`, `mediaPlayer`, `dashboard`, `powerProfile`):** Registered as `warm: true` in `MatusOverlays`. Kept warm in RAM for instant re-opening; evicted on idle >5m by the shared 60s eviction timer, or immediately on macro transitions (`sleep`, `lock`, `screenIsOff`, `bar.positionChanged`).
- **Destroy-on-close overlays (`notificationPanel`, `systemMonitor`, `activeWindow`, `systemTray`, `powerMenu`, `hub`):** Plain asynchronous `Loader`s that reset `active = false` on `closeFinished`.
- **Launcher (`DrawersContent`):** Native `Loader` with asynchronous pending-method dispatch (`toggle` / `toggleCommand`), kept warm while active, flushed on `sleepRequested` / `lockRequested` / `screenIsOff`.
- **Sub-panel loaders (`DashboardContent`):** 4 tab loaders converted to native `Loader`s, activated on tab selection (`views[index].active = true`), destroyed transitively when Dashboard closes/flushes.
- **Detail host (`MatusDetailHost`):** Internal loader converted to native `Loader`, driven by `active: root.warm` + 5-min inactivity timer.
- **OSD (`Osd.qml`):** Converted to native `Loader`, preserving lazy-init-then-persist semantics (performance.md §8).
- **Polkit & ScreenSnip (`PolkitDialog.qml`, `ScreenSnip.qml`):** Converted to native `Loader`, destroyed on window hide / `closeFinished`.

## Phase 5b — `ListView.reuseItems` Optimization (executed)

- Enabled `reuseItems: true` on `LauncherList` (`AppView`, `ClipboardView`, `EmojiView`, `CalculatorView`) and `NetworkDetail` (`networksList`).
- Pre-existing verified `reuseItems: true`: `WallpaperView` carousel, `LyricsView`, `WallpaperPicker` grid.
- Skipped per plan §5b: `NotificationPanel` (`add`/`remove` transitions), `Notifications` toast deck (`displaced` / gesture drag), `LockPasswordField` (`delayRemove`), `MaterialWorkspaces` (fixed 10-item static strip).

## Phase 6 — Documentation, Skills & Architecture Sync (executed)

- Full documentation and skills sweep completed:
  - `AGENTS.md`: Updated Lazy loading & Service startup sections; removed `MatusDestroyableLoader` and updated component list.
  - `.agents/docs/constraints/`: Updated `performance.md` (§8, §12, §13) and `gotchas.md` (§12, §13, §26).
  - `.agents/docs/architecture/` & `.agents/docs/ui/`: Updated `unified-shell.md`, `bar-popouts.md`, `drawers.md`, `settings-hub.md`, `startup-and-boot.md`, `system-services.md`, `components.md`, `SKILL.md`.
  - `.agents/docs/plans/master-plan.md`: Added DMS Lifecycle Migration to completed milestones.

## Timer inventory (before → after)

| Service | Before | After |
|---|---|---|
| `MatusNightLightService` 60s `scheduleTimer` | `running: nightLightEnabled && available` | `running: retainedCount > 0 && nightLightEnabled && available` |
| *(Phase 2: no rows — no gate targets existed)* | | |

## Open follow-ups

- **Phase 5d upgraded recommendation:** daemon-side idle interval via existing `set_metrics_interval` (no new protocol actions needed) is the only remaining lever on the metrics idle cost the plan originally attributed to QML services.
- **Phase 5a (optional):** media bar widget auto-hide on `activePlayer !== null`.
