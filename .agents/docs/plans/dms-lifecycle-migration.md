# DMS-Aligned Service Lifecycle & Native Loader Migration Plan

<!--
Agent Navigation Card:
- Domain: RAM/CPU lifecycle alignment with DankMaterialShell — refcount-gated services + native Quickshell LazyLoader/Loader replacing MatusDestroyableLoader
- Status: IN PROGRESS — Phase 0 + 1 + 3 + 4 executed, Phase 2 skipped (no gate targets, evidence below) on branch `revamp/lifecycleImprovement`; live results in `dms-lifecycle-migration-results.md`
- Primary References: AvengeMedia/DankMaterialShell (opensrc clone, see §3), DankMaterialShell scout reports (2026-10)
- Related Docs: .agents/docs/constraints/performance.md, .agents/docs/constraints/gotchas.md, .agents/docs/architecture/unified-shell.md, .agents/docs/architecture/system-services.md, .agents/docs/plans/master-plan.md
- Relevant Skills: code-structure, refactor-readability, code-review, backend-dev (optional Phase 5d), docs-writer (Phase 6)
-->

## 1. Operating Directives for Implementing Agents

> ⚠️ **THIS PLAN IS A SNAPSHOT, NOT A SPECIFICATION. DO NOT TRUST IT BLINDLY.**
>
> It was written against the tree as of 2026-10 and against scout reports of the DMS
> repo at `master`. Both drift. Before executing **any** task from this plan:
>
> 1. **Re-verify Matushell state.** Re-grep every file this plan names. Line numbers,
>    loader counts, and service lists in §4 were true on the day of writing and are
>    expected to rot. If reality diverges from this plan, **stop and report the
>    divergence** — do not improvise a silent redesign.
> 2. **Re-verify DMS state.** Always refetch before using (AGENTS.md rule):
>    ```bash
>    rm -rf ~/.opensrc/repos/DankMaterialShell
>    npx opensrc fetch https://github.com/AvengeMedia/DankMaterialShell
>    ```
>    Then re-read the specific DMS files cited in the phase before porting anything.
>    DMS's `master` moves daily; a pattern may have changed since this plan.
> 3. **Read DMS through a subagent.** Project rule: never grep/read massive external
>    repo files in the main context — delegate exploration, request exact quotes back.
> 4. **Read the constraint docs first, every session.** `.agents/docs/constraints/performance.md`
>    and `.agents/docs/constraints/gotchas.md` are mandatory. Several gotchas are
>    load-bearing for this migration (§13 LazyLoader force-complete, §11 activePopups
>    leak, §24 double-retain leak, §26 warm-loader construction state, §8 lazy-init-
>    then-persist OSD, §28 notification image grabber). If a phase below conflicts
>    with a gotcha doc, **the gotcha doc wins** and the plan must be amended.
> 5. **Load the relevant skill** (`.agents/skills/<name>/SKILL.md`) before writing code:
>    `code-structure` for Phases 1/3, `refactor-readability` for all code phases,
>    `code-review` after each phase, `docs-writer` in Phase 6.
> 6. **Ponytail.** Shortest working diff. No speculative abstractions. If a phase
>    turns out to be unnecessary once you inspect the code, skip it and say so.
> 7. **Validation at every phase.** `make qml-fmt && make qml-lint` after every batch;
>    `make test` before declaring a phase done. Commit after each phase so any phase
>    can be reverted independently.
> 8. **NEVER run `scripts/dev/test-shortcuts.sh` (or any script under `scripts/dev/`)
>    yourself.** Manual smoke testing is the user's job — hand them the checklist
>    from §7.3 and wait.
> 9. **One concern per commit.** Never mix a service-gating change with a loader-swap
>    change; regressions must be bisectable to a single phase.

---

## 2. Goal & Non-Goals

### Goal

Align Matushell's runtime lifecycle with the two patterns that make DMS light at idle,
while keeping Matushell's own (in some respects stronger) eviction guarantees:

| # | Pattern | Matushell today | DMS | Migrate to |
|---|---------|-----------------|-----|------------|
| A | **Refcount-gated data services** — polling timers, child processes, history buffers run only while a consumer holds a ref; history arrays cleared on last release | 20 services force-instantiated by `MatusStartService`, timers/buffers run forever | `Common/Ref.qml` + `addRef`/`removeRef` on ~6 services; adaptive intervals (3s ↔ 30s); `releaseUnusedData()` clears metric history | House-style retain/release (`retain()`/`release()`/`retainedCount`, matching the existing Stopwatch/Timer pattern) driven by a declarative `MatusServiceRef` helper |
| B | **Native loaders + centralized lifecycle policy** — stock `LazyLoader`/`Loader` instances, with warm/flush/evict policy owned by a registry singleton | Custom `MatusDestroyableLoader` wrapper (19 instances, 6 files), per-instance 5-min timers, flush+`gc()` spread across ShellOverlays Connections | Zero wrapper types; stock `LazyLoader { active: false }` per popout registered in `PopoutService` singleton; flush on lock/monitors-off; sequential rewarm of 3 core popouts | Stock `LazyLoader`/`Loader` everywhere; lifecycle policy centralized in `MatusOverlays` (flush scheduler, last-used tracking, one shared eviction timer); delete `MatusDestroyableLoader.qml` |

### Non-Goals

- **No visual/behavioral changes.** Every panel must open, close, deep-link, flush, and
  survive lock/sleep exactly as it does today. This is a lifecycle refactor, not a UX change.
