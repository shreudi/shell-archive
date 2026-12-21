# Go Daemon IPC Protocol Specification

<!--
Agent Navigation Card:
- Domain: IPC Protocol & JSON Wire Schemas
- Socket Location: `$XDG_RUNTIME_DIR/matus.sock` (fallback `/tmp/matus.sock`)
- Transport: Unix domain stream socket (`AF_UNIX`, `SOCK_STREAM`), permissions `0600`
- Framing: Newline-delimited JSON (`\n`), buffer limit 1MB
- QML Interface: `quickshell/Services/MatusDaemonService.qml`
- Related Docs: .agents/docs/backend/architecture.md, .agents/docs/backend/cli-reference.md, .agents/docs/architecture/system-services.md
- Relevant Skills: backend-dev
-->

## 1. Protocol Architecture & Framing

Communication between the `matus` Go daemon and clients (Quickshell frontend, CLI invocations, helper scripts) occurs over a single Unix domain socket using strict newline-delimited JSON (`ndjson`).

### Connection Specs

- **Socket Path:** `$XDG_RUNTIME_DIR/matus.sock` (fallback: `/tmp/matus.sock` if `$XDG_RUNTIME_DIR` is unset).
- **Permissions:** `0600` (read/write restricted exclusively to current user).
- **Message Delimiter:** Single LF (`\n`, `0x0A`).
- **Buffer Ceiling:** 1MB maximum payload per message line.

---

## 2. Message Envelope Schemas

### 2.1 Inbound Action Request (Client → Daemon)

Every inbound command is a JSON object with a required `"action"` string, an optional `"req_id"` correlation string (separate from domain `"id"` payload fields), and arbitrary parameter fields:

```json
{
  "action": "<action_name>",
  "req_id": "<optional_correlation_id>",
  "<param_key>": "<param_value>"
}
```

### 2.2 Outbound Event / Broadcast (Daemon → Client)

Daemon broadcasts and direct replies follow the standard event envelope:

```json
{
  "type": "<type_name>",
  "req_id": "<echoed_req_id_if_present>",
  "data": { ... }
}
```

*Note:* All outbound payloads emitted via `srv.Broadcast(type, data)`, `srv.Reply(conn, type, data)`, or `srv.ReplyWithID(conn, id, type, data)` wrap their domain payload inside the `"data"` key. When a request carries `"req_id"`, synchronous `Reply` echoes it automatically; async `srv.Go(...)` handlers capture `server.RequestID(raw)` and pass it explicitly to `ReplyWithID`. `"req_id"` is omitted (`omitempty`) on broadcasts and legacy no-`req_id` requests.

### 2.3 Outbound Error Envelope

When an action fails or is malformed, the daemon logs the error and optionally returns an error message:

```json
{
  "type": "error",
  "data": {
    "action": "<failed_action_name>",
    "error": "<human_readable_error_description>"
  }
}
```

---

## 3. Subsystem Action & Event Catalog

### 3.1 System Metrics (`metrics`)

#### `get_metrics`
Requests an immediate one-shot sample of all system metrics.
- **Request:** `{"action": "get_metrics"}`
- **Response Broadcast / Reply (`"metrics"`):**
  ```json
  {
    "type": "metrics",
    "data": {
      "cpu": { "usage": 14, "temp": 45 },
      "memory": { "usage": 25, "usedMb": 8032, "totalMb": 32128 },
      "disk": { "usage": 25, "usedGb": 128.0, "totalGb": 512.0 },
      "network": { "downSpeed": 1048576, "upSpeed": 131072, "downTotal": 1073741824, "upTotal": 536870912 },
      "gpu": {
        "type": "nvidia",
        "available": true,
        "state": "active",
        "usage": 32,
        "temp": 46,
        "name": "NVIDIA GeForce RTX 4080",
        "list": [
          { "key": "0000:01:00.0", "name": "NVIDIA GeForce RTX 4080", "slot": "0000:01:00.0", "type": "nvidia", "driver": "nvidia" }
        ],
        "selectedIndex": 0
      }
    }
  }
  ```

  GPU sampling strategy by driver: `nvidia` → `nvidia-smi` (spawn skipped while the device is
  PCI runtime-suspended); `amdgpu` → sysfs `gpu_busy_percent` (this attribute is amdgpu-only);
  everything else (i915, xe, nouveau, ...) → DRM fdinfo deltas from `/proc`, the same source
  nvtop/intel_gpu_top use. `state` tells the UI why usage is what it is:

  | State         | Meaning                                                                  |
  | ------------- | ------------------------------------------------------------------------ |
  | `active`      | Sampling normally, `usage` is a live value                               |
  | `sleeping`    | PCI runtime-suspended (RTD3); sampling deliberately skipped so the device is never woken just for metrics — `usage` is 0 and `temp` may read 0 |
  | `unsupported` | Driver cannot report utilization; UI should show `--`, never 0%          |

  Device detection scans PCI bus display-class devices (`class 0x03*`), which inherently
  excludes virtual framebuffer cards (simpledrm); `driver` comes from the sysfs driver symlink.

#### `set_metrics_interval`
Sets the background periodic sampler interval in milliseconds (minimum 250ms).
- **Request:** `{"action": "set_metrics_interval", "intervalMs": 2000}`

#### `set_gpu_selection`
Selects which GPU device index to monitor on multi-GPU systems.
- **Request:** `{"action": "set_gpu_selection", "index": 0}`

---

### 3.2 Material You & Matugen (`matugen`)

