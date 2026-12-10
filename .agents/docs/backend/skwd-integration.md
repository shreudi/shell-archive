# skwd Integration (`skwd-walld` & `skwd-paper`)

<!--
Agent Navigation Card:
- Domain: External wallpaper stack integration — video wallpaper delegation, suite package map, Wallpaper Engine roadmap
- Primary Code Locations: `backend/internal/skwd/`, `quickshell/Services/MatusWallpaperService.qml`, `quickshell/Modules/Background/Wallpaper/`, `backend/cmd/matus/main.go` (`matus skwd`)
- Key Symbols: `skwd-walld`, `wall.sock`, `wall-proto`, `internal/skwd`, `ResolveSocketPath`, `EnsureSkwdConfig`, `Reconcile`, `MatusWallpaperService.delegated`, `wall-vk`
- Related Docs: .agents/docs/backend/architecture.md (§5 summary), .agents/docs/backend/ipc-protocol.md (§3.13 wire contract), .agents/docs/architecture/system-services.md (§2.23 QML service)
- Relevant Skills: backend-dev, code-structure, docs-writer
-->

## 1. Why this doc exists

The skwd suite is one of matushell's largest internal dependencies: it renders every wallpaper — stills, GIFs, and videos alike — owns half of the playback gating, and is the designated path to Wallpaper Engine scene support. This is the deep-reference doc for the integration; [architecture.md](architecture.md) §5 is the summary, [ipc-protocol.md](ipc-protocol.md) §3.13 is the wire contract, and this doc records all design decisions, architecture details, and runtime contracts.

The core trade, decided with the user and not up for relitigating: ALL wallpaper decode + render lives **out of process** in skwd's renderers, trading ~200 MB RSS and hundreds of MiB of in-shell VRAM (the deleted QtMultimedia path) for a supervised external daemon. Everything else — which wallpaper, which output, when it pauses — stays in matushell. Delegation is **type-agnostic and gated purely on parallax**: parallax off → walld renders everything; parallax on → the QML layer renders stills only (animated sources degrade to their poster frame).

## 2. The suite, package by package

Two AUR packages, two planes. matushell installs **both** and talks only to the deck side.

### 2.1 `skwd-deck-bin` — the control plane ("the brain")