- **No daemon protocol changes by default.** The Go daemon keeps broadcasting metrics to
  all clients; QML-side gating is sufficient for phase 1 (see optional Phase 5d).
- **No pre-warming/rewarming by default.** DMS re-warms 3 popouts after unlock; that
  *re-spends* RAM. Matushell's cold-after-flush is strictly leaner and stays (§6.4).
- **No new user-facing settings** (DMS's `unloadContentOnClose` launcher setting is
  explicitly out of scope unless the user asks).

### Why this ordering (refcount before loaders)

Service gating (Pattern A) is the dominant RAM/CPU win, is fully independent of the
loader swap, and touches none of the lifecycle gotchas. The loader migration (Pattern B)
touches `MatusOverlays`, `ShellOverlays`, and six gotchas — it goes second so its
registry/policy home (Phase 3) exists before any loader moves.

---

## 3. DMS Reference Map (re-read before each phase)

Repo root after fetch: `~/.opensrc/repos/github.com/AvengeMedia/DankMaterialShell/master/`
(QML under `quickshell/`). Line numbers below were true on 2026-10 — **re-grep, don't trust**.

| DMS file | What to study | Used by phase |
|---|---|---|
| `quickshell/Common/Ref.qml` | The declarative refcount QtObject (`service` / `modules` / `active` / `sync()`, auto release on `Component.onDestruction`) | 1 |
| `quickshell/Services/DgopService.qml` (refCount L17–23, `releaseUnusedData` L171, `primeTimer` L684–687, polling timer L690–696 — re-verified 2026-06) | Refcount-gated polling: `refCount`, adaptive `updateInterval` (3s viewed / 30s idle, 6s/60s power-saver variants), `pollingActive`, timer `running:` binding, `releaseUnusedData()` clearing `cpuHistory`/`memoryHistory`/`networkHistory`/`diskHistory`, `primeTimer.stop()` | 1, 2 |
| `quickshell/Services/WeatherService.qml` (refCount L15, addRef/removeRef L506–515, timer L1046–1055 — re-verified 2026-06) | Same pattern on a lighter service: `running: refCount > 0 && weatherEnabled`, 15-min+jitter interval (NOT 3s/30s adaptive), `addRef()` fetches on first consumer | 1 |
| `quickshell/Services/CavaService.qml` (≈L17–26, L35) | Child-process suspension via `running: available && refCount > 0` | 2 |
| `quickshell/Modules/SurfaceWidgets/SurfaceWidgetHost.qml` (≈L1–62, L75–82) | Bar-widget-as-Loader: `active:` gating incl. `MprisController.activePlayer !== null` for media | 5a |
| `quickshell/DMSShell.qml` (≈L432–458, L736–754) | `LazyLoader { active: false }` per popout + self-registration into `PopoutService` via `Component.onCompleted` | 3, 4 |
| `quickshell/Services/PopoutService.qml` (≈L11–66, L71–85, L110–155, L171–187, L226–253) | The registry singleton: popout+loader property pairs, `_scheduleUnload`/`_flushPendingUnloads` (on `sessionLocked` / `monitorsOff`), `_scheduleRewarm` + 1.5s `rewarmTimer`, `unloadX()` per popout, open/close/toggle dispatchers | 3, 4 |
| `quickshell/Widgets/DankPopoutHost.qml` (≈L54, L1757–1764) | `_contentWarm` flag + content `Loader.active: _primeContent || shouldBeVisible || contentWindow.visible || _contentWarm` | 4 |
| `quickshell/Modules/Notifications/Popup/NotificationPopupManager.qml` (≈L78–133) | Per-event toast creation + queued `destroy()` (one per timer tick + zombie sweeper) | 5c (optional) |
| `quickshell/Modals/Settings/SettingsModal.qml` (≈L208–249) | Use-then-unload browser pattern (`Qt.callLater(() => loader.active = false)`) | 4 (reference only) |

---

## 4. Current Matushell State (verified 2026-10 — RE-VERIFY BEFORE USE)

### 4.1 `MatusDestroyableLoader` instances (19 total)

| Host file | Loader id(s) | Mode today |
|---|---|---|
| `quickshell/Modules/UnifiedShell/ShellOverlays.qml` | `controlCenterLoader` (asynchronous), `notificationPanelLoader` (asynchronous), `powerProfileLoader` (asynchronous), `mediaPlayerLoader` (asynchronous), `dashboardLoader` (asynchronous) | warm (`retainOnClose: true`) |
| 〃 | `systemMonitorLoader` (asynchronous), `activeWindowLoader` (asynchronous), `systemTrayLoader` (pending-args queue via `onLoaded`), `powerMenuLoader`, `hubLoader` (asynchronous) | destroy-on-close |
| 〃 | — (`LazyLoader { loading: true }` around `Notifications`) | always-loaded toast host (boot-event catching) |
| `quickshell/Modules/Drawers/DrawersContent.qml` | `launcherLoader` | warm |
| `quickshell/Modules/Bar/Popout/Dashboard/DashboardContent.qml` | 4 tab loaders | warm |
| `quickshell/Components/Overlays/MatusDetailHost.qml` | internal content loader + 5-min `flushTimer` | warm (per detail view) |
| `quickshell/Modules/Osd/Osd.qml` | `osdProgressLoader`, `osdTextLoader` | lazy-init-then-persist (`active: false` until first use, never destroyed — performance.md §8; do **not** regress to destroy-on-close) |
| `quickshell/Modules/Polkit/PolkitDialog.qml` | 1 instance | verify mode at execution time |

### 4.2 Flush & gc triggers today (`ShellOverlays.qml`)

