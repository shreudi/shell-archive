# System Services Integration Architecture
`Keywords: services, API, Pipewire, Bluetooth, UPower, Battery, Network, nmcli, Process, FileView, polling, rate-limiting, optimistic updates, IPC, wallpaper, matugen, yad, thumbnail cache, symlinks`

Matushell integrates with system services using a strict priority ladder. Native QML APIs and kernel file watchers are favored over spawning processes to prevent blocking the single-threaded QML event loop.

---

## 1. Integration Priority Ladder

```
1. Quickshell API    → Direct, reactive property bindings (Zero Process spawns, zero timers)
2. FileView          → Watch kernel files (/proc/*, /sys/*) via inotify (Zero polling timers)
3. Process (One-shot)→ Run CLI commands on-demand or as fire-and-forget writes
4. Process (Stream)  → Long-running CLI daemons with stdout collection
5. JavaScript Logic  → Parsing, mapping, and calculations inside QML thread
```

> **RULE:** Never spawn a `Process` or start a polling `Timer` if a native Quickshell API or a `FileView` watcher can achieve the same result.

---

## 2. Service-Specific Backends

### 2.1 Audio (`MatusAudioService`)
*   **Backend:** `Quickshell.Services.Pipewire` + `PwObjectTracker`.
*   **Rule:** Do not poll `wpctl`. Watch reactive properties on the default sink and default source.
*   **Write Pattern:** Direct property writes: `Pipewire.defaultAudioSink.audio.volume = value`.

### 2.2 Battery (`MatusBatteryService`)
*   **Backend:** `Quickshell.Services.UPower`.
*   **Properties:** Access `UPower.displayDevice` for percentage and state. Access per-device health via `UPower.devices`.
*   **Rule:** Do not parse `/sys/class/power_supply/` manually; use the native UPower API.
*   **Test Mode:** `TestMode` enum (`Off`, `Low`, `Normal`, `Charging`) toggled by flipping the single `property int testMode` line — mirrors the `MatusLogger.debug` pattern. While active, every public property serves static fixtures (percentage, charging, status, time remaining, health, presence) so the bar pill and PowerProfile popout can be styled on battery-less machines. The battery OSD ignores the service while active, and a startup warning logs when the mode is left on. The weather service mirrors this fixture pattern (`TestMode` enum: `Off`, `ClearDay`, `ClearNight`, `Clouds`, `Rain`, `Snow`, `Thunderstorm`, `Fog`) — while active its public current-condition properties serve static fixtures (same startup warning) so every weather consumer styles without live data; the hourly/daily forecast arrays keep serving live data.

### 2.3 Display Brightness (`MatusDisplayService`)
*   **Backend:** Sequential 3-tier hardware detection at startup:
    1.  `asdbctl` (Apple Studio Display via USB HID)
    2.  `ddcutil` (External DDC/CI monitors via I2C bus)
    3.  `backlight` (Internal laptop backlight via `/sys/class/backlight/`)
*   **Rule for Backlight:** Use `FileView` with `watchChanges: true` on the kernel brightness file. Do not poll.
*   **Rule for DDC/Apple Displays:** Read **once at startup**. Never poll `ddcutil` or `asdbctl` on a timer (I2C bus access takes 10-100ms and stalls the main thread).
*   **Write Pattern:** Use **optimistic local updates** (set local brightness instantly) and write in the background via `Quickshell.execDetached()`.
*   **DDC Rate Limiting:** Debounce DDC writes by 500ms to coalesce slider drags into a single write command.

### 2.4 Power Profile & CPU (`MatusPowerProfileService`)
*   **Backend:** 2-tier fallback:
    1.  D-Bus `org.freedesktop.UPower.PowerProfiles` (via `gdbus monitor` long-running Process)
    2.  sysfs `cpufreq` governors (via `pkexec cpupower` on-demand)
*   **Rule:** Watch CPU governor changes via `FileView` with `watchChanges: true` on the active governor path. Do not use polling timers.