| Component | Upstream description | Role in our integration |
| :--- | :--- | :--- |
| `skwd-walld` | Resident wallpaper service | The daemon we spawn, supervise, and proxy. Owns wallpaper state, the `wall.*` JSON-RPC API, playback watchers, and config persistence |
| `wall-proto` | JSON-RPC wire types for the skwd-wall resident | **The public contract.** Socket resolution, request/event envelopes, RPC catalog. Our client mirrors this crate's socket logic exactly |
| `skwd-wall-core` | Wallpaper orchestration core | State machine behind `wall.apply`/`wall.outputs`; also holds the playback watchers (fullscreen, other-audio) we deliberately do NOT duplicate |
| `skwd-config` | Shared config paths, atomic persistence, schema | Defines the `skwd-wall-v2` runtime namespace (config/cache/data dirs). `EnsureSkwdConfig` writes the file this crate reads |
| `skwd-helm` | Control client for Skwd Deck | Human CLI (`apply`, `pause`, `watch`, …). For manual probing only — it is a thin wall.sock client with no reconnect and no supervision |
| `skwd-wall-scan` | Transient media scanner and thumbnail helper | Spawned per-media by walld for decode/thumbnails (not by us — our thumbnails come from matugen's ffmpeg extraction) |
| `skwd-wall-effects` | Transient image-effects helper | Shader-effect pipeline (not used by matushell v1) |
| `skwd-steam` / `skwd-palette` / `wall-rules` | Steam Workshop, palette, rule crates | Unused by matushell v1; relevant to a future WE-scene workflow |

### 2.2 `skwd-paper-bin` — the render plane ("the muscle")

| Component | Upstream description | Role in our integration |
| :--- | :--- | :--- |
| `skwd-paper-v2` | Renderer manager (`paper-cli` crate) | Spawns/generation-tracks renderer processes, assigns outputs, signals readiness. Internal seam — walld drives it, matushell must not |
| `skwd-wall-vk` | Standalone Vulkan video and **scene** renderer | Renders live video **and animated GIFs** (no GIF wire kind — an animated GIF applies as `type: "video"` and vk plays it through its ffmpeg pipeline) on its own layer-shell surface beneath the shell |
| `skwd-wall-still` | Standalone Wayland shared-memory still renderer | Renders every delegated still (`type: "static"`; single-frame GIFs land here too, frozen) |
| `paper-control` | Renderer control, framing, readiness, and media contracts | The **internal** walld↔renderer protocol. Not a public contract; never build against it |
| `paper-scene` | Wallpaper Engine scene format parsing | **The future WE support.** Scene parsing + library audit — upstream capability exists, our integration does not (yet) |
| `paper-audio` | Shared cpal + ffmpeg audio playback | Renderer-side audio (we always apply with `mute: true`) |

Dependency direction is one-way: `matushell → walld (deck) → paper renderers`. walld supervises the renderers; we supervise walld. Two consequences worth internalizing: (1) our Game Mode kill takes the whole tree down in one process-group signal — full VRAM reclaim; (2) talking to paper directly would make matushell the brain — reimplementing state, watchers, and supervision against the suite's *internal*, unversioned seam. Never do it.

### 2.3 The naming hazard

The runtime namespace `skwd-wall-v2` (socket, config, cache, sqlite — see `wall-proto/src/socket.rs` and `skwd-config/src/environment.rs`) collides with the GUI client's name (`skwd-wall-v2` is also the picker GUI). It is upstream's namespace, hard-wired into walld's own resolution; matushell mirrors it verbatim (path + `SKWD_WALL_V2_SOCK` override) so one redirect moves helm and matushell together. Do not "fix" the name — see `ResolveSocketPath` in `backend/internal/skwd/client.go`.

## 3. Live process tree

```
matus (Go daemon, backend/internal/skwd)
  └── skwd-walld --wait-for-session          [skwd-deck-bin]  our supervised child (Setpgid group)
        ├── skwd-wall-vk DP-3 <video.mp4> …  [skwd-paper-bin] walld's child, per output/media (videos, animated GIFs, scenes)
        └── skwd-wall-still DP-3 <image.png> [skwd-paper-bin] walld's child, per output/media (delegated stills, frozen GIFs)
            (transient skwd-wall-scan helpers as needed)
```

The layer-shell surfaces of the renderers sit on the Wayland background layer beneath the shell; the shell's own `matushell:wallpaper` window unmaps while walld is presenting and re-maps (showing the poster frame) on every preview, parallax toggle, or failure path.

## 4. How the halves cooperate

Full details: Go side in [architecture.md](architecture.md) §5, wire contract in [ipc-protocol.md](ipc-protocol.md) §3.13, QML side in [system-services.md](../architecture/system-services.md) §2.23. The ownership matrix, because it is the invariant every change must preserve:

| Concern | Owner | Enforced by |
| :--- | :--- | :--- |
| Fullscreen, other-app audio pause | walld (built-in watchers, armed off-by-default) | `EnsureSkwdConfig` writes `playback.fullscreen = true`, `fullscreenScope = "display"` |
| Session lock, screen-off, eco/battery pause, window appearance pause, manual pause | matushell | QML `walldPlaybackPaused` → `skwd_set_paused`; re-asserted on every apply confirmation |
| Which wallpaper, which output | matushell | `Reconcile()` re-applies config on every walld (re)connect |
| Whether walld is resident at all | matushell | Non-delegated applied wallpaper (parallax/disabled) → unload: QML `syncWalldUnload`, Go `Reconcile`/`walldWanted`; `skwd_apply` respawns on demand. Previews and lock/screen-off/eco stay pause-only so resume is instant |
| Decode, render, VRAM | skwd-paper renderers | walld spawns/supervises; we group-kill walld |

Two structural rules with teeth:

1. **Shell-owned pause**: the Go side never unpauses. A walld crash + respawn must never leave video decoding behind the lock — QML re-asserts gating on `skwd_apply_reply`, `skwd_wall_applied`, and reconnect (`skwd_status` → `syncWalldPause`).
2. **The surface never unmaps over a dead walld**: every failure path (missing binary, socket death, failed apply) re-maps the QML surface with the extracted poster frame (`walldDegraded`, `walldConnected` drop). Black desktop is the bug class this integration must never ship.

## 5. Go internals map (`backend/internal/skwd/`)

| File | Responsibility | Key symbols |
| :--- | :--- | :--- |
| `client.go` | NDJSON JSON-RPC client: single-write framing, id-correlated in-flight map, event routing, 2s reconnect poll (nudgeable for on-demand spawns), socket write-error cleanup triggering reconnect, bounded reads (8MB line cap) | `ResolveSocketPath`, `Call`, `Nudge`, `readLoop`, `handleLine`, `failInFlight` |
| `supervise.go` | Spawn/supervise walld: discovery, config arming, renderer env (`SKWD_VK_DEVICE=discrete`, `SKWD_VK_SCENE_SHM=1`, battery scene clamps — see §7.6), 30s respawn cooldown, single-Wait ownership with waitDone channel, process-group SIGTERM→SIGKILL, unload suppression, cooldown-bypassing restart for power-state env swaps. Power state is shell-reported (UPower via `skwd_battery`); the daemon keeps no battery sensor of its own | `NewSupervisor`, `EnsureSkwdConfig`, `EnsureRunning`, `walldEnv`, `SetBatteryMode`, `SceneEnvStale`, `Restart`, `StopTemporarily`, `Resume`, `killChild` |
| `reconcile.go` | Config-as-source-of-truth on every walld connect: parallax off → apply (any type); parallax on or disabled → full unload (pause fallback for an external walld); 5s recent apply dedupe | `Reconcile`, `walldWanted`, `readMatusConfig`, `cleanPath`, `unloadWalld` |
| `classify.go` | Wire-kind classification for `wall.apply` — upstream does NO extension auto-detect on the apply path, so the kind is always explicit. Animated vs single-frame GIFs decided by a ≥2-frame content probe (mirrors upstream `animated_gif` without decoding pixels) | `wallpaperType`, `isAnimatedGIF`, `wallKindStatic`, `wallKindVideo` |
| `transitions.go` | Dynamic transition discovery: canonical 7-family catalog (`wall-proto` aligned), `skwd-paper-v2 transitions` CLI probe for studio presets, label formatting | `CanonicalFamilies`, `DiscoverTransitions`, `GetTransitionsCatalog`, `FormatShaderLabel` |
| `skwd.go` | IPC surface + event fan-out + boot spawn gate + flat outputs unwrapping for status | `registerHandlers` (`skwd_apply`/`skwd_set_paused`/`skwd_battery`/`skwd_stop`/`skwd_shutdown`/`skwd_resume`/`skwd_status`/`skwd_transitions` + aliases), `handleApply` (derives type, clears unload suppression, spawns on demand, waits out the boot), `handleBattery` (power-state env swap), `currentWEScene`, `walldWantedByConfig`, `handleWalldEvent` → `skwd_wall_*` broadcasts |
| `types.go` | Wire types, errors, video-extension table (sync with QML `animatedExtensions` minus gif) | `Request`/`Response`/`Event`/`RPCError`, `videoExtensions` |

CLI wrapper: `matus skwd status|pause|resume|apply|stop|start` (`backend/cmd/matus/main.go`) — `stop`/`start` are the unload/respawn pair (VRAM reclaim); `pause`/`resume` are playback-only. Applies use an extended 15s deadline to accommodate cold walld boot.

Wire-kind notes from upstream source (wall-proto / paper-control): accepted kinds are exactly `static | video | we` — there is no GIF kind; animated GIFs ride `video` (ffmpeg pipeline), single-frame GIFs `static` (frozen frame). Transitions: applies are instant by default (`no_transition: true` — an absolute veto at every upstream layer); Hub picker applies instead send `transition: true` + `transition_shader` from `skwdTransition` (`transition: true` forces ON even when walld's config disables transitions or runs performance mode; unknown shader names degrade to plain fade upstream, never an error). Stills transition via a temporary wall-vk overlay; `wall.set_paused` is a clean no-op for stills, so the uniform pause re-assert stays type-agnostic. Always send `notify: false` — walld would otherwise drive its own matugen pass over matushell's.

## 6. QML internals map

| File | Responsibility |
| :--- | :--- |
| `MatusWallpaperService.qml` | Decision + gating: `delegated()` (enabled ∧ no parallax — type-agnostic), `walldRendering` (surface-visibility contract: connected ∧ render-ready-or-pending ∧ no preview), dynamic transition catalog (`skwdTransitionCatalog` / `effectiveSkwdTransitions`, `skwdFamilyFor`, `skwdShadersInFamily`, `setSkwdFamily`), `syncWalldPause`, `syncWalldUnload` (unload unless the applied wallpaper delegates), apply/pause/stop/resume wrappers over `MatusDaemonService.send`. Holds the preview through an apply until walld confirms it, so the swap happens beneath the hidden surface |
| `WallpaperContent.qml` | Fallback + parallax renderer: parallax stills (real file, pan applies), carousel previews (poster frames with configurable preview transitions), and the failure fallback — whenever `walldRendering` drops (walld dead/degraded/preview/parallax) the surface re-maps over the poster; animated sources never decode in-shell; 350ms settle timer unmaps surface after render readiness |
| `WallpaperLayerLifecycle.qml` | Entrance and exit crossfade/scale/translate animations for layered wallpaper images; superseded layer retirement timers |
| `WallpaperSettings.qml` | Style subpage settings: contextual apply transition selector showing either QML transitions (`transition`) or two-tier skwd family + effect split buttons (`skwdTransition`) based on delegation; live preview toggle (`livePreview`); preview transition selector (`previewTransition` — None, Fade, Zoom in, Zoom out, Slide, Random) for launcher carousel browsing; live wallpaper pause controls (`pauseOnWindow`, `pauseOnBattery`); parallax toggles and zoom depth |
| `WallpaperPickerView.qml`, `WallpaperEngineView.qml` & `WallpaperView.qml` | Hub wallpaper picker (`quickshell/Modules/Hub/WallpaperPicker/`) and Drawer launcher carousel (`quickshell/Modules/Drawers/Launcher/Views/WallpaperView.qml`): dynamically exclude/block animated wallpapers when parallax is active; Hub picker applies with transitions (`useTransition: true`), while carousel applies with transitions only when `livePreview` is disabled (`!livePreview`); carousel scrolling drives direction-aware preview transitions via `MatusWallpaperService.startPreview` when `livePreview` is enabled |

## 7. Wallpaper Engine Integration

Wallpaper Engine workshop items (both native scenes and videos) are integrated and rendered out-of-process via `skwd-walld` and `skwd-wall-vk`.

### 7.1 Workshop Content & Discovery
- **Location**: Installed workshop content defaults to `~/.steam/steam/steamapps/workshop/content/431960` (AppID 431960, with fallback check for `~/.local/share/Steam/steamapps/workshop/content/431960` or `STEAM_WORKSHOP_DIR`).
- **Scanning**: The Go daemon scans the workshop content directory (`ScanWEItems` in `backend/internal/skwd/we.go`), reading `project.json` in each workshop ID directory (`title`, `type` ["scene" | "video"], `preview`, `file`, `video_file`). Non-numeric directory names are strictly ignored so corrupted or temporary directories cannot break `classify.go` wire classification.
- **Path Sanitization (`SafeItemJoin`)**: Relative file references in `project.json` (`preview`, `file`) are sanitized via `SafeItemJoin`, which uses `filepath.EvalSymlinks` on both the workshop root and the candidate target to guarantee that symlinks cannot escape the workshop directory into `/etc`, `~/.ssh`, or other filesystem locations.
- **IPC Action**: `skwd_we_list` / `skwd.we_list` returns the catalog to Quickshell clients (`skwd_we_list_reply`), which populates `MatusWallpaperService.weItems`.

### 7.2 Wire Contract (`wall.apply`)
- When applying a Wallpaper Engine item:
  - Wire type is `type: "we"`.
  - Required identifier is `we_id: "<workshop_id>"` (e.g. `"1250971693"`).
  - Optional `path` carries the item directory.
  - Upstream `skwd-walld` examines `project.json`: scenes dispatch to `skwd-wall-vk` with `--scene <dir>`, while video items dispatch to `skwd-wall-vk` with the resolved video file path.
- In `backend/internal/skwd/`:
  - `IsWallpaperEngine(path)` recognizes `we:<id>`, `project.json` files, and workshop directories.
  - `ExtractWeID(path)` extracts the numeric ID.
  - `handleApply` and `Reconcile` automatically populate `type: "we"` and `we_id` on `wall.apply`.
- **Config Preservation in `EnsureSkwdConfig`**: `EnsureSkwdConfig` in `supervise.go` checks `cfg.Wallpaper.WeWorkshopDir` before falling back to `DefaultWorkshopDir()`, and never overwrites an existing valid `paths.steamWorkshop` in `skwd-wall-v2/config.json`.

### 7.3 Palette & Thumbnails (`matugen`)
- `matugen.go` resolves target paths via `skwd.ResolveWEPreview`: checks `project.json` preview entry (`preview.gif` / `preview.jpg` / `preview.png`), or cached thumbnails from `~/.cache/skwd-wall-v2/we-thumbs/<we_id>.webp`.
- Resolution is deduplicated in `skwd.ResolveWEPreview` so `matugen` shares the same symlink evaluation, directory fallback, and custom workshop path resolution as the rest of the shell.
- Frame extraction is bypassed for WE items since static/GIF preview assets already exist.
- Card thumbs are skwd 640 `thumbs/`/`video-thumbs/` (recomputed from library-relative names); matugen uses `thumbs-sm/` 240 (`vid--`/`we--` prefixes) via `skwd.ResolveThumbSM`. `EnsureSkwdConfig` syncs `library.folders` from `MatusConfig` so every wallpaper dir is scanned. Fullscreen posters stay local (`wallposters/<hash>_poster.jpg`, frame 0, capped to primary long side).

### 7.4 Gating & Parallax
- In accordance with the core architecture, Wallpaper Engine wallpapers **only render when parallax is disabled** (`!MatusConfig.wallpaper.parallaxEnabled`).
- Under parallax, `WallpaperEngineView.qml` presents an informative banner with a direct "Disable Parallax" toggle, and `WallpaperContent.qml` gracefully degrades to the preview poster frame.

### 7.5 Steam Workshop Browser (`skwd-steam` helper)
The Hub wallpaper picker's Wallpaper Engine tab hosts a two-mode surface: **Installed** (local library grid from §7.1) and **Workshop** (search + subscribe against the live Steam Workshop).

- **Dependency:** `skwd-deck-steamworks-bin` (binary `skwd-steam`, resolved via `$SKWD_STEAM_BIN`, sibling lookup, then `$PATH`). Included in `install.sh` under `CORE_AUR_PACKAGES`. It communicates with the native Steam client via `steamworks::Client::init_app(431960)`, requiring Steam to be running and signed into an account owning Wallpaper Engine.
- **Availability Probing (two distinct states):** Capability and connectivity are tracked separately and gate different UI classes:
  - `steamAvailable` — static capability: the `skwd-steam` binary exists, reported by the daemon in `skwd_status` as `steam_helper: true/false`. Both `handleStatus` and `handleWalldStateChange` include `steam_helper` so that walld reconnect events cannot clobber the availability state. Gates query-initiating controls (workshop search field, sort, pagination) — a failed query doubles as the retry/probe that re-establishes connectivity, so these must stay enabled while the helper exists.
  - `steamConnected` — dynamic connectivity: a probe reply (`skwd_we_inventory_reply` / `skwd_we_search_reply`) actually reached the live Steam client. The inventory probe is the Installed tab's connectivity check (it previously only logged failures); it runs at daemon connect, on Wallpaper Engine provider/mode tab switches, and on both Refresh buttons. Gates commit actions (subscribe/unsubscribe) that would silently fail without Steam.
  - `MatusWallpaperService.refreshStatus()` re-queries status on provider and mode tab switches.
- **Backend bridge (`backend/internal/skwd/steam.go`):** Go executes the helper per operation with walld-matching timeouts (search 25s, inventory 8s, unsub 30s, download 30m):
  - `skwd-steam search '<json>'` → `skwd_we_search` / `skwd_we_search_reply` (results annotated with `subscribed`/`installed` via an `inventory` probe).
  - `skwd-steam inventory [ids...]` → `skwd_we_inventory` / `skwd_we_inventory_reply`.
  - `skwd-steam <id>` (subscribe+download) → `skwd_we_subscribe`; stdout NDJSON progress lines are relayed verbatim as `skwd_we_download` broadcasts; per-id in-flight dedup in the service.
  - `skwd-steam unsub <id>` → `skwd_we_unsubscribe` (exit-status contract).
- **QML state (`MatusWallpaperService`):** `steamAvailable`, `steamConnected`, `steamOfflineMessage` (canonical Steam-unreachable text, reused by `cleanSteamError` so QML never string-matches helper errors), `weSubscribed` (id → true), `weSearchResults`/`weSearchPage`/`weSearchError`, `weDownloads` (id → `{status, progress, message}`) with `weDownloadActiveCount`/`weDownloadErrorCount` strip counters. Download events are throttled to whole-percent changes before property reassignment to protect the 8ms frame budget.
- **Workshop UI (`WallpaperEngineView.qml` & `WallpaperWorkshopCard.qml`):**
  - Workshop search field (400ms debounce, Enter = immediate), ranking split button (Trending / Top Rated / Newest / Most Subscribed / Recently Updated → `query_type` 3/0/1/9/21), pagination prev/next, Refresh button, and aggregate download status strip.
  - Result cards (`WallpaperWorkshopCard`): remote `preview_url` thumbnails (`cache: false`, bounded `sourceSize`), installed `check` badge, subscribed `cloud_done` badge, hover action overlay (`Subscribe` / `Unsubscribe` / `Apply`).
  - **Live Wavy Progress Overlay**: When downloading or unsubscribing (`wsCard.isBusy`), a full-card frosted scrim (`Theming.surface` 72% alpha) displays a centered `MatusCircularProgress` (`type: MatusCircularProgress.Type.Wavy`, thickness 4, primary indicator color) with the live integer percentage inside (`contentItem: MatusText`) and the status message below.
  - **Card Pointer Routing**: The card-click `MouseArea` sits behind the action buttons in z-order (`enabled: wsCard.isInstalled && !wsCard.isBusy`) so action buttons receive clicks cleanly without event starvation.
- **Installed Library UI (`WallpaperEngineView.qml`):**
  - Clicking any card applies it and marks it selected (`root.currentSelectedWeItem`) with a 2px `Theming.primary` border.
  - Unsubscription is managed via a dedicated `Unsubscribe` button next to `Refresh` on the toolbar (styled with `Theming.errorContainer`), rather than hover chips on the thumbnail. It is `visible` (not merely disabled) only while `steamConnected` — unsubscribing requires the live Steam client, so the action is meaningless without it.
  - Clicking `Unsubscribe` displays `MatusConfirmPopup.qml` with the wallpaper title and destructive confirmation before dispatching `MatusWallpaperService.unsubscribeWorkshop()`.
- **Pointer Velocity Tracker Protection (Gotcha 14)**:
  - To prevent Qt's `QQuickMouseArea::itemChange(ItemVisibleHasChanged)` from synthesizing epoch-seconds timestamps when hover buttons materialize under a stationary cursor, full-surface hover sinks (`MouseArea { anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton; z: 0 }`) are embedded at the base layer of `WallpaperWorkshopCard`, `weThumbMouse`, and the page-level `bodyChildren`.
- **Steam-down behavior:** Empty-state text and destructive actions key off `steamConnected`, not `weSearchError` — the error string only exists after a search attempt (the Installed tab never runs one) and gating on display text means substring-matching. The Workshop empty state shows `steamOfflineMessage` whenever no probe has confirmed Steam, with `weSearchError` demoted to genuinely-other failures. Search replies flip `steamConnected` false only on that offline error (transient helper failures leave the last known state untouched); the inventory probe flips on any failure since all its error paths mean "connection unconfirmed". The workshop card's Subscribe/Unsubscribe hover action hides under the same flag, so stale results cannot offer actions after Steam dies mid-session.

### 7.6 Scene Rendering Policy (GPU pinning + battery clamps)

WE scene items render through `skwd-wall-vk`'s scene pipeline, which upstream tunes via environment variables and a renderer policy. Matushell controls it entirely through **walld's inherited environment** — upstream spawns renderers with full env passthrough (no `env_clear`) and, as long as config `performance.gpuDevice` stays at its default `"auto"` (it only accepts `uuid:<hex>` values anyway), walld never overrides these keys on the apply path:

- **`SKWD_VK_DEVICE=discrete`** (always): scene auto-pick prefers the compositor-matching/low-power device, i.e. the iGPU on hybrid systems — heavy scenes there crash Hyprland. `discrete` pins the dGPU on AC; when the dGPU is absent (powered off on battery), upstream falls back to automatic selection with a warning, never an error. Only `skwd-wall-vk` reads this; the still renderer ignores it.
- **`SKWD_VK_SCENE_SHM=1`** (always): scene presenters allocate shared-memory Wayland buffers instead of the DMA-BUF path.
- **`SKWD_VK_PRESENT=shm`** (always): the video/transition-still path reads its **own** shm switch (`dmabuf_present.rs`); `SKWD_VK_SCENE_SHM` does not cover it. Cross-GPU dmabufs from `skwd-wall-vk` abort Hyprland outright on hybrid laptops — the compositor (Intel/Mesa) dies in its per-frame fence flush (`CEGLSync::create` → `dri_create_fence_fd`) while synchronizing NVIDIA-rendered imported buffers (wall-vk never uses explicit sync; the fences are Vulkan external semaphores on the dGPU). Every wall-vk presenter is therefore forced onto shared-memory buffers, matching the scene policy; the cost is one CPU copy per frame on wallpaper content.
- **Battery scene clamps** (`SKWD_VK_SCENE_MAX=1280`, `SKWD_VK_SCENE_FX=4`, `SKWD_VK_FX_PASSES=4`): the same knobs `skwd-paper-v2 apply --manifest`'s `policy.scene` (max_dimension / max_effect_chains / max_effect_passes) maps to. These survive only outside walld's own performance mode — walld explicitly sets them per scene spawn **only** when `paper.performanceMode` (or battery + `performance.batteryWallpaperPerformance`) is on, and its constants (2048/4/8) would override ours. Do not enable `performance.batteryWallpaperPerformance`; the explicit envs are the mechanism. The scene fps cap needs no work: walld always sets `SKWD_PAPER_WE_FPS` from `weRender.fps` (default 30). The whole battery scene policy — clamps and particles — is gated by the matushell toggle `wallpaper.optimizeScenesOnBattery` (default on): toggle off means the scene env is identical on AC and battery.
- **Particles:** `SKWD_PAPER_WE_DISABLE_PARTICLES` cannot be injected via env (walld unconditionally overrides it from config `weRender.disableParticles`). While the toggle is on, `EnsureSkwdConfig` battery-conditionally writes `weRender.disableParticles` (true on battery, false on AC); toggling off releases the key back to enabled. Every `skwd_battery` sync re-runs `EnsureSkwdConfig` so the config never lags the toggle, and the toggle itself sends `refresh: true` to restart walld immediately — no shell reload needed for the running scene.

**Why not `skwd-paper-v2 apply --manifest`?** That CLI submits to the `skwd-paper-v2 serve` daemon — a *separate* renderer manager. walld spawns scene renderers itself (skwd-wall-core `launch.rs`) and never routes through paper-v2's daemon; driving it from matushell would fork renderer supervision against the ownership split (§2.2). The passthrough envs above reach the identical renderer code paths (`SKWD_VK_SCENE_MAX` etc. are the exact envs upstream's policy structs map to).

**Power-state swaps (`skwd_battery` action):** env is fixed at spawn, so a mid-session AC↔battery flip restarts walld. Battery state has a single source: QML's `MatusBatteryService` (UPower, the same signal that drives `ecoPauseActive`) — QML (`syncWalldBattery`, sent on battery status/presence changes, on `walldPlaybackPaused` flips, and on walld connect) reports `{on_battery, paused}`; the daemon only does spawn-state bookkeeping (`SetBatteryMode` → `SceneEnvStale` → `Supervisor.Restart`, a cooldown-bypassing kill+respawn; boot reconciliation re-applies the wallpaper, QML re-asserts pause on the apply confirmation). The restart fires only when ALL hold: walld connected, walld binary available (`IsAvailable`), delegation active (`walldWantedByConfig`: wallpaper enabled, parallax off, non-empty path), unsuppressed, **not paused** (a paused wall would flash the poster for nothing — the next sync after unpause converges), the persisted wallpaper is a **WE scene** (`currentWEScene`, scene-only env keys), and the running walld was spawned under the other power source (`SceneEnvStale`). Until the first QML sync after a daemon boot the daemon assumes AC, so a boot-on-battery may spawn once unclamped and converge via the sync-triggered restart. A walld adopted by a restarted matus daemon (no supervised `cmd`) is never considered stale — its env persists until the next natural respawn. Note an adopted walld carries **no matushell GPU pins** (its original parent's env wins), which is the crash-prone configuration on hybrid; the supervisor logs a one-time warning on adoption (latch cleared by the next owned spawn), and the remedy is `pkill skwd-walld` so the respawn path takes over with pins.

## 8. Verification & debugging 

- **Tests**: `cd backend && go test ./internal/skwd/` — the test suite covers reconnect, reconciliation branches (still/GIF/video delegation, parallax unload, recent apply dedupe), GIF content-probe classification, malformed input, handler replies, spawn-vs-unload races (`TestEnsureRunning_SpawnVsUnloadRace`), mid-flight socket drops, and status output unwrapping. Run with `-race` when touching supervision: the single-Wait ownership rule exists because `-race` caught the original double-`Wait` bug.
- **Manual probing**: `skwd-helm` (upstream CLI) against the same socket — `skwd-helm status`, `skwd-helm watch` (raw event stream), `skwd-helm apply <file>`. `matus skwd status` is the shell-side view.
- **Live tree**: `pgrep -af skwd` should show `walld --wait-for-session` and its per-output `wall-vk` / `wall-still` children.
- **Upstream source**: `~/.opensrc/repos/github.com/liixini/{skwd-deck,skwd-paper}/main` (fetch via `npx opensrc`). Trust `wall-proto` source and our wire doc (`ipc-protocol.md`) for exact wire schemas.