- `MatusOverlays.flushOverlays` signal → `flushWarmLoaders()` + `gc()` (also fired by `MatusSessionService` and `LockIpc`)
- `MatusIdleService.sleepRequested` / `lockRequested` / `screenIsOff` → `flushWarmLoaders()` + `gc()`
- `MatusConfig.bar.positionChanged` → close active overlay + `flushWarmLoaders()` (no gc)

### 4.3 Boot-anchored services (`quickshell/Services/MatusStartService.qml`, 20) and classification

| Service | Class | Rationale (verify each at execution time) |
|---|---|---|
| `MatusDaemonService` | **KEEP** | Socket lifeline; reconnect timer (1500ms) must always run |
| `MatusAudioService` | **KEEP** | OSD reacts to Pipewire via Connections; AGENTS.md boot requirement |
| `MatusIdleService` | **KEEP** | Drives the flush itself (sleep/lock/screen-off). **Never gate.** |
| `MatusSessionService` | **KEEP** | Lock/sleep signals feed `flushOverlays` |
| `MatusLockService` | **KEEP** | Lockscreen must arm instantly |
| `MatusAlarmService`, `MatusTimerService`, `MatusStopwatchService`, `MatusPomodoroService` | **KEEP** | Must run headless with Dashboard closed (AGENTS.md). Already refcounted for frequency (performance.md §13) — do not double-touch |
| `MatusDisplayService` | **KEEP (this plan)** | ddcutil detection chain was anchored specifically to hide a multi-second stall from CC's first open (AGENTS.md). DMS also eagerly anchors BrightnessService in `DMSShell.qml`. Revisit only if measurement proves it matters |
| `MatusWallpaperService` | **KEEP (verify)** | Wallpaper module + Hub both consume; likely cheap once loaded |
| `MatusBatteryService` | **KEEP (verify)** | UPower-native, cheap; bar widget always present → permanent consumer anyway |
| `MatusMatugenService` | **KEEP (Phase 2 verified)** | 5000ms timer is `previewHoldTimer` — one-shot gotcha §20 backstop, armed only during wallpaper apply |
| `MatusNetworkService` | **KEEP (Phase 2 verified — no gate target)** | No scan polling: NM is reactive (`scannerEnabled`). 150ms = `wifiListModel` rebuild debounce (leave); 3s/30s = one-shot status-clear + connect-timeout backstops |
| `MatusBluetoothService` | **KEEP (Phase 2 verified — no gate target)** | All 6 timers are pair/connect state-machine one-shots (self-stopping); discovery is a DBus latch already scoped by `startDiscovery`/`stopDiscovery` from the CC detail |
| `MatusMprisService` | **KEEP (Phase 2 verified)** | 1500ms timer = position polling, already gated `running: Playing` (0.67 Hz only during playback). Position readers (MediaPlayer popout, Dashboard Music) are warm-loader content — panel gating would save ~one DBus read/1.5s and freeze popout seekbars after flush |
| `MatusNightLightService` | **GATED (Phase 1 done)** | 60s `scheduleTimer` is the schedule-transition applier (mode change → `applySettings()` → daemon push), not a passive refresh — `retain()` catch-ups a missed transition via `applySettings()`. Real consumers: CC-toggle bar widget (standing ref), CC QuickActions, Hub NightLightSettings, lockscreen LockQuickTools |
| `MatusWeatherService` | **KEEP (Phase 1 verified — skip)** | No QML timer: fetching is daemon-driven (`get_weather` + daemon-side 30-min poller); nothing QML-side to gate. DMS refcounts weather only because their QML owns the fetch timer. Unanchoring would starve NightLight `autoSchedule` of real sunrise/sunset in widget-less configs. Revisit under Phase 5d |
| `MatusPowerProfileService` | **VERIFY** | Cheap daemon API; bar widget is a standing consumer → low value to gate |
| `MatusFaceService` | **KEEP (Phase 2 verified — no gate target)** | User avatar, not SystemMonitor metrics: no timers, one-shot `~/.face` FileView probe + on-demand `cp`. Eager read deliberately hides a CC-first-open stall (AGENTS.md) |
| `MatusSystemService` | **KEEP (Phase 2 verified — no gate target)** | Identity (username/uptime/distro), not metrics: two one-shot blocking FileViews at construction + event-driven `SystemClock.Minutes`. Standing consumers incl. OsIcon bar widget; eager read hides CC-first-open stall |
| `MatusGpuService` | **KEEP (Phase 2 verified — no gate target)** | No timers, no history buffers (the AGENTS.md "history buffers" claim is stale): passive receiver of daemon broadcasts; `gpuList` wholesale-replaced. Sampling cost is daemon-side (2s ticker) → Phase 5d. Standing consumer: bar SystemMonitor widget |
| `MatusNetworkUsageService` | n/a | Dormant, not anchored — leave |

> Note: cava is **already** refcounted on the Go side (`cava_retain`/`cava_release`,
> see `master-plan.md` §2.1) — QML `MatusCavaService` (200ms timer) should also be
> checked for consumer gating in Phase 2 but the expensive part is already handled.

### 4.4 Scale snapshot (for the Phase 6 report)

361 QML files / ~64k lines; services ≈ 7.6k lines; CC subtree ≈ 9.2k; Dashboard ≈ 9.4k; Hub ≈ 9.4k. DMS for contrast: 923 files / ~210k lines, 0 `gc()` calls, 129 singletons (mostly lazy).

---

## 5. Architecture Decisions (binding unless a gotcha doc says otherwise)

