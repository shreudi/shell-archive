# Plan: Delegate animated wallpapers to skwd-walld (remove QtMultimedia from the shell)

<!--
Agent Navigation Card:
- Domain: Wallpaper pipeline re-architecture — skwd-deck/skwd-walld integration, QtMultimedia removal
- Status: IMPLEMENTED (Go backend subsystem `internal/skwd`, supervision with respawn cooldown, boot reconciliation, QML service delegation, transparent layer handoff, QtMultimedia & proxy transcode removed; later superseded by all-types delegation — stills/GIFs/videos all delegate, see deviation note 8). Deviations from the plan as written are recorded in the Implementation Notes block below.
- Key Symbols: `skwd-walld`, `wall-proto`, `wall.set_paused`, `MatusWallpaperService.walldRendering`, `internal/skwd`, `classify.go`
- Related Docs: `.agents/docs/backend/architecture.md`, `.agents/docs/backend/ipc-protocol.md`, `.agents/docs/constraints/performance.md`
- Relevant Skills: backend-dev, code-structure, frontend-design, docs-writer
-->

> **Implementation notes — deviations from the plan as written (update here first when they change):**
>
> 1. `matugen/animated.go` is RETAINED although Phase 5 said to delete it: `ensure_thumb` still needs its ffmpeg frame extraction for poster frames and thumbnails.
> 2. Boot reconciliation re-applies unconditionally on every walld connect instead of divergence-gating via `wall.outputs` (Phase 2 mechanism). Config-as-source-of-truth still holds; revisit only if connect-flap re-apply spam becomes real.
> 3. Playback pause state is shell-owned: the daemon never sends an unpause (plan §2 gating split — QML re-asserts `wall.set_paused` on apply confirmation), and walld crashes auto-respawn after `minRespawnCooldown` (30s). Disabling the wallpaper (Game Mode / WallpaperIpc) goes further and fully unloads walld (`skwd_shutdown`) to free the renderer's VRAM; re-enabling sends `skwd_resume` and reconciliation re-applies the video.
> 4. walld's fullscreen watcher ships OFF by default upstream (`playback.fullscreen: false` in skwd-wall-core's config model), so §2's "walld handles fullscreen itself" only holds because `EnsureSkwdConfig` arms it: `playback.fullscreen = true` with `fullscreenScope = "display"` (per-output pause — other monitors keep playing). Audio-based mute stays off; the shell never duplicates these watchers.
> 5. The §3 "verified facts" below are planning-time research, not shipped contract — the wire-level truth lives in `.agents/docs/backend/ipc-protocol.md` (skwd section).
> 6. Phase 5's `animatedMode: "static"` = never-delegate semantic is deliberately DROPPED: a stale persisted "static" now plays live. Rationale: the settings row was removed, so honoring "static" would strand video wallpapers on still frames with no UI to re-enable playback (see `MatusWallpaperService.animatedCaps`).
> 7. The plan's client.go bullet promised exponential reconnect; shipped is a fixed 2s poll (`reconnectBackoff`). Walld respawns are already rate-limited by the supervisor's 30s cooldown, so the simple poll was kept.
> 8. **All-types delegation (supersedes the video-only scope):** the plan delegated videos only and kept GIFs in-shell (`AnimatedImage`) + stills in QML. Shipped now: walld renders EVERYTHING (stills, GIFs, videos) whenever parallax is off — delegation is type-agnostic (`delegated()` = enabled ∧ no parallax), the wire kind is derived in Go (`classify.go`: stills `"static"`, videos `"video"`, GIFs ≥2-frame content-probe), `AnimatedWallpaperLayer.qml` is DELETED, and `WallpaperContent` is the parallax-stills + preview + failure-fallback renderer. Rationale: eliminates the awkward walld spawn/unload dance on every still↔video switch; user-verified that skwd is more performant than the in-shell path. Surface visibility is service-driven `walldRendering` (connected ∧ render-ready-or-pending ∧ no preview) instead of per-layer `layerReady`.

---

## 1. Why

QtMultimedia (FFmpeg backend) runs inside the QML shell process. For animated (video) wallpapers it costs the shell roughly ~200 MB RSS and several hundred MiB VRAM in decode/texture pools at 1080p (user-measured: matushell ~340 MiB VRAM / ~420 MB RAM at "auto 1080p", vs skwd-walld ~168 MiB VRAM / ~180 MB RAM rendering **4K**). The suite's control API covers everything the shell needs for gating and per-monitor assignment.