#### `recolor`
Executes Matugen palette generation on an image file, writes `~/.cache/matushell/colors.json`, updates the `~/.config/matushell/current` symlink, broadcasts completion, and warms `scheme_previews` and `source_colors` in the background. When omitted or empty, `mode` defaults to `"dark"` and `type` defaults to `"scheme-smart"` (`sourceIndex` defaults to `0`).
- **Request:**
  ```json
  {
    "action": "recolor",
    "path": "/path/to/wallpaper.png",
    "mode": "dark",
    "type": "scheme-expressive",
    "sourceIndex": 0
  }
  ```
- **Response Broadcast (`"recolor_done"`):**
  ```json
  {
    "type": "recolor_done",
    "data": {
      "path": "/path/to/wallpaper.png",
      "success": true
    }
  }
  ```

#### `preview_recolor` / `clear_preview_recolor`
Generates an ephemeral in-memory theme preview without writing to disk or updating the active shell colors (`mode` defaults to `"dark"`, `type` defaults to `"scheme-smart"`). `clear_preview_recolor` cancels any in-flight `preview_recolor` run and emits no broadcast.
- **Request (preview):**
  ```json
  {
    "action": "preview_recolor",
    "path": "/path/to/wall.jpg",
    "mode": "dark",
    "type": "scheme-tonal-spot",
    "sourceIndex": 0
  }
  ```
- **Request (clear):** `{"action": "clear_preview_recolor"}`
- **Response Broadcast (`"preview_palette"`):** matches the `Palette` struct (`base16` is `omitempty` and omitted when matugen produces none):
  ```json
  {
    "type": "preview_palette",
    "data": {
      "current": "#1a1110",
      "base16": {
        "base00": "#150b09"
      },
      "colors": {
        "dark": {
          "background": "#1a1110",
          "primary": "#ffb3ad"
        },
        "light": {
          "background": "#fff8f7",
          "primary": "#904a45"
        }
      }
    }
  }
  ```

#### `ensure_thumb`
Triggers a skwd delta scan (`skwd-wall-scan --paths <path>`) for the wallpaper and waits (bounded 10s poll) for the skwd thumbs-sm frame to appear on disk, then broadcasts `thumb_ready`. Thumbs-sm is the 240px cache under `~/.cache/skwd-wall-v2/thumbs-sm/` (name resolved via `ResolveThumbSM` in `backend/internal/skwd/thumbs.go` — video stems use the `vid--` prefix, Wallpaper Engine items the `we--` prefix). `thumb_ready` is broadcast ONLY when a non-empty `thumbs-sm` file actually exists on disk (already present or populated by the scan). On scan failure (walld not running) or timeout, the failure is logged via the daemon logger and `thumb_ready` is NOT broadcast — QML retry/fallback logic must not treat a missing broadcast as success.
- **Request:** `{"action": "ensure_thumb", "path": "/path/to/wall.mp4"}`
- **Response Broadcast (`"thumb_ready"`):** fired only after the `thumbs-sm` frame is confirmed on disk:
  ```json
  {"type": "thumb_ready", "data": {"path": "/path/to/wall.mp4"}}
  ```

#### `ensure_poster`
Generates the fullscreen poster frame for an animated wallpaper locally via `ffmpeg` (frame 0, capped at 1920px by default) into `~/.cache/matushell/wallposters/<hash>_poster.jpg` (`GeneratePoster` in `backend/internal/skwd/poster.go`). `thumb_ready` is broadcast ONLY when generation succeeded and the poster file is non-empty; failures are logged and no broadcast is sent. Used as the carousel desktop preview and the live layer's poster frame, and as the local fallback when walld is unavailable.
- **Request:** `{"action": "ensure_poster", "path": "/path/to/wall.mp4", "cap": 1920}`
- **Response Broadcast (`"thumb_ready"`):** fired only on confirmed non-empty poster:
  ```json
  {"type": "thumb_ready", "data": {"path": "/path/to/wall.mp4"}}
  ```

The recolor and preview_recolor paths ensure a readable frame for animated sources internally (skwd thumbs-sm via delta scan, local poster via ffmpeg frame 0 as fallback) — matugen cannot read video files, so the frame grab must complete before `matugen image <thumb>` runs.

#### `ensure_source_colors`
Extracts up to 5 dominant source colors and their corresponding `primary_container` (`c`) / `surface_container` (`s`) trios for a wallpaper (`type` defaults to `"scheme-smart"` when omitted or empty). `trios` is keyed by stringified index into `colors` (`"0"`, `"1"`, ...).
- **Request:** `{"action": "ensure_source_colors", "path": "/path/to/wall.jpg", "type": "scheme-expressive"}`
- **Response Broadcast (`"source_colors"`):**
  ```json
  {
    "type": "source_colors",
    "data": {
      "version": 1,
      "wallpaper": "/path/to/wall.jpg",
      "colors": ["#1A1C1E", "#4C662B", "#99D48C", "#E1E2E8"],
      "type": "scheme-expressive",
      "trios": {
        "0": {
          "c": { "dark": "#354E16", "light": "#CDEDA3" },
          "s": { "dark": "#12140E", "light": "#F9FAEF" }
        },
        "1": {
          "c": { "dark": "#1E5110", "light": "#B4F1A6" },
          "s": { "dark": "#1F251D", "light": "#E9EFE6" }
        }
      }
    }
  }
  ```

#### `ensure_scheme_previews`
Computes color palette previews for all 10 supported Matugen scheme types (`scheme-tonal-spot`, `scheme-content`, `scheme-expressive`, `scheme-fidelity`, `scheme-fruit-salad`, `scheme-monochrome`, `scheme-neutral`, `scheme-rainbow`, `scheme-vibrant`, `scheme-smart`). `sourceIndex` uses `omitempty` and is omitted from the payload when `0`.
- **Request:** `{"action": "ensure_scheme_previews", "path": "/path/to/wall.jpg", "sourceIndex": 1}`
- **Response Broadcast (`"scheme_previews"`):**
  ```json
  {
    "type": "scheme_previews",
    "data": {
      "version": 1,
      "wallpaper": "/path/to/wall.jpg",
      "sourceIndex": 1,
      "schemes": {
        "scheme-expressive": {
          "p": { "dark": "#99D48C", "light": "#356925" },
          "c": { "dark": "#1E5110", "light": "#B4F1A6" },
          "s": { "dark": "#1F251D", "light": "#E9EFE6" }
        }
      }
    }
  }
  ```