### 5.1 Naming: `retain()`/`release()`, not `addRef()`/`removeRef()`

DMS says addRef/removeRef; Matushell already has `retain()`/`release()`/`retainedCount`
on Stopwatch/Timer (performance.md §13) and on the Go cava subsystem. **House convention
wins**: newly gated services implement the existing trio. `MatusServiceRef` (5.2) calls
those. One convention, one audit trail, zero renaming churn.

### 5.2 `quickshell/Core/MatusServiceRef.qml` — declarative ref, adapted from DMS `Ref.qml`

```qml
// Core/MatusServiceRef.qml  (instantiable, NOT a singleton — qs.Core)
QtObject {
    // --- Public API ---
    // Singleton exposing retain()/release(). Optional subscription scope (e.g.
    // ["cpu","memory"]) forwarded verbatim to both calls if the service accepts it.
    required property var service
    property var modules: null
    // Set false to suspend the hold without destroying this object (rare; most
    // consumers just let Component.onDestruction release).
    property bool active: true

    function sync(wanted) {
        if (wanted)
            modules ? service.retain(modules) : service.retain();
        else
            modules ? service.release(modules) : service.release();
    }
    onActiveChanged: sync(active)
    Component.onCompleted: sync(active)
    Component.onDestruction: sync(false)
}
```

Consumer usage (replaces hand-written `Component.onCompleted/onDestruction` pairs and
eliminates the §24 double-retain class of bug by construction):

```qml
MatusServiceRef { service: MatusGpuService }
```

