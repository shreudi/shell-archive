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
*   **Test Mode:** `TestMode` enum (`Off`, `Low`, `Normal`, `Charging`) toggled by flipping the single `property int testMode` line — mirrors the `MatusLogger.debug` pattern. While active, every public property serves static fixtures (percentage, charging, status, time remaining, health, presence) so the bar pill and PowerProfile popout can be styled on battery-less machines. The battery OSD ignores the service while active, and a startup warning logs when the mode is left on.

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

### 2.7 Wallpaper & Color Generation (`MatusWallpaperService`)
*   **Backend:** Hybrid:
    *   Singleton `Process` running `matugen` (or a user-supplied custom generator via `useCustomGenerator`/`wallpaperGenerator`).
    *   `Quickshell.execDetached()` for the thumbnail script (`scripts/wallthumb.sh` → `magick`) and the resilience-symlink write.
    *   `MatusYadService.pick({ directory: true })` (one-shot `Process` wrapper around `yad --file`) for the wallpaper-folder picker, also used by `MatusFaceService.pickImage()` for the profile-picture picker.
*   **Multi-directory model:** `MatusConfig.wallpaperDirectories` (array) is the source of truth; `selectedDirectoryIndex` is ephemeral. `directoryModel` exposes `[{text, value}]` for `MatusSplitButton` (labels use the last two path segments). `addDirectory`/`removeDirectory`/`selectDirectory` mutate and persist.
*   **Rule:** Do not spawn `matugen` on a timer or poll wallpaper files. Recoloring is event-driven: `applyWallpaper`, `Theming.recolorRequested`, or the startup hook (`maybeStartupMatugen`, guarded by `startupMatugenDone`).
*   **Write Pattern (matugen):** The singleton `Process` serializes overlapping calls via `onExited` — last-wins re-run if a newer path/mode queued while running. No debounce (only adds latency). matugen writes `~/.cache/matugen/quickshell.json`, which `Theming.qml` watches — no extra wiring. Custom generators substitute `$wallpaper`/`$mode`/`$output`. The default command passes `--source-color-index <MatusSourceColorService.activeIndex>` (default 0; see §2.12), and the startup run waits on the overrides map being settled before firing. Default matugen invocations go through `cachedMatugenCommand()` — see the cache gotcha (§2.12 / gotchas) for why every shell-driven matugen run clears the image's cache entries first.
*   **Write Pattern (thumbnails):** djb2 hash of the absolute path (pure JS, zero spawns) keys the cache at `~/.cache/matushell/wallthumbs`. `ensureThumb` is fire-and-forget; `wallthumb.sh` does an atomic `tmp → mv`. Wallpapers are write-once — `rm -rf` the dir to force regen.
*   **Resilience symlink:** `~/.config/Matushell/current` (config artifact, not cache) lets external tools grab the last-used wallpaper without parsing `settings.json`.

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
    *   **Selection:** `gpuList` (`[{key, name, slot}]`) feeds the Hub's "Monitored GPU" split-button row; the choice persists as `MatusConfig.barMonitorGpuSelection` (clamped read-side against the list). Switching flushes histories and re-polls immediately.
    *   **NVIDIA tick:** ONE `nvidia-smi --id=<key> --query-gpu=utilization.gpu,temperature.gpu` spawn.
    *   **Generic tick:** ONE merged `sh -c` spawn — the selected card's busy percent, a `---` marker, then the full `sensors` dump; GPU temp is parsed in JS with caelestia's label semantics (PCI-bus chips only; primary labels `temp<N>`/`GPU core`/`edge`; fallback `junction`/`mem`), scoped to the selected card's PCI slot via the libsensors `bus+device` chip suffix (e.g. `amdgpu-pci-0300`) with an all-PCI average as fallback.
*   **Polling:** 5s, kicked off after a 2500ms one-shot stagger so the spawn cycle stays phase-offset from the resource slow path (performance.md §3). A re-entrancy guard skips ticks while the previous query is still in flight (no process pileup).
*   **Properties:** `gpuUsage` (int %), `gpuTemp` (int °C), `gpuList`/`gpuCount`/`selectedIndex`/`selectedGpu`/`gpuName`, `gpuType` (`"nvidia"`/`"generic"`/`"none"`/`"detecting"`), `gpuAvailable`, plus 60-sample histories.