#### `get_source_indexes` / `set_source_index`
Queries or updates per-wallpaper source color index overrides. QML passes the djb2 base36 path hash as `wallpaperKey` (e.g. `"10caeg9"`). `index <= 0` deletes the override (reverting to default `0`); values `> 4` are clamped to `4`. Both actions broadcast `"source_indexes"` (the `"version": 1` field exists only in the on-disk `source-indexes.json` file, not on the wire).
- **Get Source Indexes:** `{"action": "get_source_indexes"}`
- **Set Source Index:** `{"action": "set_source_index", "wallpaperKey": "10caeg9", "index": 1}`
- **Response Broadcast (`"source_indexes"`):**
  ```json
  {
    "type": "source_indexes",
    "data": {
      "indexes": {
        "10caeg9": 1
      }
    }
  }
  ```

---

### 3.3 Audio Visualizer (`cava`)

#### `get_cava`
Queries current CAVA audio stream status.
- **Request:** `{"action": "get_cava"}`

#### `cava_retain` / `cava_release`
Reference-counted lifecycle management for the underlying CAVA process. When count transitions `0 → 1`, CAVA starts; when count reaches `0`, the process is terminated.
- **Request (retain):** `{"action": "cava_retain"}`
- **Request (release):** `{"action": "cava_release"}`
- **Response Broadcast (`"cava_state"`):**
  ```json
  {
    "type": "cava_state",
    "data": {
      "bars": [0.0, 0.12, 0.45],
      "isSilent": false,
      "active": true
    }
  }
  ```

#### `cava_configure`
Configures bar count, FPS rate, and input source.
- **Request:**
  ```json
  {
    "action": "cava_configure",
    "bars": 32,
    "fps": 60,
    "source": "auto"
  }
  ```

#### Continuous Stream (`"cava"`)
When active, the daemon continuously broadcasts raw bar magnitude slices:
```json
{
  "type": "cava",
  "data": [0.0, 0.04, 0.18, 0.42, 0.85, 1.0, 0.65, 0.30, 0.0]
}
```

---

### 3.4 Screenshot, Snipping & Loupe (`screenshot`)

#### `snip_arm`
Captures every output once and holds the frames in memory while the area picker overlays are open. Confirm actions with `"frozen": true` crop/sample from the held frame — the exact freeze the overlays displayed — instead of a post-teardown re-capture that would race the overlay teardown into the shot. Holds are consumed on use, released by `snip_disarm`, and expire after 30s (TTL backstop). Overwriting via a second `snip_arm` (tool switch snip↔color) releases the previous holds.
- **Request:** `{ "action": "snip_arm" }`
- **Response:** none (fire-and-forget; QML gates on its own `ScreencopyView.hasContent`)

#### `snip_disarm`
Releases all held freeze frames. Sent on cancel fade, tool switches away from both pickers (record), idle/sleep/lock/screen-off, and after `snip_done`/`color_picked` (the confirmed monitor's hold was consumed; this frees the other monitors').
- **Request:** `{ "action": "snip_disarm" }`
- **Response:** none

#### `snip_finish`
Finishes a confirmed snip off the QML thread (replaces the old QML `bash -c` execs). `"save"` copies the staged crop to `destPath` (`MkdirAll` + copy, no shell) and shows the actionable "Screenshot saved" toast — View/Folder actions open the file (or its directory) via `xdg-open`. `"copy"` pipes the crop to `wl-copy --type image/png`. Runs async in a daemon goroutine; failures are logged daemon-side only.
- **Request:**
  ```json
  {
    "action": "snip_finish",
    "mode": "save",
    "srcPath": "/run/user/1000/matushell/snip/crop.png",
    "destPath": "/home/user/Pictures/Screenshots/screenshot-2026-01-01_12.00.00.png",
    "fileName": "screenshot-2026-01-01_12.00.00.png"
  }
  ```
  (`mode`: `"save"` | `"copy"`; `destPath`/`fileName` are save-mode only, `fileName` defaults to the base of `destPath`.)
- **Response:** none (fire-and-forget)

#### `snip_region`
Crops a sub-rectangle from the Wayland compositor via `zwlr_screencopy_manager_v1`, crops in memory, and writes to PNG/clipboard. With `"frozen": true`, crops from the frame held by `snip_arm` (falls back to a fresh capture when no hold exists).
- **Request:**
  ```json
  {
    "action": "snip_region",
    "monitor": "DP-1",
    "x": 100,
    "y": 150,
    "width": 800,
    "height": 600,
    "copy": true,
    "save": true,
    "path": "",
    "frozen": true
  }
  ```
- **Response Broadcast (`"snip_done"`):**
  ```json
  {
    "type": "snip_done",
    "data": {
      "path": "/run/user/1000/matushell/snip/crop.png",
      "width": 800,
      "height": 600,
      "copied": true,
      "saved": true
    }
  }
  ```

#### `snip_fullscreen`
Captures an entire output display. Never frozen — the `FullscreenNow` shortcut means capture *now* (fresh capture by design); the picker's fullscreen-mode confirm goes through `snip_region` with `"frozen": true` instead.
- **Request:**
  ```json
  {
    "action": "snip_fullscreen",
    "monitor": "DP-1",
    "copy": true,
    "save": true,
    "path": ""
  }
  ```