Services implementing `retain(modules)`/`release(modules)` with an optional scope
(Gpu/System, mirroring DgopService's module list) must tolerate `undefined`.

> **Phase 1 amendment:** the implementation adds a `held` boolean guard inside
> `sync()` (ported verbatim from DMS `Ref.qml`'s `_held`), making repeated
> `sync(true)` calls idempotent — the structural guard invariant 5.5.4 requires.
> DMS's bare `service.refCount +=` dual-mode is NOT ported: house services expose
> `retain()`/`release()` (§5.1), so both paths go through those calls.

### 5.3 Registry home: `MatusOverlays` (Core), DMS-`PopoutService`-shaped

`MatusOverlays.qml` already is the registry + toggle-signal hub (it holds
`activeOverlay`, `barContent`, all `toggleX` signals). It gains a lifecycle section —
**it does not become a new file, and popouts do not move**:

```qml
// --- Overlay Lifecycle Registry (Phase 3) ---
// key -> { loader: Loader, warm: bool }; written by hosts at Component.onCompleted.
property var _registry: ({})
property var _lastUsed: ({})     // key -> Date.now() on every open
// One shared eviction timer replaces N per-loader 5-min Timers.
// DMS has NO inactivity eviction (warm until lock only); matushell keeps its own,
// stronger guarantee (performance.md §12) but centralizes it. 300000 = today's default.
property int evictionInterval: 300000

function registerOverlay(key, loader, warm) { ... }
function unregisterOverlay(key) { ... }
function touchOverlay(key) { ... }              // on every open
function requestOverlay(key, methodName, args) { ... }  // toggle/toggleAs dispatch (see 5.4)
function flushOverlay(key) { ... }              // single-popout flush, replaces loader.flush()
function flushWarmOverlays() { ... }            // == today's flushWarmLoaders()
```

- Existing `Connections` blocks that call `flushWarmLoaders()` + `gc()` (sleep / lock /
  screen-off / `flushOverlays` signal / bar-position change) **move into `MatusOverlays`**
  so the policy lives in one singleton exactly like DMS's `PopoutService._flushPendingUnloads`.
  `ShellOverlays.qml` keeps only the `toggleX` → `requestOverlay` wiring.
- **`gc()` policy stays as today** (macro transitions only). DMS calls it never; that is
  viable but is a behavior change we are not signing up for in this migration. Do not add
  new `gc()` call sites.
- **Sequential rewarm after unlock: NOT ported** (Non-Goal). Documented here so a future
  agent doesn't "finish" the port by accident: DMS rewarming exists because their popouts
  self-register eagerly; ours are cold-on-demand and must stay that way.

### 5.4 Loader primitive selection table (Phase 4 binding rules)

The wrapper dies; each site picks the **native** primitive by its needs:

| Situation | Primitive | Why |
|---|---|---|
| Warm panel, simple active-flip lifecycle, toggle carries no payload | `LazyLoader { active: false }` registered in the registry | DMS's stock shape; active flips true on first request and stays until `flushOverlay` |
| Toggle may arrive **during incubation** with method/args (SystemTray pending-args queue) or panel is the known slow case (ControlCenter) | plain QtQuick `Loader { asynchronous: true }` + `onLoaded` dispatch | Gotcha §13: `LazyLoader.item` getter **force-completes** incubation synchronously — reading it mid-load would reintroduce the CC first-open hitch the `asynchronous` flag exists to avoid. QtQuick `Loader` does not force-complete, so the pending-queue pattern stays legitimate |
| Destroy-on-close panels (SystemMonitor, ActiveWindow, PowerMenu, Hub, Polkit) | `LazyLoader` whose `active` is driven open by `requestOverlay` and closed to `false` on the panel's `closeFinished` | Identical semantics to today, no wrapper |
| OSD pair | plain `Loader`, lazy-init-then-persist exactly as performance.md §8 | Wayland surface-creation lag; never destroy on hide |
| `MatusDetailHost` + Dashboard tab loaders | plain `Loader`, keep local warmth; DetailHost **keeps** its own 5-min `flushTimer` | Per-detail granularity is finer than the registry's; its header comment documents the contract. Only swap the wrapper type |

Every registry-registered loader gets `touchOverlay(key)` called on open, so the shared
eviction timer can evict warm-but-stale instances (preserving today's §12 guarantee that
DMS lacks). Registration is `Component.onCompleted` in the host file (DMS's pattern) —
**no dynamic Loader-source strings**, so the VFS scanner concern does not apply.

### 5.5 Invariants that must survive every phase (regression tripwires)

1. Toast host stays preloadable — first notification at boot must render (§4.1).
2. The invisible `matushell:notifimagecache` grabber window (gotcha §28) is untouched.
3. `activePopups` registration stays idempotent (gotcha §11) — loader swaps must not
   duplicate `registerPopup()`/`unregisterPopup()` call paths.
4. Every `retain()`/`release()` consumer keeps (or gains via `MatusServiceRef`) an
   idempotent guard — gotcha §24.
5. Warm-panel change-handler blind spot (gotcha §26): any panel relying on
   `on<X>Changed` for state that can be true at construction keeps its
   `Component.onCompleted` safety net.
6. `MatusOverlays`' Hyprland toplevels refresh wiring (gotcha §29) is not disturbed
   while editing that file.
7. Alarm headless-run and wall-clock anchoring (gotcha §22) untouched.
8. All `PanelWindow` namespaces unchanged; loader swaps never move an `Item` between
   windows (unified-shell render contract, `.agents/docs/architecture/unified-shell.md`).

---

## 6. Phases

> Each phase lists: Goal → Preconditions → Steps → Files → DMS re-check → Validation →
> Rollback. A phase is **done** only when its validation checklist passes and the
> user has smoke-tested. If preconditions fail, stop and report.

### Phase 0 — Verification & Baseline (no behavior change)

**Goal:** Prove the plan's snapshot (§4) still matches reality; capture memory baseline.

**Steps:**
1. Refetch DMS (§1.2). Spawn a scout subagent to confirm the §3 reference files still
   exist with the described shapes; report any drift.
2. Re-run the local inventory: `rg -l MatusDestroyableLoader quickshell/`,
   `rg -n "interval:" quickshell/Services/*.qml`, re-read `MatusStartService.qml`,
   `MatusOverlays.qml`, `ShellOverlays.qml`. Amend §4 tables in this file if drifted
   (that is a plan amendment, allowed and expected).
3. Record RSS baseline (repeatable command; qs is the supervised Quickshell process):
   ```bash
   pgrep -af 'qs -p'                  # find pid
   ps -o pid,rss,vsz,etime -p <pid>   # RSS in KB
   ```
   Capture: (a) 60s after boot settle, (b) after opening+closing every warm panel once,
   (c) after lock/unlock, (d) after sleep/wake if possible. Same wallpaper, same monitor
   count for all future comparisons. Log results into the Phase 6 report skeleton
   (create `.agents/docs/plans/dms-lifecycle-migration-results.md`).
4. Confirm `git status` clean; create a `dms-lifecycle` work branch.

**Validation:** tables amended or confirmed; baseline numbers recorded.
**Rollback:** n/a (read-only).

---

### Phase 1 — Refcount infrastructure + pilot (NightLight, Weather)

**Goal:** `MatusServiceRef` lands; two low-risk services become consumer-gated;
`MatusStartService` shrinks by two.

**Preconditions:** Phase 0 tables confirmed; DMS `Ref.qml` + `WeatherService.qml` + `DgopService.qml` re-read.

**Steps:**
1. Add `quickshell/Core/MatusServiceRef.qml` exactly per §5.2 (refactor-readability rules:
   `// --- Public API ---` header, no underscore prefixes, no comments on obvious code).
2. **`MatusNightLightService`:** add `retainedCount`, `retain()`, `release()`; bind its
   60s timer `running: retainedCount > 0 && <enabled-condition>` (check current
   `running:` expression first and preserve any non-consumer conditions, e.g. enabled
   state). Initial `retainedCount: 0` semantics: **retain-on-first-consumer**, but the
   service must tolerate zero consumers without misbehaving (night light simply stops
   refreshing — verify the 60s timer is only a refresh loop, not an apply-once trigger).
3. **Weather** (currently consumed by the bar Weather widget — confirm the service name
   and shape; DMS analog is `WeatherService`): add retain/release; timer
   `running: retainedCount > 0 && <enabled>`; bar widget hosts
   `MatusServiceRef { service: MatusWeatherService }`.
4. Remove both from `MatusStartService.qml` **only after** confirming every consumer
   (bar widget, CC rows, Hub pages) hosts a ref. `rg -n "MatusNightLightService|MatusWeatherService" quickshell/` —
   every non-definition hit either already references the singleton from always-loaded
   QML (which instantiates it anyway — that is fine and self-gating) or gets a ref.
5. Lint, commit: `refactor(services): MatusServiceRef + retain/release for nightlight & weather`.

**DMS re-check:** `Ref.qml`, `WeatherService.qml` L506–516 + L1049.
**Files:** `Core/MatusServiceRef.qml` (new), `Services/MatusNightLightService.qml`, weather service, bar Weather widget, CC night-light row (if it holds the only other consumer), `Services/MatusStartService.qml`.
**Validation:** lint+test green; night light applies from CC with bar widget absent (kill the widget in Hub, retest); weather updates with widget present; boot clean (`matus logs` no new errors). User smoke-test.
**Rollback:** revert commit; re-add two lines to `MatusStartService.qml`.

---

### Phase 2 — Heavy data services (Gpu, System, Face, Mpris, Bluetooth, Network)

> **OUTCOME (executed 2026-06): SKIPPED — no gate targets exist.** The mandated
> consumer/timer sweep (two scout subagents + direct service reads, evidence in
> `dms-lifecycle-migration-results.md`) found every §4.3 "GATE" classification
> stale — most plausibly invalidated by the SystemMonitor revamp. None of the six
> services has an ungated polling timer or a growing history buffer. The real
> idle cost is daemon-side (2s metrics ticker, unconditional GPU sampling,
> broadcast to all clients) → Phase 5d territory, which already has an interval
> lever (`set_metrics_interval`, used by MatusResourceService). §4.3 rows amended.

**Goal:** Idle-desktop CPU→~0 and heap shrink for metric/scan services; GPU history
buffers exist only while a consumer watches.

**Preconditions:** Phase 1 landed; DMS `DgopService.releaseUnusedData()` and `CavaService` re-read; **subagent sweep** to list every consumer + every `Timer`/`Process` of each target service with exact quotes (do not skip — consumer missed = dead feature).

**Steps (one commit per service):**
1. **`MatusGpuService`** (highest value): retain/release; on transition to
   `retainedCount === 0` run a `releaseUnusedData()`-style clear of history/detection
   buffers (enumerate its buffer properties first — §4.3 note: AGENTS.md documents
   pre-warming; that pre-warm behavior is intentionally **replaced** by refcounting, and
   AGENTS.md's service list gets corrected in Phase 6). Consumers: SystemMonitor popout
   content + bar monitors widget + Hub system page (verify). Prefer `MatusServiceRef`
   inside the SystemMonitor panel content (it lives behind a destroy-on-close loader, so
   its `Component.onDestruction` releases naturally) and inside the bar widget.
2. **`MatusSystemService` / `MatusFaceService`:** same treatment; confirm their reads
   are consumed *only* by SystemMonitor-family surfaces before gating (if a CC tile or
   bgwidget also reads them, that consumer hosts a ref and gating is still correct).
3. **`MatusMprisService`:** identify the 1500ms timer's purpose first. If it is position
   polling for the media widget/lyrics, gate on retainedCount (media widget + MediaPlayer
   panel + lyrics are the consumers). If it is something boot-critical, leave it and note why.
4. **`MatusBluetoothService`:** gate discovery/reconnect-polling timers (20s/60s/2s/3s/5s —
   re-verify each purpose) on retainedCount; CC Bluetooth detail + tray menu + bar widget
   are consumers. Keep pairing/commissioning flows gated **open** while a pairing dialog
   exists (the detail panel holds the ref for its whole open duration — verify).
5. **`MatusNetworkService`:** same for the 30s/3s scan timers; the 150ms timer needs a
   purpose check before touching (may be UI debounce — leave if so).
6. Each service keeps working with **zero consumers then one appearing**: first open of
   SystemMonitor must show fresh data (retained → immediate `triggeredOnStart`-style
   refresh, DgopService pattern: `Timer.triggeredOnStart` or explicit refresh() in retain()).

**DMS re-check:** `DgopService.qml` (interval binding + releaseUnusedData + prime timer), `CavaService.qml` (child-process `running:`), `NetworkService.qml` addRef/removeRef delegation.
**Files:** the six service files + their consumer files (list from the subagent sweep) + `MatusStartService.qml`.
**Validation:** lint+test; `matus logs` clean; with all SystemMonitor surfaces closed, `top -p <pid>` shows no periodic CPU spikes from those timers; open SystemMonitor → data fresh within one interval. User smoke-test: CC Bluetooth scan, network scan, media widget, SystemMonitor, Hub system page.
**Rollback:** per-service commits revert independently; `MatusStartService.qml` re-adds anchors.

---

### Phase 3 — Lifecycle policy centralization in `MatusOverlays` (no loader swaps yet)

> **OUTCOME (executed 2026-06): DONE** — registry + flush/evict policy centralized in
> `MatusOverlays`; ShellOverlays dispatches through `requestOverlay`; wrapper untouched
> (shadow timers). Deviation: the user set `mediaPlayer`/`dashboard`/`powerProfile`
> registry entries to `warm: false` (selective macro-flush, DMS-like) — those three
> must re-register warm or accept permanently-warm behavior when Phase 4 deletes the
> wrapper. See results doc.

**Goal:** The registry (§5.3) exists and the flush/evict policy moves into it — while
`MatusDestroyableLoader` still works. This decouples "policy moves" from "loaders swap",
keeping each commit bisectable.

**Steps:**
1. Add the registry API to `MatusOverlays.qml` (§5.3): `_registry`, `_lastUsed`,
   `evictionInterval: 300000`, `registerOverlay`/`unregisterOverlay`/`touchOverlay`/
   `requestOverlay`/`flushOverlay`/`flushWarmOverlays`, shared eviction `Timer`
   (60s tick; evict warm instances idle > `evictionInterval` and not open; preserve
   today's per-loader `inactivityInterval` override as an optional per-key value —
   `registerOverlay(key, loader, warm, interval)` — because OSD/detail may want custom).
   The eviction timer stops when `_registry` has no warm entries (zero-cost when empty).
2. Move the flush `Connections` (sleep / lock / screen-off / `flushOverlays` signal /
   bar-position) from `ShellOverlays.qml` into `MatusOverlays.qml`. `gc()` stays only on
   the macro paths (sleep/lock/screen-off/flushOverlays), exactly as today.
3. **Temporarily bridge:** `MatusDestroyableLoader` gains a tiny
   `Component.onCompleted: MatusOverlays.registerOverlay(...)` / `onDestruction:
   unregisterOverlay` — or, lazier, let `ShellOverlays`/`DrawersContent` registration
   call `registerOverlay` explicitly per instance. Pick the smaller diff; the bridge is
   deleted in Phase 4. Old flush entry points (`flushWarmLoaders()` in ShellOverlays)
   delegate to `flushWarmOverlays()`.
4. `touchOverlay(key)` is called by the bridge on every `toggle`/`toggleAs` open.

**DMS re-check:** `PopoutService.qml` `_flushPendingUnloads` + `_scheduleUnload` shape (only the *policy* is being copied — not their eager registration model).
**Files:** `Core/MatusOverlays.qml`, `Modules/UnifiedShell/ShellOverlays.qml` (wiring only), `Components/Overlays/MatusDestroyableLoader.qml` (bridge only).
**Validation:** lint+test; full manual pass §7.3 — flush on lock/sleep/screen-off must behave identically; warm panel unused for 6 min must be evicted (verify via `matus logs` + reopen). User smoke-test.
**Rollback:** revert commit — `MatusDestroyableLoader`'s own timers were untouched, so pre-Phase-3 behavior returns cleanly.

---

### Phase 4 — Native loader migration (wrapper deletion)

> **OUTCOME (executed 2026-06): DONE** — all 19 `MatusDestroyableLoader` instances
> replaced with native `Loader`s across all 6 host files; `MatusDestroyableLoader.qml`
> deleted; centralized async pending dispatch in `MatusOverlays` landed; warm overlays
> (`controlCenter`, `mediaPlayer`, `dashboard`, `powerProfile`) registered `warm: true`
> with shared 5-min eviction + macro flushes. See `dms-lifecycle-migration-results.md`.

**Goal:** Zero `MatusDestroyableLoader` instances; stock `LazyLoader`/`Loader` per §5.4;
wrapper file deleted.

**Preconditions:** Phase 3 landed. Re-read gotcha §13 (LazyLoader force-complete) and
§26 (warm construction blind spot) immediately before starting.

**Steps (one commit per host file, in this order — least risky first):**

1. **`PolkitDialog.qml`, `Osd.qml`, `Launcher.qml` sites** — mechanical swaps per §5.4
   (Polkit: destroy-on-close LazyLoader; OSD: plain `Loader` lazy-init-then-persist,
   semantics **unchanged**; Launcher.qml: verify whether it hosts a loader or only the
   comment — swap only if it hosts one).
2. **`DashboardContent.qml`** — 4 warm tab loaders → plain `Loader` (or LazyLoader where
   tabs have no open-payload) keeping current warmth; they already die with the whole
   popout flush (its header comment documents this — preserve the comment's rationale).
3. **`MatusDetailHost.qml`** — swap internal wrapper → plain `Loader`; keep the 5-min
   `flushTimer` and its documented contract verbatim.
4. **`DrawersContent.qml`** — `launcherLoader` stays **warm** (per-use unload is a
   Non-Goal) but becomes a registered native loader; `launcherActive`/geometry bindings
   reading `launcherLoader.item` must be re-checked against LazyLoader semantics (§13:
   `.item` reads force-complete — if the launcher loader is ever async, prefer plain
   `Loader` here and say why in the commit).
5. **`ShellOverlays.qml`** (the careful one — split into two commits if needed):
   - 5 warm panels (CC, NotifPanel, MediaPlayer, PowerProfile, Dashboard) per §5.4:
     CC/systemTray keep **plain async `Loader` + pending dispatch** (§13); the rest use
     `LazyLoader` + registry `requestOverlay`.
   - 5 destroy-on-close panels → `LazyLoader` with open via `requestOverlay`, close via
     existing `closeFinished` Connections → `active = false` (drive this through
     `flushOverlay(key)` for uniformity).
   - `systemTrayLoader`'s pending-args queue (`toggleWithArgs`, `pendingWidget`,
     `Qt.callLater` in `onLoaded`) ports verbatim onto a plain `Loader` — do not
     "simplify" it into an `item` read (§13).
   - The `Notifications` `LazyLoader { loading: true }` preload **stays exactly as is**
     (invariant 5.5.1).
   - Every swapped loader registers via `registerOverlay` and opens via
     `requestOverlay`; the Phase 3 bridge is deleted in this step.
6. Delete `quickshell/Components/Overlays/MatusDestroyableLoader.qml`; sweep for
   stragglers (`rg -l MatusDestroyableLoader quickshell/` → must be empty) and for
   docs mentioning it (fix in Phase 6, flag here).
7. Re-verify gotcha §26 surfaces after the swap: MediaPlayerContent entrance and
   MatusWaveSlider `Component.onCompleted` safety nets still fire (construct CC/Media
   while open via a quick toggle and check visuals).

**DMS re-check:** `DMSShell.qml` L432–458 registration shape; `DankPopoutHost.qml` content-loader `active:` expression (for the warm semantics reference); `SettingsModal.qml` use-then-unload (reference only).
**Files:** the six host files + deletion of the wrapper.
**Validation:** lint+test; §7.3 full pass with extra attention to: deep-links
(`toggleAs("toggleWallpaperPicker")`, tray `toggleWithArgs`, dashboard `toggleWithView`),
toggle-during-incubation on CC (double-click the bar widget fast), lock → all panels
flushed → unlock → cold reopen works, bar position change mid-open. User smoke-test.
**Rollback:** per-file commits; the wrapper file is deleted only in the final commit of
this phase, so any intermediate revert restores a compilable tree.

---

### Phase 5 — Optional increments (each independently valuable; propose before doing)

1. **5a. Media bar widget gating:** widget `Loader.active` gains
   `MatusMprisService.activePlayer !== null`-style condition (DMS `SurfaceWidgetHost`).
   Empty-media widget disappears from the bar — **this is a visible change; ask the
   user first.**
2. **5b. `reuseItems` sweep:** the 8 `ListView` sites — add `reuseItems: true` where
   delegates are stateless-or-resettable and lists can exceed ~50 (notifications history,
   clipboard, launcher results). Skip views with enter/exit animations that reuse breaks.
3. **5c. Per-event toast windows** (DMS `NotificationPopupManager` port): highest-risk
   optional item. Requires: toast creation per event, queued destroy, §4 mask Region
   preserved, §14 hover sink preserved, boot-first-notification latency measured and
   accepted. **Default: skip.** Only attempt with explicit user approval and a
   before/after latency measurement.
4. **5d. Daemon-side metric subscription (backend):** add subscribe/unsubscribe actions
   to `matus` so QML-side zero-consumer state also stops socket parsing. Requires
   `backend-dev` skill + `.agents/docs/backend/ipc-protocol.md` + table-driven tests
   (`make test`). Only if Phase 2 profiling shows the QML dispatch cost still matters.

---

### Phase 6 — Docs, cleanup, final state

**Goal:** The codebase's self-description matches reality; wrapper is gone from docs;
results recorded.

**Steps:**
1. Update `.agents/docs/constraints/performance.md`: §8 (loader pattern wording —
   registry + native loaders), §12 (warm-loader rule now says *registry-owned shared
   eviction timer*, not per-loader `inactivityInterval`), §13 (retain/release now the
   general service pattern via `MatusServiceRef`).
2. Update `AGENTS.md` project instructions: Lazy loading section, Service startup
   section (MatusStartService's shrunken list + the new retain/release contract),
   and the Gpu pre-warm sentence.
3. Update `.agents/docs/architecture/unified-shell.md` + `system-services.md` wherever
   they name `MatusDestroyableLoader` / per-loader timers (`rg -l "MatusDestroyableLoader|retainOnClose|inactivityInterval" .agents/`).
4. Add the milestone entry to `.agents/docs/plans/master-plan.md` (Completed
   Milestones section, same format as existing entries).
5. Finish `.agents/docs/plans/dms-lifecycle-migration-results.md`: RSS table
   (Phase 0 baseline vs final, same four capture points), timer inventory before/after,
   open follow-ups (5b/5c/5d status).
6. Final `make qml-lint && make test`; tag the branch.

---

## 7. Validation & Measurement

### 7.1 Per-phase automated gate

```bash
make qml-fmt && make qml-lint   # after every batch
make test                        # Go side untouched in most phases, run anyway
```

### 7.2 Memory measurement (repeatable)

```bash
pid=$(pgrep -f 'qs -p' | head -1)
ps -o pid,rss,vsz,etime -p "$pid"
```

Capture points (same wallpaper, same monitors, 60s settle each):
boot-settle / all-warm-panels-opened-and-closed / post-lock-unlock / post-sleep-wake.
Compare Phase 0 row vs Phase 6 row. Expect the big delta at "boot-settle" (fewer always
running timers/buffers) and "post-lock-unlock" (flush + cold-on-demand).

### 7.3 Manual smoke checklist (hand to the user — NEVER self-run scripts/dev/*)

1. Boot: bar renders, no `matus logs` errors; notification arriving in the first 10s
   still shows a toast.
2. Open/close each: CC, Notification panel, Media, Dashboard (all 4 tabs), PowerProfile,
   SystemMonitor, ActiveWindow, Tray (click a tray icon — pending-args path), Power
   Menu (hold), Hub, Hub → wallpaper picker deep-link, Hub → widget settings deep-link.
3. Rapid toggle CC bar widget 5× (incubation race).
4. Lock screen → unlock → reopen CC (must be cold but correct). Sleep (if available) →
   wake → same.
5. Turn screen off via idle → wake → panels still behave.
6. Switch bar position in Hub settings mid-session (flush path).
7. CC → Network/Bluetooth detail expand/collapse repeatedly (DetailHost warmth + §14
   flick check: flick a list after opening BT detail).
8. Timers/alarms still ring with Dashboard never opened.
9. Night light + weather behave with their bar widgets disabled in Hub.

---

## 8. Risk Register

| Risk | Mitigation |
|---|---|
| LazyLoader `item` force-complete reintroduces CC first-open hitch (gotcha §13) | §5.4 table pins CC + tray to plain async `Loader` with pending dispatch; Phase 4 step 7 verifies |
| Missed service consumer → feature silently dead after gating | Phase 2 mandatory subagent consumer sweep with quotes; smoke checklist §7.3 items 8–9 |
| Double-retain leak (gotcha §24) during consumer conversion | `MatusServiceRef` makes the guard structural; hand-written retain sites get the `retained` bool pattern |
| `activePopups` bar-reveal leak (gotcha §11) resurfacing from wiring moves | Invariant 5.5.3; smoke test 2/3 |
| Eviction regression: warm panel evicted while open | Registry evicts only `!isOpen` instances (same guard as today's `inactivityTimer.onTriggered`) |
| DMS drift: cited patterns changed on `master` | §1.2 refetch + scout re-verification is a precondition of every phase |
| Plan rot vs live tree | Phase 0 re-inventory is mandatory; divergences amend the plan, never the code silently |