### 2.10 Network Usage (`MatusNetworkUsageService`)
*   **Status:** Dormant — no UI consumer since the SystemMonitor revamp dropped its network card. Kept unanchored (never instantiated, zero cost) for future re-wiring.
*   **Backend:** Pure-QML port of caelestia's C++ `NetworkUsage` plugin service (`plugin/src/Caelestia/Services/networkusage.cpp`). `FileView` reload of `/proc/net/dev` every 1s — zero process spawns. Sums rx/tx (fields 0/8) across all non-loopback interfaces; speeds are wrap-safe byte deltas over real elapsed milliseconds (robust against timer drift).
*   **Properties:** `downloadSpeed`/`uploadSpeed` (bytes/s), `downloadTotal`/`uploadTotal` (session-cumulative), `formatBytes`/`formatBytesRate` invokables (1024-threshold B/KB/MB/GB), and 61-sample speed histories — the one extra sample lets a scrolling graph slide the oldest point fully off-canvas before dropping it.
*   **Rule:** Do not split the poll into per-interface FileViews or add process spawns — one whole-file read + JS sum per tick is the budget.

### 2.11 Scheme Type Previews (`MatusSchemePreviewService`)
*   **Status:** Active — anchored by `MatusWallpaperService`'s recolor-success hook (previews warm in the background after every successful recolor, boot included), plus an idempotent `ensure()` from `ThemeSettings` on page open as safety. Deliberately NOT in `MatusStartService`.
*   **Purpose:** Live swatch triples (**primary / primaryContainer / surfaceContainer** — a visually distinct trio; plain `surface` is near-identical across types) for the scheme type tiles: dry-runs `matugen --dry-run -t <type> -j hex --old-json-output` per scheme type against the current wallpaper. One run yields **all modes** (`dark`/`light` per color role), so the cache key is the wallpaper alone — mode changes just re-index at read time via `Theming.currentTheme` (the resolved mode; `effectiveMode` is the raw preference and can literally be `"smart"`).
*   **Perf finding:** Dry runs must use the user's matugen config — `-c /dev/null` hard-errors and a minimal `[config]/[templates]` TOML is accepted but measurably *slower* (~215ms vs ~65ms; the cost is image decode, not config parsing). Don't retry config elision.
*   **Cache:** `~/.cache/matushell/scheme-previews/<djb2-hash>-<source-index>.json` (one ~1KB file per wallpaper+index combo; reuses `MatusWallpaperService.hashPath`/`cacheDir`). Written once per batch via `FileView.setText()` (async + atomic; FileView creates parent dirs). Versioned (`version: 1`) — bump when the stored roles change so stale files regenerate instead of serving old shapes. No pruning — same write-once-wallpaper precedent as wallthumbs; `rm -rf` the dir to reclaim. Old wallpapers' files are retained, so switching back is a cache hit.
*   **Source index keying:** the cache key and every dry run incorporate `MatusSourceColorService.activeIndex`, so preview swatches always match the theme the real matugen run generates. An index override re-keys the cache (previews reset, next `ensure()` re-runs all types at the new index); mid-batch index changes are covered by the `batchKey` staleness check (now the full `wallpaper-index` key). Pre-index cache files (`<hash>.json`) orphan harmlessly. Dry runs go through `MatusWallpaperService.cachedMatugenCommand()` — matugen's image cache ignores the source index, so without the clear a stale entry would silently serve the wrong palette.
*   **Flow:** recolor completes → `ensure()` → cache FileView settles (loaded → merge, `FileNotFound` → all-miss, `printErrors: false`) → missing types queue → one reused `Process` runs them **serialized** (~65ms each) — one decoded wallpaper in memory at a time. Per-run JSON is parsed in `onExited` (stdout stream always ends before exit) into a plain `property var` per performance rules; the drain re-kicks pending ensures via `Qt.callLater` (covers page opens and wallpaper switches arriving mid-batch).
*   **Race guard:** the queue snapshots its wallpaper key; a wallpaper change mid-batch drops remaining runs and stale results (previews were already reset by the key change, `dirty` reset prevents a cross-key cache write).
*   **Degradation:** gated off when `wallpaperEnabled` is false or `useCustomGenerator` is on (custom commands bypass matugen types); failed/malformed runs log a warning and leave the tile's hardcoded fallback swatch visible.