#### `pick_color`
Samples the exact RGB pixel at `(x, y)` on the specified Wayland monitor output. With `"frozen": true`, samples from the frame held by `snip_arm` so the copied color matches the loupe pixel exactly.
- **Request:**
  ```json
  {
    "action": "pick_color",
    "monitor": "DP-1",
    "x": 540,
    "y": 920,
    "copy": true,
    "frozen": true
  }
  ```
- **Response Broadcast (`"color_picked"`):**
  ```json
  {
    "type": "color_picked",
    "data": {
      "hex": "#3b82f6",
      "hexUpper": "#3B82F6",
      "r": 59,
      "g": 130,
      "b": 246,
      "copied": true
    }
  }
  ```

---

### 3.5 Clipboard History (`clipboard`)

#### `get_clipboard_history`
Returns recent clipboard items from disk/cliphist cache.
- **Request:** `{"action": "get_clipboard_history"}`
- **Response Broadcast / Reply (`"clipboard_history"`):**
  ```json
  {
    "type": "clipboard_history",
    "data": {
      "entries": [
        { "id": 1, "content": "const x = 42;", "isImage": false },
        { "id": 2, "content": "image preview", "isImage": true, "imageType": "png", "dimensions": "800x600" }
      ],
      "decodedImages": {}
    }
  }
  ```

#### `copy_clipboard_entry` / `delete_clipboard_entry` / `wipe_clipboard`
- **Copy:** `{"action": "copy_clipboard_entry", "id": 1, "isImage": false, "imageType": ""}`
- **Delete:** `{"action": "delete_clipboard_entry", "id": 1}`
- **Wipe All:** `{"action": "wipe_clipboard"}`

#### `decode_clipboard_image`
Decodes an image clipboard item to disk on demand.
- **Request:** `{"action": "decode_clipboard_image", "id": 2, "imageType": "png"}`
- **Response Broadcast (`"clipboard_image_decoded"`):**
  ```json
  {
    "type": "clipboard_image_decoded",
    "data": {
      "id": 2,
      "ext": "png",
      "path": "/home/user/.cache/matushell/clip_img_2.png"
    }
  }
  ```

---

### 3.6 Hardware Display Brightness (`display`)

#### `get_display`
Scans DDC/CI buses or asdbctl and returns current brightness levels.
- **Request:** `{"action": "get_display"}`
- **Response Broadcast / Reply (`"display"`):**
  ```json
  {
    "type": "display",
    "data": {
      "available": true,
      "backend": "ddcutil",
      "brightness": 65
    }
  }
  ```

#### `set_brightness`
Sets the hardware brightness percentage.
- **Request:** `{"action": "set_brightness", "percent": 75}`

---

### 3.7 Keyboard LED Locks (`keyboard`)

#### `get_keyboard_locks`
Queries sysfs input LED states for Caps Lock and Num Lock.
- **Request:** `{"action": "get_keyboard_locks"}`
- **Response Broadcast / Reply (`"keyboard_locks"`):**
  ```json
  {
    "type": "keyboard_locks",
    "data": {
      "available": true,
      "capsLock": false,
      "numLock": true
    }
  }
  ```

---

### 3.8 Synchronized Lyrics (`lyrics`)

#### `fetch_lyrics`
Looks up lyrics for the specified track metadata via `github.com/duxlabs-dev/dux-go/lyrics`: sidecar files (`.lrc`/`.ttml`/`.lyricsfile.yaml` next to the track), then six providers raced in parallel (lrclib, Better Lyrics, Unison, LyricsPlus, KuGou, YouTube Music) with word-synced results outranking provider priority. Results are disk-cached under `~/.cache/matushell/lyrics/` (SHA-256 track key, 14d negative TTL, 14d word-sync upgrade retry, 90d prune).
- **Request:**
  ```json
  {
    "action": "fetch_lyrics",
    "artist": "The Weeknd",
    "title": "Starboy",
    "album": "Starboy",
    "duration": 230,
    "trackLength": 213.5,
    "serial": 7,
    "fileUrl": "file:///music/starboy.flac"
  }
  ```
  `artist`/`title`/`album` accept a string or an array of strings. `duration` is seconds (0 = unknown). `trackLength` is the player's length in float seconds at fetch time (0 = unknown), sent by QML on both the cache-only and network passes and used *only* to infer missing synced-line ends when the daemon shapes lines (below) — it is deliberately distinct from the rounded `duration`, which providers use for matching. `fileUrl` enables sidecar lookup; omit for streams. `cacheOnly` restricts the lookup to sidecars + disk cache (dux-go never touches the network — the QML service runs a cache-only pass first and retries with `"cacheOnly": false` on miss so cached tracks answer instantly). `serial` is a caller-chosen correlation id echoed verbatim in the reply so stale in-flight replies can be discarded.