## 2. Decisions (already made with the user — do not relitigate)

| Decision | Choice |
|---|---|
| Scope | **Animated only.** Videos (and optionally Wallpaper Engine scenes later) render via skwd-walld. Statics stay in-shell (parallax keeps working on stills). |
| Gating | **Split.** walld's built-in playback watchers (fullscreen, other-app audio) handle themselves; matushell sends `wall.set_paused` only for lock / screen-off / eco-pause. |
| Supervision | **matus Go daemon** spawns/supervises `skwd-walld` and proxies its socket (fits `internal/recorder` spawn pattern + `server` broadcast pattern). No systemd dependency. |
| License boundary | skwd suite is **GPL-3.0-or-later**. Integration is process-boundary only (NDJSON IPC) — no code/crate copying into matushell, ever. |
| GIFs | Stay in-shell via `AnimatedImage` (today's path, no QtMultimedia involved). Do not delegate in v1. |
| Fallback | If `skwd-walld` is missing/socket dead: animated wallpapers degrade to the daemon's extracted still frame (today's static behavior) + `logger.Warnf`. Never crash, never fall back to QtMultimedia (it gets deleted). |
| Parallax | **Lost on animated wallpapers** (walld renders on its own background surface beneath the shell). Accepted by the user. Statics unaffected. |

Out of scope for v1: WE scene support UI, walld playlists/schedules/wallhaven/steam features, static delegation, parallax-over-video.

## 3. Verified skwd facts (re-verify all of this in Phase 0 — sources were read via opensrc at `~/.opensrc/repos/github.com/liixini/skwd-deck/main`)

### 3.1 Suite architecture (three layers)

```
matushell (QML) ──matus.sock──▶ matus daemon (Go) ──wall.sock (NDJSON)──▶ skwd-walld ──paper-control NDJSON──▶ Paper renderer (own layer-shell surface, spawned+supervised by walld)
                                                                            ▲
                                                                            └── spawns skwd-wall-scan (video decode helper) per media
```

- `skwd-wall` repo = picker GUI only (iced/wgpu, Overlay layer). **It does not render wallpapers.** All wallpaper decode/render lives in skwd-deck's `skwd-walld` + the Paper renderer from the `skwd-paper` repo (unstudied).
- walld supervises the Paper renderer itself — matushell never talks to Paper directly.

### 3.2 wall-proto wire protocol (verified: `crates/wall-proto/src/envelope.rs`)

- Transport: newline-delimited JSON over Unix socket `$XDG_RUNTIME_DIR/skwd-wall-v2/wall.sock` (override: `SKWD_WALL_V2_SOCK` env).
- Request: `{"method": string, "params": object, "id": u64}`
- Response: `{"id": u64, "result"?: any, "error"?: {"code": i32, "message": string}}`
- Server-pushed events: `{"event": string, "data": any}` — clients subscribe on connect with method `subscribe` params `{"events": ["skwd."]}` (prefix filter — verify exact semantics).
- Full method catalog: `crates/wall-proto/src/rpc_catalog.rs` (`wall.*`, `playlist.*`, `theme.*`, `effects.*`, `schedule.*`, `workspace.*`, `task.*`, `optimize.*`, `source.*`, `steam.*`, `wallhaven.*`, `status.*`).

### 3.3 The verbs matushell needs (verified in `crates/skwd-walld/src/infrastructure/rpc/wallpaper.rs` + `handlers.rs`)

| Verb | Params (verified) | Notes |
|---|---|---|
| `wall.apply` | `type`: `"video"\|"static"\|"we"`; `path`: string; `output`: monitor name or `"*"`; `mute`: bool; `volume`: u32; `notify`: bool; `no_transition`: bool; `transition_shader`: ? | Flat params. Defaults: output `"*"`, `notify: true`, `no_transition: false`. Verify `transition_shader` values + `policy` support. |
| `wall.set_paused` | `paused`: bool; `output`: name or `"*"` | Global handler calls `renderers.set_paused`, per-output calls `set_output_paused` (handlers.rs:50-76) |
| `wall.set_audio` | (verify shape) | mute/volume |
| `wall.outputs` / `wall.monitors` | — | per-output state; verify `OutputStatus` shape (`crates/wall-proto/src/output_status.rs`) |
| `wall.preheat` | (verify) | preload/decode ahead |
| `wall.history.back/forward`, `wall.forget_monitor`, `wall.rotation_wake`, `wall.retheme`, `wall.recompute_colors` | — | likely useful later |
| events | `skwd.wall.applied` (event_catalog.rs:4), plus `paper.ready` / `paper.failed` / `preview.ready` / `thumbnail.updated` strings seen in tree — **verify exact names + payload shapes in `event_catalog.rs` and where walld emits them** | readiness signal for the shell's poster→transparent handoff |

