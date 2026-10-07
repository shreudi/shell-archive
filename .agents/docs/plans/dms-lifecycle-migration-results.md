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

## Timer inventory (before → after)

| Service | Before | After |
|---|---|---|
| `MatusNightLightService` 60s `scheduleTimer` | `running: nightLightEnabled && available` | `running: retainedCount > 0 && nightLightEnabled && available` |

## Open follow-ups

- Phase 2 preconditions verified by scout (`DgopService` refcount/`releaseUnusedData`, `CavaService` process gate confirmed on master).
- Phase 5d: daemon-side subscription would also gate the daemon weather poller.