- **Response Reply (`"lyrics"`):** dux-go `Result` — word-synced lines carry per-word timings:
  ```json
  {
    "type": "lyrics",
    "data": {
      "found": true,
      "serial": 7,
      "source": "betterlyrics",
      "cached": false,
      "attribution": { "name": "Better Lyrics", "url": "https://...", "text": "..." },
      "instrumental": false,
      "synced": [
        {
          "t": 12.4, "e": 15.8, "x": "I'm tryna put you in the worst mood, ah",
          "w": [
            { "t": 12.4, "e": 12.9, "x": "I'm " },
            { "t": 12.9, "e": 13.4, "x": "tryna " }
          ],
          "voice": "a"
        }
      ],
      "plain": "full unsynced text when no timing exists",
      "voices": { "a": { "name": "The Weeknd", "type": "person" } },
      "shaped": [
        {
          "t": 12.4, "e": 15.8, "x": "I'm tryna put you in the worst mood, ah", "move": 1,
          "parts": [
            {
              "t": 12.4, "e": 15.8, "x": "I'm tryna put you in the worst mood, ah",
              "w": [{ "t": 12.4, "e": 12.9, "x": "I'm " }, { "t": 12.9, "e": 13.4, "x": "tryna " }],
              "voice": "a", "background": false, "group": 0,
              "cues": [{ "t": 12.4, "e": 12.9, "x": "I'm " }, { "t": 12.9, "e": 13.4, "x": "tryna " }],
              "voiceIndex": 0, "chorus": false, "side": 0, "voiceName": "The Weeknd"
            }
          ]
        }
      ],
      "cueTimes": [{ "t": 12.4 }, { "t": 12.9 }, { "t": 13.4 }, { "t": 15.8 }]
    }
  }
  ```
  Not-found replies have `"found": false`. Line/word times (`t`) and ends (`e`) are float seconds; `voices` maps `voice` ids to singer metadata for duet/group rendering. `w`, `voice`, `voices` and zero `e`/`background: false`/`group: 0` values are omitted from the wire (dux-go `omitempty`/`omitzero`), so clients must default them.

  The daemon shapes `synced` into `shaped` (grouped parts with inferred ends, singer/chorus/side assignment, pacing `move`) plus the deduplicated, sorted `cueTimes` index (part starts, finite part ends, word starts) the QML clock arms its timer from. Both fields are **always present as `[]`**, never omitted, even when nothing was shaped (including not-found replies), so clients can tell a shaped empty result from a non-conforming reply. Shaping runs in the lookup goroutine, not on the QML thread. Open-ended shaped ends are `+Inf` internally and marshal as **`null`** (JSON has no Infinity literal); the QML service restores `null` back to `Infinity` at its boundary, because consumers branch on `Number.isFinite(e)` — a huge finite sentinel would suppress instrumental breaks and synthesized cues. In practice `+Inf` arises only for the last line of a voice lane when the track length is unknown and no word end is usable. Per-track user offset preferences (`save_lyrics_pref`) are no longer supported; LRC `[offset:]` tags are honored by the parser itself. The lyrics clock's accuracy anchor is the MPRIS position probe (§3.14).

---

### 3.9 Weather Forecast (`weather`)

#### `get_weather` / `fetch_weather`
Returns cached weather data (or forces an immediate network refresh).
- **Request (cached):** `{"action": "get_weather"}`
- **Request (force refresh):** `{"action": "fetch_weather", "location": "London", "force": true}`
- **Response Broadcast / Reply (`"weather"`):**
  ```json
  {
    "type": "weather",
    "data": {
      "loading": false,
      "temperature": "18°C",
      "location": "London",
      "condition": "Partly Cloudy",
      "description": "Partly Cloudy",
      "iconName": "weather-partly-cloudy",
      "humidity": "68%",
      "windSpeed": "14 km/h",
      "feelsLike": "18°C",
      "precipitation": "0 mm",
      "cloudCover": "40%",
      "pressure": "1013 hPa",
      "sunrise": "06:30",
      "sunset": "19:45",
      "isDay": true,
      "hourlyForecast": [
        { "time": "14:00", "temp": "18°", "weatherCode": 2, "icon": "weather-partly-cloudy", "isDay": true, "precipProb": "10%" }
      ],
      "dailyForecast": [
        { "date": "2026-09-27", "label": "Tomorrow", "high": "22°", "low": "14°", "weatherCode": 1, "icon": "weather-clear", "precipProb": "0%" }
      ]
    }
  }
  ```

---

### 3.10 Screen Recorder (`recorder`)

#### `get_recorder` / `record_start` / `record_stop` / `record_pause`
- **Get Status:** `{"action": "get_recorder"}`
- **Start:**
  ```json
  {
    "action": "record_start",
    "mode": "region",
    "region": "1920x1080+0+0",
    "monitor": "DP-1",
    "fps": 60,
    "quality": "high",
    "bitrate": 0,
    "tune": "",
    "audio": "default"
  }
  ```
- **Stop:** `{"action": "record_stop"}`
- **Pause:** `{"action": "record_pause"}`
- **Response Broadcast (`"recorder"`):**
  ```json
  {
    "type": "recorder",
    "data": {
      "recording": true,
      "paused": false,
      "elapsedSeconds": 42,
      "formattedElapsed": "00:42"
    }
  }
  ```

---

### 3.11 Night Light (`nightlight`)

#### `get_nightlight` / `set_nightlight`
Queries or adjusts the display color temperature in Kelvin.
- **Get:** `{"action": "get_nightlight"}`
- **Set:**
  ```json
  {
    "action": "set_nightlight",
    "enabled": true,
    "currentTemp": 4500,
    "currentMode": "manual"
  }
  ```
- **Response Broadcast (`"nightlight"`):**
  ```json
  {
    "type": "nightlight",
    "data": {
      "available": true,
      "enabled": true,
      "currentTemp": 4500,
      "currentMode": "manual"
    }
  }
  ```

---

### 3.12 Power Profiles (`power`)

#### `get_power_profile` / `set_power_profile`
Queries or sets the system power profile over D-Bus `net.hadess.PowerProfiles`.
- **Get:** `{"action": "get_power_profile"}`
- **Set:** `{"action": "set_power_profile", "profile": "performance"}`
- **Response Broadcast (`"power"`):**
  ```json
  {
    "type": "power",
    "data": {
      "available": true,
      "backend": "power-profiles-daemon",
      "activeProfile": "balanced",
      "availableProfiles": ["power-saver", "balanced", "performance"]
    }
  }
  ```

---

### 3.13 Wallpaper Proxy & Supervision (`skwd`)