### 2.12 Source Color Picker (`MatusSourceColorService`)
*   **Status:** Active — warmed by `MatusWallpaperService`'s recolor-success hook (alongside scheme previews, boot included) plus an idempotent `ensure()` from the Style page's source-color container. NOT in `MatusStartService`, but not page-lazy either: `MatusWallpaperService.buildGeneratorCommand` reads `activeIndex` in its command binding, which instantiates the service exactly when matugen theming is active (wallpaper enabled).
*   **Purpose:** Source-color index selection for matugen theme generation. matugen 4.2's `--show-source-colors` prints the candidate source colors (one hex per line, most dominant first; the pickable `--source-color-index` range is 0–4) without generating a theme. `buildGeneratorCommand` passes `--source-color-index <activeIndex>` instead of a hardcoded 0.
*   **Colors list + preview trios:** cached per wallpaper at `~/.cache/matushell/source-colors/<djb2-hash>.json` (versioned; reuses `hashPath`/`cacheDir`). The v2 file stores the colors list, the scheme type the trios were generated for, and per-index trios (`{"<i>": {"c": {dark, light}, "s": {dark, light}}}` — primaryContainer/surfaceContainer, both modes, indexed at read time via `Theming.currentTheme`). The Style page tiles call `swatchFor(index)`: `[source, container, surface]` when ready, `[source]` while the trio generates, `[]` out of range.
*   **Run chain:** one reused one-shot `Process` (last-wins via `onExited`, failed runs dropped — retried on the next ensure batch). A `"-1"` sentinel run fetches `--show-source-colors` first, then expands into one dry run per missing index (`--source-color-index <i> -t <currentType>`, through `cachedMatugenCommand` — see the matugen cache gotcha). The batch snapshots a `"<wallpaperKey>|<type>"` key; a wallpaper or type change mid-batch drops remaining runs and stale results.
*   **Type coupling:** trios are only valid for the stored scheme type. A `matugenType` change drops them (`onTrioKeyChanged`); the recolor that change triggers re-ensures and regenerates all trios in the background. Mode changes never re-run (both modes stored per run).
*   **Index overrides:** one map file `~/.cache/matushell/source-indexes.json` (`{"version":1,"indexes":{"<hash>":0-4}}`). Absent key = default 0, so an unmodified wallpaper always generates at index 0 while an explicit pick survives wallpaper switches (switching back restores it) and reboots. Selecting index 0 deletes the override. `setIndex` writes the map (async `FileView.setText`) then recolors through the normal `Theming.recolorRequested` path. Clamped 0–4 at read.
*   **Boot gate:** the overrides map loads async, but the startup matugen run must already see persisted overrides — `maybeStartupMatugen` additionally waits on `indexesSettled` and re-kicks via a `Connections` when it flips.
*   **Degradation:** gated off when `wallpaperEnabled` is false or `useCustomGenerator` is on (custom commands own their flags); failed/empty runs leave the Style page container in its empty state (`sourceColors` stays `[]`) or the tiles in their source-only fallback.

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
| Pick OS Icon | **Process (One-shot)** | `MatusYadService.pick({ preview: true, fileFilter: "Images | *.png *.svg ..." }, cb)` → writes `MatusConfig.osIconPath` |
| Generate Wallpaper Thumbnail | **Process (One-shot)** | `Quickshell.execDetached([wallthumbScript, src, dest, size])` (atomic write, fire-and-forget) |
| Generate Color Scheme | **Process (One-shot)** | `Process { command: ["matugen", "image", path, "--json", "true"] }` (singleton, last-wins serial via `onExited`) |