### 2.5 Bluetooth (`MatusBluetoothService`)
*   **Backend:** Hybrid:
    *   `Quickshell.Bluetooth` API for adapter state, capability flags (`pairable`/`discoverable`), device enumeration, reactive paired/connected/name tracking (BlueZ DBus `PropertiesChanged` pushes), trust (`device.trusted = true`), connect/disconnect, and forget. Paired devices stay in `adapter.devices` with their real names while disconnected and even while the adapter is powered off — BlueZ only removes them on forget.
    *   `Process` running `bluetoothctl pair` **only to initiate pairing** — Quickshell's Bluetooth API has no pairing agent, so interactive PIN flows need bluetoothctl's agent.
*   **Rule:** Never poll `bluetoothctl devices Paired/Connected` — `device.paired`/`device.connected`/`device.name` are fully reactive. Expose filtered device lists as `ScriptModel`s with `comparisonMode: ObjectComparison.Identity` so delegates are reused (identity diffing) instead of rebuilt on every state change.
*   **Rule (bond gate):** One-shot `bluetoothctl pair` exits 0 even when bonding fails (e.g. the headset was not in pairing mode) — and can exit non-zero even when the bond landed (agent noise). Either way, after the pair process exits, poll `findDevice(addr).paired` (~8s cap) and only continue once BlueZ confirms the bond; exhausting the cap is the real failure signal. Otherwise you build `Trusted: yes / Paired: no` zombies whose connect attempts loop forever without linking profiles.
*   **Rule (pre-trust):** Set `device.trusted = true` natively immediately before every `connect()` (DankMaterialShell pattern). Trusted bonds reconnect automatically and authorize services without prompts — no `bluetoothctl trust` process stage needed.
*   **Rule (failure detection):** Native `connect()`/`disconnect()` report no errors to QML (only a log + optimistic state rollback). Detect failure by watching `stateChanged` revert to a settled state without a `connected` flip, plus a client-side timeout `Timer`. Devices routinely self-connect right after bonding — check `device.connected` before issuing the post-bond connect or quickshell logs an `is already connected` critical followed by a false timeout failure, and skip `connect()` while `state === Connecting` (quickshell logs an `already connecting` critical and ignores the call). The first post-bond `Connect()` can also fail transiently while BlueZ registers the fresh bond's profiles — optimistic state rolls back to Disconnected, surfacing an instant false failure that leaves the device "Saved". Allow up to three deferred reconnects with backoff (1s/3s/5s) for pair-originated connects before reporting failure.
*   **Rule (bare post-bond links):** Some devices answer a fresh bond with a bare ACL link (`connected: true`, zero profiles attached — no Pipewire sink/source ever appears) and drop it seconds later, leaving the device "Saved" despite the chain reporting success. quickshell refuses `connect()` on already-connected devices (`BluetoothDevice::connect` guards on `bConnected`), so the profileless link cannot be upgraded in place. Keep the pair operation open (~5s hold timer) after a self-connect and confirm the link survives before finishing — if it drops, run the normal trust+connect path inside the same operation.
*   **Rule (adapter capabilities):** BlueZ persists `Pairable`/`Discoverable` across restarts — a stored `Pairable: no` blocks headset-initiated pairing entirely (host invisible, incoming pairing refused). Force `pairable = true` whenever the adapter appears/enables, and lend `discoverable = true` only during scan windows (restored by stopDiscovery).
*   **Rule (discovery dedupe):** quickshell's `adapter.discovering` updates only via BlueZ `PropertiesChanged`, so rapid double-writes send duplicate `StartDiscovery()` calls that get `org.bluez.Error.InProgress`. Gate writes behind a `discoveryPending` latch cleared when `discovering` flips true (with a fallback timer covering StartDiscovery errors).

### 2.6 System Clock (`Clock.qml`)
*   **Backend:** `Quickshell.SystemClock`.
*   **Rule:** Do not use `new Date()` combined with a QML `Timer`. Bind directly to the `SystemClock.date` property. Specify appropriate precision (`Minutes` for the bar clock widget; `Hours` for date-only displays).