Proxies wallpaper application (stills, GIFs, and videos — delegation is type-agnostic and gated only on parallax), playback state, and event broadcasts to the `skwd-walld` daemon over `$XDG_RUNTIME_DIR/skwd-wall-v2/wall.sock` (JSON-RPC; override with `SKWD_WALL_V2_SOCK`). The `skwd-wall-v2` directory name is upstream's runtime namespace for the whole daemon stack — walld's socket, config (`~/.config/skwd-wall-v2/`), and cache all live under it, and despite colliding with the suite's GUI client name it is walld's own path resolution (mirrored in `internal/skwd/client.go`), so it cannot be renamed from the matushell side.

#### `skwd_apply`
Requests `skwd-walld` to render a wallpaper (still, GIF, video, or Wallpaper Engine item) on one or all outputs. The wire kind is derived from the path by the daemon (`classify.go`): videos → `"video"`, stills → `"static"`, Wallpaper Engine items (`we:<id>` or workshop path) → `"we"`, GIFs → content-probed (animated → `"video"` via wall-vk's ffmpeg pipeline, single-frame → `"static"` frozen frame) — upstream does NO extension auto-detection on the apply path, so the kind is always explicit. An apply is render intent: it clears any unload suppression (parallax / Game Mode), spawns walld on demand when the socket is down, waits out the boot before the RPC, and reconciliation re-asserts the same state on every reconnect.
- **Request:**
  ```json
  {
    "action": "skwd_apply",
    "path": "/home/user/Pictures/Wallpapers/video.mp4",
    "we_id": "1250971693",
    "output": "*",
    "mute": true,
    "no_transition": true
  }
  ```
  `we_id` is required when `path` is a Wallpaper Engine item or when applying an item directly by ID (if `path` is omitted, it defaults to `"we:<we_id>"`).
  Applies default to instant (`no_transition: true`). A transitioning caller (Hub picker applies) instead sends `"no_transition": false` and may pin `"transition_shader"` (walld's config default shader would otherwise win) and `"transition"`; both are forwarded to `wall.apply` verbatim and omitted when unset.
- **Reply (`"skwd_apply_reply"`):**
  ```json
  {
    "type": "skwd_apply_reply",
    "data": {
      "ok": true,
      "result": { "applied": "*" }
    }
  }
  ```

#### `skwd_set_paused`
Pauses or resumes video playback for power-saving, lock, or screen-off gating.
- **Request:**
  ```json
  {
    "action": "skwd_set_paused",
    "paused": true,
    "output": "*"
  }
  ```
- **Reply (`"skwd_set_paused_reply"`):**
  ```json
  {
    "type": "skwd_set_paused_reply",
    "data": {
      "ok": true,
      "result": { "paused": true }
    }
  }
  ```

  `result` carries walld's own response payload and is omitted on failure (`ok: false` + `error`).

#### `skwd_battery`
Power-state sync for the WE scene rendering policy (§7.6 of skwd-integration.md): walld is spawned with `SKWD_VK_DEVICE=discrete` + `SKWD_VK_SCENE_SHM=1` plus battery-only scene clamps (`SKWD_VK_SCENE_MAX/FX`, `SKWD_VK_FX_PASSES`), and since a process env is fixed at spawn, an AC↔battery flip mid-session requires a walld restart. QML sends this on battery status/presence changes, on `walldPlaybackPaused` flips, and on walld connect. Battery state is shell-owned — `MatusBatteryService` (UPower) is the single battery source; the daemon only tracks the reported state for spawn-env bookkeeping.
- **Request:**
  ```json
  {
    "action": "skwd_battery",
    "on_battery": false,
    "paused": false,
    "refresh": false
  }
  ```
  `refresh: true` is sent by the battery scene toggle (`optimizeScenesOnBattery`, which gates the entire battery scene policy — clamps and particles) so the setting applies immediately: the daemon re-runs `EnsureSkwdConfig` (config synced for the current power state) and restarts walld even without a power flip — bypassing the paused gate too, since the change was explicitly requested.
- **Reply (`"skwd_battery_reply"`):**
  ```json
  {"type": "skwd_battery_reply", "data": {"ok": true}}
  ```
  When the guard conditions all hold — walld connected, walld binary available, delegation active (wallpaper enabled, parallax off, non-empty path), not paused, persisted wallpaper is a WE scene, running walld spawned under the other power source — the reply reports the swap:
  ```json
  {"type": "skwd_battery_reply", "data": {"ok": true, "battery": true, "restart": true}}
  ```
  `battery` echoes the reported state the swap keyed off. The restart bypasses the 30s respawn cooldown; boot reconciliation re-applies the wallpaper on reconnect and QML re-asserts playback gating on the apply confirmation. Plain syncs never restart a paused walld (the next sync after unpause converges the state); stills/videos/WE video items are ignored (scene-only env keys).

#### `skwd_stop`
Pauses `skwd-walld` playback on all outputs (pause-only: the renderer lifecycle stays walld's own). Reserved for transient handoffs where walld must stay warm so the next apply resumes instantly — the shell's launcher previews currently pause via `skwd_set_paused` instead, so nothing sends `skwd_stop` today; persistent non-delegated states unload instead (see `skwd_shutdown`). A no-op for stills (walld pauses only animated kinds), so a uniform pause re-assert stays type-agnostic.
- **Request:**
  ```json
  {
    "action": "skwd_stop"
  }
  ```
- **Reply (`"skwd_stop_reply"`):**
  ```json
  {
    "type": "skwd_stop_reply",
    "data": {
      "ok": true
    }
  }
  ```

#### `skwd_shutdown`
Fully unloads walld: kills the supervised process group and suppresses respawns until `skwd_resume`. Used by the shell whenever delegation does not hold — parallax active (QML renders stills only) or disabled wallpaper / Game Mode — since a resident walld under the parallax layer holds RAM/VRAM for nothing. The QML poster frame shows instead. Idempotent; boot spawns walld whenever the persisted config delegates (any type, parallax off).
- **Request:** `{"action": "skwd_shutdown"}`
- **Response Reply (`"skwd_shutdown_reply"`):**
  ```json
  {"type": "skwd_shutdown_reply", "data": {"ok": true}}
  ```

#### `skwd_resume`
Clears a `skwd_shutdown` unload and respawns walld when the socket is not connected; boot reconciliation re-applies the configured wallpaper once it reconnects. Also implied by any `skwd_apply` on an unloaded walld.
- **Request:** `{"action": "skwd_resume"}`
- **Response Reply (`"skwd_resume_reply"`):**
  ```json
  {"type": "skwd_resume_reply", "data": {"ok": true}}
  ```

#### `skwd_status`
Queries availability, supervision status, and active output assignments.
- **Request:**
  ```json
  {
    "action": "skwd_status"
  }
  ```
- **Response Broadcast / Reply (`"skwd_status"`):**
  ```json
  {
    "type": "skwd_status",
    "data": {
      "available": true,
      "running": true,
      "connected": true,
      "steam_helper": true,
      "transitions": [
        {
          "key": "fade",
          "label": "Fade",
          "description": "Dissolves and blends, no geometry.",
          "shaders": [
            { "id": "fade", "label": "Fade" },
            { "id": "crossfade", "label": "Crossfade" }
          ]
        }
      ],
      "outputs": [
        {
          "name": "DP-3",
          "current": "/home/user/Pictures/Wallpapers/video.mp4",
          "paused": false,
          "type": "video"
        }
      ]
    }
  }
  ```

  `outputs` is always an array — `[]` when walld is absent or the query fails. The connect/disconnect broadcast of the same event name omits `outputs` entirely. `steam_helper` indicates whether the optional `skwd-steam` helper binary is installed. `transitions` returns the discovered transition families catalog.

#### `skwd_transitions`
Queries the cached catalog of transition families and shader effects.
- **Request:**
  ```json
  {
    "action": "skwd_transitions"
  }
  ```
- **Response Reply (`"skwd_transitions_reply"`):**
  ```json
  {
    "type": "skwd_transitions_reply",
    "data": {
      "ok": true,
      "transitions": [
        {
          "key": "random",
          "label": "Random",
          "description": "A different transition every time.",
          "shaders": [
            { "id": "random", "label": "Random" }
          ]
        },
        {
          "key": "studio",
          "label": "Studio",
          "description": "Cut, folded and staged transitions.",
          "shaders": [
            { "id": "photo-cutout", "label": "Photo Cutout", "duration_ms": 3400 }
          ]
        }
      ]
    }
  }
  ```

#### `skwd_we_list`
Scans the local Steam Workshop directory (`steamapps/workshop/content/431960`) and returns installed Wallpaper Engine items.
- **Request:**
  ```json
  {
    "action": "skwd_we_list",
    "dir": "/optional/custom/workshop/path"
  }
  ```
- **Response Reply (`"skwd_we_list_reply"`):**
  ```json
  {
    "type": "skwd_we_list_reply",
    "data": {
      "ok": true,
      "dir": "/home/user/.steam/steam/steamapps/workshop/content/431960",
      "items": [
        {
          "id": "1250971693",
          "title": "Chill & Study",
          "type": "scene",
          "path": "/home/user/.steam/.../1250971693",
          "file": "scene.json",
          "preview": "/home/user/.steam/.../preview.gif",
          "thumb": "/home/user/.cache/skwd-wall-v2/we-thumbs/1250971693.webp",
          "video_file": "",
          "description": "..."
        }
      ]
    }
  }
  ```

#### `skwd_we_search`
Searches the Steam Workshop for Wallpaper Engine items via the optional `skwd-steam` helper (skwd-deck-steamworks). Requires a running, signed-in Steam client owning WE (AppID 431960).
- **Request:**
  ```json
  {
    "action": "skwd_we_search",
    "query": "neon",
    "query_type": 3,
    "page": 1
  }
  ```
  `query_type` follows the helper ranking contract: `0` Top Rated, `1` Newest, `3` Trending (default), `9` Most Subscribed, `21` Recently Updated.
- **Response Reply (`"skwd_we_search_reply"`):**
  ```json
  {
    "type": "skwd_we_search_reply",
    "data": {
      "ok": true,
      "page": 1,
      "items": [
        {
          "id": "1250971693",
          "title": "Neon City",
          "preview_url": "https://steamuserimages-a.akamaihd.net/...jpg",
          "file_size": 48211002,
          "subscriptions": 812345,
          "tags": "Scene, Anime",
          "subscribed": false,
          "installed": false
        }
      ]
    }
  }
  ```
  `subscribed`/`installed` are merged from a best-effort `inventory` probe of the result ids. On failure (`ok: false`), `error` carries the helper message (e.g. Steam not running).

#### `skwd_we_inventory`
Returns the Steam account's subscribed workshop ids.
- **Request:** `{ "action": "skwd_we_inventory" }`
- **Response Reply (`"skwd_we_inventory_reply"`):**
  ```json
  {
    "type": "skwd_we_inventory_reply",
    "data": {
      "ok": true,
      "account": "76561198000000000",
      "subscribed": ["1250971693", "2785432691"]
    }
  }
  ```

#### `skwd_we_subscribe`
Subscribes to and downloads one workshop item. The reply is immediate (`started`); progress streams as `skwd_we_download` broadcasts until terminal status.
- **Request:** `{ "action": "skwd_we_subscribe", "id": "1250971693" }`
- **Response Reply (`"skwd_we_subscribe_reply"`):** `{ "ok": true, "id": "1250971693", "status": "started" }` — or `ok: false` with `status: "in_flight"` when the same id is already downloading.

#### `skwd_we_unsubscribe`
Removes a workshop subscription.
- **Request:** `{ "action": "skwd_we_unsubscribe", "id": "1250971693" }`
- **Response Reply (`"skwd_we_unsubscribe_reply"`):** `{ "ok": true, "id": "1250971693" }` plus an `skwd_we_download` broadcast with `status: "unsubscribed"`.

#### Download event broadcast (`"skwd_we_download"`)
NDJSON progress from the `skwd-steam` helper, relayed to all clients while a subscribe runs:
```json
{
  "type": "skwd_we_download",
  "data": {
    "id": "1250971693",
    "status": "downloading",
    "progress": 0.42,
    "message": "42%",
    "folder": ""
  }
}
```
`status` is one of `downloading`, `done` (`progress: 1.0`, `folder` = install dir), `unsubscribed`, `error` (`message` = reason). Clients must throttle UI updates (whole-percent) — events arrive roughly every 200ms per item.

#### Events Broadcast
Events pushed by `skwd-walld` are broadcast to Quickshell clients as `skwd_event`, plus typed messages:
- `"skwd_event"`: `{ "event": string, "data": any }`
- `"skwd_wall_applied"`: `{ "key": string, "type": "static"|"video"|"we", "path": string, "we_id": string, "output": string, "random": boolean }` — published once per committed output; `type` mirrors the applied wire kind (`"we"` for Wallpaper Engine items, where `we_id` identifies the workshop item)
- `"skwd_wall_apply_result"`: `{ "request_id": number, "ok": boolean, "output": string }` — failures carry `error_kind` + `detail` (not `error`)
- `"skwd_outputs_changed"`: `{ "outputs": [ ... ] }`
- `"skwd_playback_changed"`: `{ ... }`

---

### 3.14 MPRIS Position Probe (`mpris`)

#### `mpris_position`
Reads `org.mpris.MediaPlayer2.Player.Position` straight from the player over a short-lived session bus connection. Quickshell's Mpris service only fetches Position on track, state and seek events and extrapolates from the last fetch, so a player that reported a lagged Position stays off until the next seek; `MatusLyricsService` polls this action (5s when stable, 1s while settling) as its accuracy anchor with two-sample validation and re-anchors when the player's truth disagrees with the clock by ≥1s.
- **Request:**
  ```json
  { "action": "mpris_position", "busName": ":1.42", "serial": 3 }
  ```
  `busName` is the player's unique bus name (Quickshell `MprisPlayer.dbusName`). `serial` is a caller-chosen correlation id echoed verbatim.
- **Response Reply (`"mpris_position"`):**
  ```json
  { "type": "mpris_position", "data": { "position": 87.5, "found": true, "serial": 3 } }
  ```
  `position` is seconds (float). Probe failures (player gone, no Position property) reply `"found": false`.

---

### 3.15 Hyprland IPC Bridge (`hyprland`)

#### `hypr_eval`
Evaluates a Hyprland config snippet (the `hyprctl eval` path) over Hyprland's native command socket (`$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket.sock`, 2s deadline per query). Fire-and-forget: dispatched on a worker goroutine, failures logged daemon-side, no reply sent. Called via `MatusDaemonService.send("hypr_eval", { script })`, which returns `false` when disconnected so callers can queue and re-apply on connect (see `MatusConfig._pendingHyprLayerRules`). Consumers: `MatusConfig` (layer rules), `MatusGamemodeService` (performance overrides).
- **Request:**
  ```json
  { "action": "hypr_eval", "script": "hl.config({ animations = { enabled = false } })" }
  ```

#### `hypr_reload`
Triggers a Hyprland config reload (`hyprctl reload` equivalent). Fire-and-forget like `hypr_eval`, no reply. Called via `MatusDaemonService.send("hypr_reload", {})`. Consumer: `MatusGamemodeService` (restores eval'd overrides).
- **Request:**
  ```json
  { "action": "hypr_reload" }
  ```

#### `hypr_getoption`
Reads a Hyprland option as JSON (the `j/getoption` path). The daemon queries Hyprland on a worker goroutine and replies to the requesting client asynchronously.
- **Request:**
  ```json
  { "action": "hypr_getoption", "option": "decoration:rounding" }
  ```
- **Response Reply (`"hypr_option"`):**
  ```json
  { "type": "hypr_option", "data": { "option": "decoration:rounding", "value": { "option": "decoration:rounding", "int": 12, "set": true } } }
  ```
  `value` is Hyprland's raw `j/getoption` JSON — the scalar field depends on the option type (`int`, `str`, `float`). Consumer: `WorkspaceOverview` (thumbnail rounding).

---

## 4. QML Frontend Consumer Contract (`MatusDaemonService.qml`)

In QML, `quickshell/Services/MatusDaemonService.qml` wraps the socket connection using `Quickshell.Io.Socket` and `SplitParser`:

```qml
// Example: Sending an action from QML
MatusDaemonService.send("recolor", {
    "path": MatusWallpaperService.resolvedPath(),
    "mode": Theming.effectiveMode,
    "type": MatusConfig.wallpaper.matugenType
});

// Example: Handling typed signals and generic messages in QML services
Connections {
    target: MatusDaemonService

    function onMetricsReceived(data) {
        cpuUsage = data.cpu.usage;
        ramUsage = data.memory.usage;
    }

    function onMessageReceived(type, data) {
        if (type === "snip_done") {
            SnipThumbnail.show(data.path);
        }
    }
}
```