### 3.4 Built-in playback gating in walld (verified: `crates/skwd-walld/src/infrastructure/playback/`)

Modules: `fullscreen` (compositor-aware snapshot, `fullscreen_supported` flag), `overview`, `niri_columns`, `other_audio` (pauses when other apps play audio), `plasma`. Status exposed via `wall.playback.processes` / `playback.status`. **Implication: do NOT replicate fullscreen pause in matushell for delegated outputs; only lock/idle/eco go through `wall.set_paused`.** Verify what Hyprland signal walld's fullscreen watcher consumes so the executor knows it works on Hyprland specifically.

### 3.5 Lifecycle

- Binary: `skwd-walld` (foreground; `--wait-for-session` and `--bug-report` flags referenced in `data/skwd-walld.service` + skwd-wall's client). **Read `data/skwd-walld.service` and walld's `main.rs` arg parser during Phase 0.**
- skwd-wall spawns walld from beside its own binary or PATH with a 30s spawn cooldown (its `infrastructure/ipc/client.rs`) — matus daemon will do the same pattern.
- walld persists its own applied-wallpaper state across restarts (verify where — `skwd-config` cache/state dirs). Decide in Phase 2 whether matushell reconciles on boot (recommended: matus config stays source of truth; on boot compare `wall.outputs` vs `MatusConfig.wallpaper.path` and re-apply if divergent).
- CLI: `skwd-helm` verbs `apply, pause, resume, mute, unmute, volume, displays, outputs, current, next, prev, watch, ...` (`crates/wall-proto/src/helm.rs`) — useful for manual testing.

### 3.6 Benchmark context (user-measured, informal)

matushell "auto 1080p": ~340 MiB VRAM / ~420 MB RAM (whole shell). skwd-walld 4K: ~168 MiB VRAM / ~180 MB RAM (daemon only). Not apples-to-apples, but the QtMultimedia video path alone accounts for the majority of the delta. Confirm with a before/after measurement in Phase 6.

## 4. Current matushell state (re-read ALL of these in Phase 0; line refs are anchors)

### 4.1 QML

- `quickshell/Modules/Background/Wallpaper/WallpaperContent.qml` — per-screen `PanelWindow` (`matushell:wallpaper`, Background layer, `color: "black"`), create-on-top layering, parallax container. `showCurrent()` decides `liveTarget` (animated && !preview && `liveAllowed()`). `animatedLayerComp` instantiates `AnimatedWallpaperLayer` with `{host, source, startScale, skipEntrance}`; host contract: `currentLayer`, `appliedLayer`, `previewActive`, `fullscreen`, `layerReady`, `fadeOutAndDestroy()`, `isLive`.
- `quickshell/Modules/Background/Wallpaper/AnimatedWallpaperLayer.qml` — poster Image (daemon-extracted frame, fallback chain preview→thumb→default) + `mediaLoader` (GIF `AnimatedImage` vs video `MediaPlayer`+`VideoOutput` with `KeepLastFrame` + `sourceRect` first-frame detection). **The video component and its readiness plumbing get deleted; the poster + entrance/exit lifecycle (shared `WallpaperLayerLifecycle.qml`) stays.**
- `quickshell/Modules/Background/Wallpaper/WallpaperLayerLifecycle.qml` — shared entrance/exit/retirement (timings 500/700/350ms; superseded-layer teardown 750ms + 6s safety). Reused for the new delegated layer.
- `quickshell/Services/MatusWallpaperService.qml` — `isAnimated()`, `isVideo()`, `animatedCaps()` (performance/quality/static modes), `liveAllowed()`, `playbackUrlFor()`, `ensurePlayable()`, `previewUrlFor()`, `thumbUrl()`, `ensureThumb()`, `cleanPath()`, `ecoPauseActive`. `MatusDaemonService.send(action, params)` is the daemon action channel (`isConnected` signal).
- Gating call sites today: fullscreen (`MatusHyprlandState.isMonitorFullscreen`), lock (`MatusLockService.locked/lockPending`), idle (`MatusIdleService.screenIsOff`), eco (`ecoPauseActive`), carousel preview cover, `animatedMode`.
- Theme flow: daemon extracts poster/thumb → `matugen` theming — **unchanged by this plan** (walld never feeds matugen).

### 4.2 Go backend

- Subsystem pattern: `backend/internal/<name>/` + `New(srv *server.Server)` + `RegisterHandler` + `s.srv.Broadcast(eventName, data)`; wiring in `backend/cmd/matus/main.go` (~lines 470-495 today). Spawn precedent: `internal/recorder` (`exec.Command(...).Start()` at recorder.go:345). Logging: `internal/logger` only. Table-driven tests mandatory (`make test`).
- **Proxy transcode lives in `backend/internal/matugen/`** (`playable.go`, `animated.go`, `types.go`) — the "playable" daemon actions consumed by `MatusWallpaperService.ensurePlayable`. Removal target (or deprecate-and-delete in a later cleanup).
- IPC docs: `.agents/docs/backend/ipc-protocol.md` — register new actions there.

## 5. Target architecture

```
                     ┌─────────────────────────── Hyprland ───────────────────────────┐
 Background layer    │  [Paper renderer surface (skwd)]   [matushell:wallpaper window] │
                     │   video/WE wallpapers            transparent when delegating;   │
                     │   beneath                        poster still-layers on top     │
                     └─────────────────────────────────────────────────────────────────┘

QML: MatusWallpaperService ──matus.sock actions──▶ matus daemon ──wall.sock──▶ skwd-walld ──▶ Paper + skwd-wall-scan
     (decision + gating)        ("skwd.*" actions)     (supervise + proxy)        (auto-pause: fullscreen, other-audio)
```

Ownership matrix:

| Concern | Owner after migration |
|---|---|
| Static image wallpapers | Shell (unchanged, parallax intact) |
| Video wallpapers decode+render | walld → Paper |
| Wallpaper Engine scenes | walld (future option, no v1 UI) |
| GIFs | Shell (`AnimatedImage`, unchanged) |
| Fullscreen auto-pause | walld built-in |
| Lock / screen-off / eco pause | matushell → `wall.set_paused` |
| Poster frame, thumbnails, matugen | matus daemon (unchanged) |
| Carousel previews | Shell still layers (unchanged) |
| Transitions | Shell poster crossfade over walld; walld's own transition on its surface (`no_transition` likely set from matushell to avoid double-animating — verify visually) |
| Source of truth for current wallpaper | `MatusConfig.wallpaper.path` (reconcile walld on boot) |

## 6. Phases

### Phase 0 — Re-verification (COMPLETED)

1. **Suite verification & local packages:**
   - Packages installed: `skwd-deck-bin 1.0.0_beta.24-1`, `skwd-paper-bin 1.0.0_beta.24-1`, `skwd-wall-v2-bin 1.0.0_beta.24-1`.
   - Binaries available: `/usr/bin/skwd-walld`, `/usr/bin/skwd-helm`, `/usr/bin/skwd-paper-v2`, `/usr/bin/skwd-wall-vk`, `/usr/bin/skwd-wall-scan`, `/usr/bin/skwd-wall-still`.
   - Systemd user service `skwd-walld.service` is inactive/disabled.
   - Output naming: `DP-3` on Hyprland matches `skwd-helm displays` output `DP-3`.
2. **`skwd-walld` lifecycle & CLI args:**
   - Strict argument validation (`platform.rs::validate_arguments`): accepts only `--version`, `-V`, `--diag`, `diag`, `--bug-report`, `bug-report`, `--wait-for-session`, `--debug`, `--image-optimize-worker`. Unknown args (even `--help`) exit with code 1.
   - Daemon runs an infinite tokio accept loop on `$XDG_RUNTIME_DIR/skwd-wall-v2/wall.sock` (mode 0600). Does not exit when idle unless `SKWD_WALL_AUTO_EXIT_MS` is set.
3. **Renderer & Layer-Shell stacking:**
   - For video playback on Wayland/Hyprland, `skwd-walld` spawns `/usr/bin/skwd-wall-vk` with `--persist` and stdin control pipe.
   - Default renderer layer is `"bottom"`, but `skwd-wall-core` reads `paper.wallpaperLayer` from `~/.config/skwd-wall-v2/config.json`. Setting `"paper": { "wallpaperLayer": "background" }` ensures `skwd-wall-vk` renders on `WlrLayer.Background` under matushell's desktop widgets (`WlrLayer.Bottom`).
   - Fullscreen auto-pause: `skwd-walld` uses `zwlr_foreign_toplevel_manager_v1` (`playback/fullscreen/wlr.rs`), which Hyprland natively implements. It automatically pauses video on monitors where a window is fullscreen.
4. **Wire protocol & events:**
   - Socket: `$XDG_RUNTIME_DIR/skwd-wall-v2/wall.sock`.
   - Subscribe: client sends `{"method":"subscribe","params":{},"id":...}`. Returns `{"id":..., "result":{"subscribed":true}}`. All subsequent events are pushed as `{"event": string, "data": any}`.
   - Video readiness: when `skwd-wall-vk` starts, it connects to `wall.sock` and sends `{"method":"paper.ready","params":{"pid":...},"id":0}`. Walld then publishes `skwd.wall.applied` and `skwd.wall.apply_result` (`{ "request_id": u64, "ok": bool, "output": string }`).
   - Stopping/pausing: `wall.set_paused { "paused": true, "output": "*" }` freezes rendering. When matushell is showing a static wallpaper, matushell's own window layer is 100% opaque, occluding anything underneath while walld is paused (0% GPU).

### Phase 1 — Go daemon subsystem `internal/skwd`

New package `backend/internal/skwd/`:
- `client.go`: NDJSON JSON-RPC client for `wall.sock` — request/response matching by `id`, event stream, `subscribe` on connect, exponential reconnect, `SKWD_WALL_V2_SOCK` override.
- `supervise.go`: spawn `skwd-walld` detached if socket absent after N probes (`exec.Command(...).Start()`, recorder pattern); monitor process liveness; never respawn-loop faster than 30s cooldown.
- `skwd.go`: `New(srv *server.Server)`; handlers:
  - `skwd.apply {path, output}` → `wall.apply {type:"video", path, output, mute:true, no_transition: ?}` (mute default: wallpapers are silent — mirror current behavior)
  - `skwd.setPaused {paused, output?}` → `wall.set_paused`
  - `skwd.stop {output}` → verified stop/unload verb from Phase 0
  - `skwd.status` → passthrough `wall.outputs` (+ walld running/socket state)
  - broadcast walld events to QML as `skwd.event` `{event, data}` (paper.ready/failed especially)
- Graceful degradation: every handler replies with an error object when walld is down; QML treats that as "not delegated".
- Tests: framing/encoding, request-id matching, handler param validation, fallback replies (`make test`).
- Wire into `main.go` + document actions in `.agents/docs/backend/ipc-protocol.md`.

### Phase 2 — Boot reconciliation + CLI

- On daemon start (after socket up): query `wall.outputs`; if applied wallpaper ≠ `MatusConfig.wallpaper.path` for animated paths, re-apply. If matus config points at a static, ensure walld is not rendering that output (stop verb).
- Optional: `matus skwd <verb>` CLI passthrough (apply/pause/resume/status) for debugging; note in `.agents/docs/backend/cli-reference.md`.

### Phase 3 — QML service layer

`MatusWallpaperService`:
- New concept `delegated(path)` = `isVideo(path) && liveAllowed() && walldAvailable` (service tracks availability from `skwd.status` / daemon connect state). GIFs excluded.
- Gating watchers: lock/idle/eco transitions → `MatusDaemonService.send("skwd.setPaused", {...})` (one consolidated signal handler; replaces `mediaActive`'s fullscreen term for delegated paths only — walld handles fullscreen itself).
- Keep: `previewUrlFor`, `thumbUrl`, `ensureThumb`, matugen hooks, carousel preview logic.
- Freeze/ignore: `ensurePlayable`, `playbackUrlFor`, `playableMap`, caps resolution — deleted in Phase 5 (keep compiling until then).

### Phase 4 — Wallpaper layers

- `AnimatedWallpaperLayer.qml` → repurpose into the delegated layer: poster Image + `WallpaperLayerLifecycle` + GIF branch stay; the `MediaPlayer`/`VideoOutput` component and `syncPlayable`/`playbackSource` plumbing are removed. Readiness: `layerReady` set on daemon `skwd.event` `paper.ready`-for-this-path (or `skwd.wall.applied`), cleared on `paper.failed`. Then poster fades out revealing walld's surface beneath.
- `WallpaperContent.qml`: `showCurrent()` — `liveTarget` for videos becomes "delegated": create the delegated layer (entrance anim over the old layer), keep `appliedLayer`/`currentLayer` contract identical so preview/rollback logic is untouched.
- Shell window: when any output is delegated and no still layer covers it, the wallpaper window must not occlude walld — make `color: "transparent"` and hide `baseColor` Rectangle for that window (per-screen decision inside `WallpaperContent`). ⚠️ Gotcha: transparent fullscreen surface compositing cost + the adaptive-contrast scrim interplay — see `.agents/docs/architecture/unified-shell.md` and measure.
- GIF path, still layers, preview layers: unchanged.

### Phase 5 — Removal

- Delete `AnimatedWallpaperLayer` video component remnants, `playbackSource`, `syncPlayable`.
- Delete `ensurePlayable`/`playbackUrlFor`/`playableMap` + animated caps resolution from `MatusWallpaperService` (keep `animatedMode` "static" semantics: static mode = never delegate).
- Backend: delete `internal/matugen/playable.go` + `animated.go` + their actions (check `ipc-protocol.md`, CLI references, and any Hub settings rows referencing proxy caps first).
- `grep -rn "QtMultimedia" quickshell/` must return zero hits. Confirm plugin no longer loads at runtime (statics/GIFs only).

### Phase 6 — Settings, docs, verification

- Settings Hub wallpaper page: no new required UI; consider an availability row ("skwd-walld: running/missing") in diagnostics only if trivial.
- Update docs: this file's status header (mark implemented + deltas), `.agents/docs/backend/ipc-protocol.md`, `cli-reference.md`, wallpaper architecture notes; run docs-writer skill for the non-obvious findings (paper layering, transparent-window pattern).
- Full lint suite: `make qml-lint`, `make lint`, `make test`, `make build`.
- Before/after resource measurement (same video, same machine) — record in this doc.
- Manual test checklist (user runs; never run test-shortcuts yourself):
  - boot with animated wallpaper set (walld cold start, poster bridges until paper.ready)
  - animated → animated change (transition, no flash of stale layer)
  - animated → static change (walld stopped for that output; parallax works on the static)
  - static → animated change
  - carousel preview over animated; cancel; apply
  - lock screen + unlock, screen off/on, eco-pause toggle (set_paused round-trips; walld resumes)
  - fullscreen app on each monitor (walld auto-pause; verify on Hyprland), multi-monitor mixed static+animated
  - monitor hotplug; walld killed → matushell degrades to poster + warning; walld restarted by daemon
  - `matus logs -f` clean of retries/spam

### Phase 7 — Definition of done

- `grep QtMultimedia quickshell/` → empty; shell RSS/VRAM re-measured and recorded.
- All gating scenarios above pass; fallback path proven by killing walld.
- Docs updated; no GPL code inside matushell (IPC-only boundary intact).

## 7. Risks / gotchas

- **Background-layer stacking**: matushell's wallpaper window and Paper's surface both live on the Background layer; stacking between clients is map-order dependent. The shell window must be truly transparent (color + no baseColor rect) when delegated, or walld is invisible. Test transparent-surface perf (no repaint churn) per `.agents/docs/constraints/performance.md`.
- **Transition double-animation**: shell poster crossfade + walld's own transition shader may stack. `no_transition` param exists on `wall.apply` — verify and likely set it.
- **Readiness signal fidelity**: `paper.ready` payloads must be matched to output+path, or the poster lifts too early (stale-wallpaper flash — the exact bug class fixed in the previous refactor; see git history of `AnimatedWallpaperLayer.qml`).
- **Output naming** (Hyprland vs wl_output names) — verify in Phase 0.
- **walld is beta**: expect API drift; the Go client should fail soft on unknown events/methods and log them.
- **Lockscreen handoff**: today the poster stays up on `lockPending`; with walld beneath, the WlSessionLock covers everything — verify no flash on lock. Pause on lock via `set_paused` still wanted (decode savings).
- **Eco/idle vs walld auto-pause interplay**: walld may pause for its own reasons; matushell's `set_paused(false)` on wake could fight it. Track `skwd.playback.status` if needed (verify verb).
- **Do not copy any skwd code** (GPL). Ideas and protocol: fine. Code: never.