### 2.7 Wallpaper Management (`MatusWallpaperService`)
*   **Backend:** `Quickshell.execDetached()` for the thumbnail script (`scripts/internal/wallthumb.sh` → `magick`) and the resilience-symlink write; `MatusYadService.pick({ directory: true })` (one-shot `Process` wrapper around `yad --file`) for the wallpaper-folder picker, also used by `MatusFaceService.pickImage()` for the profile-picture picker. Color generation is delegated to `MatusMatugenService` (§2.11) — `applyWallpaper` holds any live preview palette first (§2.11's apply-time palette hold, prevents an old-color flash while the real recolor runs), then persists the path, updates the symlink, and calls its `recolor()`.
*   **Multi-directory model:** `MatusConfig.wallpaper.directories` (array) is the source of truth; `selectedDirectoryIndex` is ephemeral. `directoryModel` exposes `[{text, value}]` for `MatusSplitButton` (labels use the last two path segments). `addDirectory`/`removeDirectory`/`selectDirectory` mutate and persist.
*   **Rule:** Do not spawn `matugen` on a timer or poll wallpaper files. Recoloring is event-driven: `applyWallpaper`, `Theming.recolorRequested` (handled in §2.11), or the startup hook (§2.11's `maybeStartupRecolor`).
*   **Write Pattern (thumbnails):** djb2 hash of the absolute path (pure JS, zero spawns) keys the cache at `~/.cache/matushell/wallthumbs`. `ensureThumb` is fire-and-forget; `scripts/internal/wallthumb.sh` does an atomic `tmp → mv`. Wallpapers are write-once — `rm -rf` the dir to force regen.
*   **Resilience symlink:** `~/.config/matushell/current` (config artifact, not cache) lets external tools grab the last-used wallpaper without parsing `config.json`.
*   **Shared helpers:** `hashPath` (djb2 → base36), `shq` (POSIX single-quote escape), `resolvedPath`/`defaultPath`/`cleanPath`, and `cacheDir` live here; `MatusMatugenService` consumes them — do not duplicate them.

### 2.8 Resources (`MatusResourceService`)
*   **Backend:** Two-tier polling, merged to respect timer convergence (performance.md §3):
    *   **Fast path (2s):** `/proc/stat` (CPU deltas) and `/proc/meminfo` via `FileView` reloads — zero process spawns.
    *   **Slow path (5s, staggered):** ONE merged `sh -c` subprocess emitting both CPU temperature (`sensors`, first of `Package id 0` / `Tctl` / `Tdie`) and root disk usage (`df -k /`), separated by a `---` marker and parsed in a single `StdioCollector.onStreamFinished`.
*   **Properties:** `cpuUsage`, `memUsage`, `diskUsage` (int %), `cpuTemp` (int °C).
*   **Rule:** Do not split the slow-path metrics into separate processes or timers — one spawn per tick is the budget. If lm-sensors is missing or exposes no package sensor, warn once (`_sensorsWarned`) and leave `cpuTemp` at 0; never spam per-tick.
*   **Note:** Disk metrics (`diskUsage`/`diskHistory`) are currently unconsumed — the disk ring/card were retired in favor of GPU metrics — but collection stays intact for a future revival.

### 2.9 GPU (`MatusGpuService`)
*   **Backend:** Pure-QML port of caelestia's C++ `Gpu` plugin service (`plugin/src/Caelestia/Services/gpu.cpp`), extended with multi-GPU enumeration:
    *   **Detection (once at boot):** `nvidia-smi --query-gpu=index,name` answers → NVIDIA (one entry per GPU, key = nvidia-smi index); otherwise `/sys/class/drm/card*/device/gpu_busy_percent` files exist → generic (amdgpu/i915, one entry per DRM card, key = card name; names resolved per-card via one `lspci` spawn matched on the sysfs PCI slot); otherwise unavailable (warn once).
    *   **Selection:** `gpuList` (`[{key, name, slot}]`) feeds the Hub's "Monitored GPU" split-button row; the choice persists as `MatusConfig.bar.monitors.gpuSelection` (clamped read-side against the list). Switching flushes histories and re-polls immediately.
    *   **NVIDIA tick:** ONE `nvidia-smi --id=<key> --query-gpu=utilization.gpu,temperature.gpu` spawn.
    *   **Generic tick:** ONE merged `sh -c` spawn — the selected card's busy percent, a `---` marker, then the full `sensors` dump; GPU temp is parsed in JS with caelestia's label semantics (PCI-bus chips only; primary labels `temp<N>`/`GPU core`/`edge`; fallback `junction`/`mem`), scoped to the selected card's PCI slot via the libsensors `bus+device` chip suffix (e.g. `amdgpu-pci-0300`) with an all-PCI average as fallback.
*   **Polling:** 5s, kicked off after a 2500ms one-shot stagger so the spawn cycle stays phase-offset from the resource slow path (performance.md §3). A re-entrancy guard skips ticks while the previous query is still in flight (no process pileup).
*   **Properties:** `gpuUsage` (int %), `gpuTemp` (int °C), `gpuList`/`gpuCount`/`selectedIndex`/`selectedGpu`/`gpuName`, `gpuType` (`"nvidia"`/`"generic"`/`"none"`/`"detecting"`), `gpuAvailable`, plus 60-sample histories.

### 2.10 Network Usage (`MatusNetworkUsageService`)
*   **Status:** Dormant — no UI consumer since the SystemMonitor revamp dropped its network card. Kept unanchored (never instantiated, zero cost) for future re-wiring.
*   **Backend:** Pure-QML port of caelestia's C++ `NetworkUsage` plugin service (`plugin/src/Caelestia/Services/networkusage.cpp`). `FileView` reload of `/proc/net/dev` every 1s — zero process spawns. Sums rx/tx (fields 0/8) across all non-loopback interfaces; speeds are wrap-safe byte deltas over real elapsed milliseconds (robust against timer drift).
*   **Properties:** `downloadSpeed`/`uploadSpeed` (bytes/s), `downloadTotal`/`uploadTotal` (session-cumulative), `formatBytes`/`formatBytesRate` invokables (1024-threshold B/KB/MB/GB), and 61-sample speed histories — the one extra sample lets a scrolling graph slide the oldest point fully off-canvas before dropping it.
*   **Rule:** Do not split the poll into per-interface FileViews or add process spawns — one whole-file read + JS sum per tick is the budget.

### 2.11 Matugen (`MatusMatugenService`)
*   **Status:** Active — everything color generation in one service (the seam the future Go service migration will replace): the real recolor `Process` with the internal palette write, the live wallpaper color preview for the launcher carousel, the two background dry-run batches (scheme-type previews, source-color candidates + trios), and their per-wallpaper caches. Anchored by `MatusStartService` (JS-only references do not instantiate singletons, and every UI consumer lives behind the Hub loader — without the anchor, startup recolor and the `Theming.recolorRequested` handler would not exist until a first Hub open). Warmed further by the recolor-success hook (previews + source colors regenerate in the background after every successful recolor, boot included) and idempotent `ensureSchemePreviews()`/`ensureSourceColors()` kicks from the Style/ThemeSettings pages. Not page-lazy: `buildGeneratorCommand` reads `sourceIndex` unconditionally, so once instantiated (every boot, via the anchor) it is fully wired regardless of wallpaper state (harmless: every batch is gated on `wallpaperEnabled`/`useCustomGenerator`).
*   **Internal palette generation (no matugen template):** the matushell palette is NOT in the user's `matugen` config — the service owns it end to end. The default recolor command runs matugen with `-j hex --old-json-output`, which applies the user's *external* templates (hyprland, gtk, …) AND prints the full palette JSON dump on stdout (the dump happens before the dry-run check in matugen's main flow). `paletteFromDump` transforms `colors.<role>.<mode>` into the persisted shape (`colors.<mode>.<role>` + `current` = the dump's `default` entry, i.e. the resolved mode) and the service writes `~/.cache/matushell/colors.json` itself — strictly internal, external consumers must not read it. `Theming.qml` watches the file — no extra wiring. External `matugen image` runs no longer update shell colors (they still render the external templates); only matushell-initiated recolors write the palette. Real runs share stdout with template/`post_hook` chatter, so `paletteFromDump` slices the JSON object out (first `{` to last `}`) before parsing — dry-run runs print pure JSON.
*   **Live preview palette (launcher carousel):** `MatusWallpaperService.previewPath` (background preview) doubles as the color-preview trigger via the reactive `previewKey` binding (`path|mode|type|index`, empty when disabled/custom-generator, and for an applied-wallpaper target unless the carousel's live `previewSourceIndex` override points at a different index — see below). A dedicated `previewProc` runs one `matugen --dry-run … -j hex --old-json-output` for the previewed wallpaper at **its own** source-index override and hands the validated palette to `Theming.setPreviewPalette()` — an in-memory swap that re-renders the whole shell (caelestia-style), never a file write. Last-wins serialization mirrors `matugenProc` (snapshot compare + one re-run on drift), so carousel snaps never pile up and no debounce/cache is needed. Reverting is O(1): closing the launcher, Escape or scrolling back to the applied wallpaper sets the preview palette to null (see the apply hold below for the one exception). `updateAutoTheme` skips the persisted `colorScheme` sync while a preview palette is active — the previewed wallpaper's mode must not rewrite the user's preference.
*   **Live source-colour dry run (carousel ←/→):** with the applied wallpaper centered, the wallpaper carousel exposes the Hub picker's source-colour chooser as a dock on the centered card; ←/→ (or a swatch click) sets `previewSourceIndex` (never persisted, -1 = none), which makes `previewKey` yield an applied-wallpaper key and dry-runs the applied image at that index — the palette swaps live exactly like a wallpaper preview. The override is cleared on any carousel move (`previewPath` change), applied-wallpaper change, or preview stop, so it only survives while the carousel sits still on the applied card. Enter commits through `setSourceIndex` under the normal apply-time palette hold (hold before clearing, applied palette lands → seamless handoff); closing without Enter reverts. The dock highlight reads `previewSourceIndex` while set so the selected swatch tracks the previewed palette.
*   **Apply-time palette hold:** applying a wallpaper is a two-palette event: the preview palette is already live (a ~40ms dry-run), but the real recolor is a full matugen run — the user's own templates, `post_hook`s, and the failure-fallback retry can all stretch it well past the preview handoff. `applyWallpaper` therefore calls `holdPreview()` BEFORE clearing `previewPath`: `previewHold` makes `updatePreviewRun` keep the preview palette on the shell while the recolor runs, so the shell never flashes back to the OLD applied colors in between. The hold releases when the new applied palette actually lands (`Theming.appliedPalette` change — the moment the real colors are live, so the handoff is visually a no-op since preview and applied palettes are both thumb-derived); a 5s `previewHoldTimer` backstops failure paths (double recolor failure, palette write failure, custom generator that never writes) so stale preview colors can't stick around forever. Escape/close without applying never sets the hold — instant revert as usual. Re-entering the launcher mid-hold is safe: a fresh preview run takes over and the release re-evaluates the current key before touching anything (caelestia's `previewColourLock`/`pendingPreviewClear` guards the same race).
*   **Recolor:** event-driven only — `applyWallpaper`, `Theming.recolorRequested`, or `maybeStartupRecolor` (waits on `configLoaded` + `wallpaperEnabled` + `indexesSettled`, since the startup run must already apply a persisted source-index override). The singleton `Process` serializes overlapping calls via `onExited` — last-wins re-run if a newer path/mode queued while running (a live process ignores command rebinds; known gap: a scheme-type change arriving mid-run is silently dropped — marked `ponytail:` in code for the Go migration). No debounce (only adds latency). Custom generators substitute `$wallpaper`/`$mode`/`$output` and write the palette file themselves; the default command passes `--source-color-index <sourceIndex>`.
*   **Image resolution policy (thumb everywhere):** every matugen image run — recolor, live preview and both dry-run batches — routes through `cachedMatugenCommand`, which resolves the image to the 400px `wallthumbs` JPEG when it exists (shell-level `[ -f ]` fallback to the original until the async thumbnail materializes). matugen resizes every input to ≤128px internally (112px quantizer grid in `color.rs`, 128px thumb in `smart_scheme.rs`), so the thumbnail yields the same palette while skipping the full-res decode (~373ms → ~37ms measured). Routing EVERY run through one resolution is what guarantees the preview palette is exactly what applying produces — caelestia derives its scheme from a 128px thumb for the same reason. Consequence: palettes are thumb-derived — wallpapers colored under earlier full-res runs shift once on the first recolor after this change.
*   **Cache gotcha (`cachedMatugenCommand`):** matugen's image cache keys on image path + scheme type only — the source index is NOT part of the key, so a cache hit makes `--source-color-index` a silent no-op. Every shell-driven matugen run therefore clears the image's entries first (`rm … && exec` in one shell) — under both the original and thumbnail names, since the image arg is resolved dynamically. ponytail: always clearing forfeits matugen's cache for repeated runs of the same image; tracking the cached index would avoid it if the latency ever matters (thumb runs are ~40ms).
*   **Dry-run batches:** both run on a shared inline `DryRunBatch` (queue + `batchKey` staleness + drain on one reused `Process` per batch; items are opaque strings; failed runs are dropped and retried on the next ensure batch). Dry runs must use the user's matugen config — `-c /dev/null` hard-errors and a minimal TOML is accepted but measurably *slower* (~215ms vs ~65ms; the cost is image decode). One run yields **all modes**, so mode changes just re-index at read time via `Theming.currentTheme` (the resolved mode; `effectiveMode` can literally be `"smart"`). Per-run JSON is parsed in `onExited` (stdout stream always ends before exit) into a plain `property var` per performance rules; the drain re-kicks pending ensures via `Qt.callLater`.
*   **Trio roles differ by design:** source tiles show `[source, primaryContainer, surfaceContainer]`; scheme-type tiles show `[primary, primaryContainer, surfaceContainer]` — the source color is constant across scheme types, so it wouldn't reflect the type change in the preview. Failed/malformed runs degrade to fallbacks (hardcoded scheme swatch, source-only circle, empty state) with a warning log.
*   **Scheme previews cache:** `~/.cache/matushell/scheme-previews/<djb2-hash>-<source-index>.json` (~1KB per wallpaper+index; reuses `MatusWallpaperService.hashPath`/`cacheDir`). Written once per batch via `FileView.setText()` (async + atomic; creates parent dirs). Versioned (`version: 1`) — bump when stored roles change. No pruning — same write-once-wallpaper precedent as wallthumbs. An index override re-keys the cache (previews reset, next ensure re-runs all types at the new index); mid-batch changes abort via the `batchKey` staleness check.
*   **Source colors + trios cache:** `~/.cache/matushell/source-colors/<djb2-hash>.json` (versioned) — colors list, the scheme type the trios were generated for, and per-index trios `{"<i>": {"c": {dark, light}, "s": {dark, light}}}` (primaryContainer/surfaceContainer). Trios only load when the stored type still matches; a `matugenType` change drops them (`onTrioKeyChanged`) and the triggered recolor re-ensures regeneration. A `"-1"` sentinel run fetches `--show-source-colors` (one hex per line, most dominant first; pickable range 0–4) and expands into one dry run per missing index.
*   **Index overrides:** one map file `~/.cache/matushell/source-indexes.json` (`{"version":1,"indexes":{"<hash>":0-4}}`). Absent key = default 0, so an unmodified wallpaper always generates at index 0 while an explicit pick survives wallpaper switches (switching back restores it) and reboots. Selecting index 0 deletes the override. `setSourceIndex` writes the map (async `FileView.setText`) then recolors through the normal `Theming.recolorRequested` path. Clamped 0–4 at read.
*   **Gating:** both batches off when `wallpaperEnabled` is false or `useCustomGenerator` is on (custom commands bypass matugen types and own their flags).

### 2.12 Game Mode (`MatusGamemodeService`)
*   **Backend:** Coordinates shell states (DND, idle inhibit, shell-on-fullscreen, CAVA, wallpaper) plus one-shot `hyprctl eval` spawns that apply Hyprland overrides via `hl.config({...})` (Lua, per Hyprland's official example). Restore is a single `hyprctl reload` (eval'd overrides never survive a reload anyway).
*   **Dependency map:** Hardware Cursor is fully independent. Direct Scanout depends on Hardware Cursor + Disable Shell on Fullscreen.
*   **Decoupling:** `notifFullscreenPopups` and Game Mode share zero logic — popups follow the notification setting alone; fullscreen popup visibility may be affected by Disable Shell on Fullscreen hiding the shell (accepted tradeoff).
*   **Lock-and-restore architecture:** To prevent mid-game configuration inconsistencies and state desync, managed features (DND, keep awake, CAVA, wallpaper) are strictly locked while Game Mode is active. Direct modification surfaces (IPC calls via `checkIpcLock`, CC quick-action tiles via `checkOsdLock`, and Hub settings rows) are gated and rejected with descriptive warnings or OSD feedback. On disable, all stashed pre-gamemode states (`prevDnd`, `prevKeepAwake`, `prevCava`, `prevWallpaper`) are cleanly restored.
*   **Restart safety:** Stashed states + active flag live in a sidecar JSON (`gamemode-state.json` via `FileView` with `blockLoading: true`, restored on `onLoaded`); `configreloaded` re-applies Hyprland overrides while active. Preference rows in `GamemodeSettings` are locked while Game Mode is active (master toggle stays live) to prevent runtime conflicts with applied compositor overrides.

---

## 3. Keyboard & OSD Architecture
To prevent duplicate keypresses on laptop media keys (where `XF86Audio*` is handled natively by wireplumber, but brightness `XF86MonBrightness*` is not), the shell uses a split input architecture:

*   **Audio (Reactive):** Do not bind `XF86Audio*` keys in Hyprland. Let wireplumber handle the hardware change. `Osd.qml` watches `MatusAudioService` volume properties and reactively shows the OSD overlay.
*   **Brightness (Imperative):** Bind brightness keys in Hyprland to triggers that call `MatusDisplayService.setBrightness()` and immediately invoke the OSD.
*   **Slider Suppression:** Sliders in the Control Center call `suppressOsd()` on the service before modifying values. This suppresses the floating OSD overlay when the user is already looking at the slider.
*   **Startup Suppression:** A 2-second startup timer suppresses all OSD notifications to prevent false popups while services query initial hardware states.

---

## 4. Quick-Reference Decision Table

| Target Task | Integration Choice | Code Pattern |
|---|---|---|
| Read Audio Volume / Mute | **Pipewire API** | `Connections { target: Pipewire.defaultAudioSink.audio }` |
| Set Audio Volume / Mute | **Pipewire API** | `sink.audio.volume = val` |
| List Bluetooth Devices | **Bluetooth API** | `Bluetooth.defaultAdapter.devices` |
| Connect Bluetooth Device | **Bluetooth API** | `device.trusted = true` then `device.connect()` (reactive state) |
| Initiate Bluetooth Pairing | **Process (One-shot)** | `["bluetoothctl", "pair", addr]` (no pairing agent in QS API; verify bond via `device.paired` after) |
| Trust Bluetooth Device | **Native API** | `device.trusted = true` |
| Read Laptop Backlight | **FileView (watchChanges)** | `FileView { path: "/sys/class/backlight/..."; watchChanges: true }` |
| Set Backlight Brightness | **Process (One-shot)** | `Quickshell.execDetached(["brightnessctl", "s", val + "%"])` |
| Read DDC/Studio Display | **Process (One-shot)** | Query *once* at startup; store in local property |
| Set DDC/Studio Display | **Process (One-shot)** | `Quickshell.execDetached(["ddcutil", "setvcp", "10", val])` (500ms debounced) |
| Read Battery State | **UPower API** | `UPower.displayDevice.percentage` |
| Change Power Profile | **Process (One-shot)** | `Quickshell.execDetached(["busctl", "call", ...])` |
| Monitor Power Profile | **Process (Stream)** | `Process { command: ["gdbus", "monitor", ...]; stdout: SplitParser }` |
| Display Clock / Date | **SystemClock API** | `SystemClock { precision: SystemClock.Seconds }` |
| Retrieve Clipboard History | **Process (One-shot)** | `Process { command: ["cliphist", "list"] }` |
| Write to Clipboard | **Process (One-shot)** | `Quickshell.execDetached(["wl-copy"])` |
| Evaluate Math (Launcher) | **Process (One-shot)** | `Process { command: ["qalc", "-t", expr] }` (300ms debounced) |
| Pick Screen Color | **Process (One-shot)** | `Process { command: ["hyprpicker", "-a"] }` |
| Pick Wallpaper Folder | **Process (One-shot)** | `MatusYadService.pick({ directory: true }, cb)` (forces `workingDirectory: $HOME`, `--center --on-top`) |
| Pick Profile Picture | **Process (One-shot)** | `MatusFaceService.pickImage()` → `MatusYadService.pick({ preview: true }, cb)` then `cp` to `~/.face` and bump cache-bust ts |
| Pick OS Icon | **Process (One-shot)** | `MatusYadService.pick({ preview: true, fileFilter: "Images | *.png *.svg ..." }, cb)` → writes `MatusConfig.appearance.osIconPath` |
| Generate Wallpaper Thumbnail | **Process (One-shot)** | `Quickshell.execDetached([wallthumbScript, src, dest, size])` (atomic write, fire-and-forget) |
| Generate Color Scheme | **Process (One-shot)** | `Process { command: ["matugen", "image", path, "--json", "true"] }` (singleton, last-wins serial via `onExited`) |
