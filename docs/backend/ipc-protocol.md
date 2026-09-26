# Go Daemon IPC Protocol Specification

<!--
Agent Navigation Card:
- Domain: IPC Protocol & JSON Wire Schemas
- Socket Location: `$XDG_RUNTIME_DIR/matus.sock` (fallback `/tmp/matus.sock`)
- Transport: Unix domain stream socket (`AF_UNIX`, `SOCK_STREAM`), permissions `0600`
- Framing: Newline-delimited JSON (`\n`), buffer limit 1MB
- QML Interface: `Services/MatusDaemonService.qml`
- Related Docs: docs/backend/architecture.md, docs/backend/cli-reference.md, docs/architecture/system-services.md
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

Every inbound command is a JSON object with a required `"action"` string and arbitrary parameter fields:

```json
{
  "action": "<action_name>",
  "<param_key>": "<param_value>"
}
```

### 2.2 Outbound Event / Broadcast (Daemon → Client)

Daemon broadcasts and direct replies follow the standard event envelope:

```json
{
  "type": "<type_name>",
  "data": { ... }
}
```

*Note:* For simple broadcast types (e.g. `cava`, `keyboard_locks`, `thumb_ready`), the daemon may emit payload keys at the top level alongside `"type"`.

### 2.3 Outbound Error Envelope

When an action fails, the daemon returns an error message:

```json
{
  "type": "error",
  "action": "<failed_action_name>",
  "error": "<human_readable_error_description>"
}
```

---

## 3. Subsystem Action & Event Catalog

### 3.1 System Metrics (`metrics`)

#### `get_metrics`
Requests an immediate one-shot sample of all system metrics.
- **Request:** `{"action": "get_metrics"}`
- **Response Broadcast (`"metrics"`):**
  ```json
  {
    "type": "metrics",
    "data": {
      "cpu": { "usage_percent": 14.2, "cores": 16, "freq_mhz": 3800 },
      "memory": { "used_bytes": 8421000000, "total_bytes": 33684000000, "used_percent": 25.0 },
      "swap": { "used_bytes": 0, "total_bytes": 16000000000, "used_percent": 0.0 },
      "disk": { "used_bytes": 128000000000, "total_bytes": 512000000000, "used_percent": 25.0, "path": "/" },
      "network": { "rx_bytes_sec": 1048576, "tx_bytes_sec": 131072, "rx_rate_formatted": "1.0 MB/s", "tx_rate_formatted": "128 KB/s" },
      "gpu": { "vendor": "nvidia", "name": "NVIDIA GeForce RTX 4080", "usage_percent": 32, "memory_used_bytes": 3221225472, "memory_total_bytes": 17179869184, "temperature_c": 46 }
    }
  }
  ```

#### `set_metrics_interval`
Sets the background periodic sampler interval in milliseconds.
- **Request:** `{"action": "set_metrics_interval", "interval_ms": 2000}`

#### `set_gpu_selection`
Selects which GPU device to monitor on multi-GPU systems (`"nvidia"`, `"amd"`, `"intel"`, or `"auto"`).
- **Request:** `{"action": "set_gpu_selection", "gpu": "nvidia"}`

---

### 3.2 Material You & Matugen (`matugen`)

#### `recolor`
Executes Matugen palette generation on an image file, writes `colors.json`, updates the `~/.cache/matushell/current` symlink, and broadcasts source color information.
- **Request:**
  ```json
  {
    "action": "recolor",
    "image_path": "/path/to/wallpaper.png",
    "mode": "dark",
    "scheme": "expressive"
  }
  ```
- **Response Broadcast (`"source_colors"`):**
  ```json
  {
    "type": "source_colors",
    "image_path": "/path/to/wallpaper.png",
    "source_colors": ["#1A1C1E", "#4C662B", "#99D48C", "#E1E2E8"],
    "active_index": 0
  }
  ```

#### `preview_recolor` / `clear_preview_recolor`
Generates an ephemeral in-memory theme preview without writing to disk or updating the active shell colors.
- **Request (preview):** `{"action": "preview_recolor", "image_path": "/path/to/wall.jpg", "mode": "dark", "scheme": "tonal-spot"}`
- **Request (clear):** `{"action": "clear_preview_recolor"}`

#### `ensure_thumb`
Asynchronously generates a thumbnail for a wallpaper image and emits a ready signal.
- **Request:** `{"action": "ensure_thumb", "image_path": "/path/to/wall.jpg", "size": 256}`
- **Response Broadcast (`"thumb_ready"`):**
  ```json
  {
    "type": "thumb_ready",
    "image_path": "/path/to/wall.jpg",
    "thumb_path": "/home/user/.cache/matushell/thumbs/a1b2c3d4.png"
  }
  ```

#### `ensure_source_colors` / `get_source_indexes` / `set_source_index`
- **Ensure Source Colors:** `{"action": "ensure_source_colors", "image_path": "/path/to/wall.jpg"}`
- **Get Source Indexes:** `{"action": "get_source_indexes", "image_path": "/path/to/wall.jpg"}`
- **Set Source Index:** `{"action": "set_source_index", "index": 1}`
- **Response Broadcast (`"source_indexes"`):** `{"type": "source_indexes", "image_path": "...", "indexes": [0, 1, 2], "active_index": 1}`

#### `ensure_scheme_previews`
Computes 16-color palette matrices for all standard Matugen scheme types (`expressive`, `tonal-spot`, `fruit-salad`, `rainbow`, `fidelity`, `neutral`, `vibrant`, `monochrome`).
- **Response Broadcast (`"scheme_previews"`):**
  ```json
  {
    "type": "scheme_previews",
    "image_path": "/path/to/wall.jpg",
    "schemes": {
      "expressive": { "primary": "#...", "surface": "#...", ... },
      "tonal-spot": { "primary": "#...", "surface": "#...", ... }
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
- **Response Broadcast (`"cava_state"`):** `{"type": "cava_state", "active": true, "clients": 1}`

#### `cava_configure`
Configures bar count, sample rate, framing rate, and smoothing.
- **Request:** `{"action": "cava_configure", "bars": 32, "framerate": 60, "channels": "stereo"}`

#### Continuous Stream (`"cava"`)
When active, the daemon continuously broadcasts raw bar magnitude slices:
```json
{
  "type": "cava",
  "values": [0, 4, 18, 42, 85, 120, 210, 180, 95, 30, 0, ...]
}
```

---

### 3.4 Screenshot, Snipping & Loupe (`screenshot`)

#### `snip_region`
Captures a sub-rectangle region from the Wayland compositor via `zwlr_screencopy_manager_v1`, crops in memory, and writes to PNG.
- **Request:**
  ```json
  {
    "action": "snip_region",
    "x": 100,
    "y": 150,
    "width": 800,
    "height": 600,
    "output": "DP-1"
  }
  ```
- **Response Broadcast (`"snip_done"`):**
  ```json
  {
    "type": "snip_done",
    "path": "/run/user/1000/matushell/snip/crop.png",
    "width": 800,
    "height": 600,
    "elapsed_ms": 12
  }
  ```

#### `snip_fullscreen`
Captures an entire output display.
- **Request:** `{"action": "snip_fullscreen", "output": "DP-1"}`

#### `pick_color`
Samples the exact RGB pixel at `(x, y)` on the specified Wayland output.
- **Request:** `{"action": "pick_color", "x": 540, "y": 920, "output": "DP-1"}`
- **Response Broadcast (`"color_picked"`):**
  ```json
  {
    "type": "color_picked",
    "hex": "#3B82F6",
    "r": 59,
    "g": 130,
    "b": 246,
    "x": 540,
    "y": 920
  }
  ```

---

### 3.5 Clipboard History (`clipboard`)

#### `get_clipboard_history`
Returns recent clipboard items from disk/cliphist cache.
- **Request:** `{"action": "get_clipboard_history"}`
- **Response Broadcast (`"clipboard_history"`):**
  ```json
  {
    "type": "clipboard_history",
    "entries": [
      { "id": 1, "text": "const x = 42;", "is_image": false, "timestamp": 1720000000 },
      { "id": 2, "text": "[Image 800x600]", "is_image": true, "image_thumb": "/path/to/thumb.png", "timestamp": 1719999000 }
    ]
  }
  ```

#### `copy_clipboard_entry` / `delete_clipboard_entry` / `wipe_clipboard`
- **Copy:** `{"action": "copy_clipboard_entry", "id": 1}`
- **Delete:** `{"action": "delete_clipboard_entry", "id": 1}`
- **Wipe All:** `{"action": "wipe_clipboard"}`

#### `decode_clipboard_image`
Decodes an image clipboard item to disk on demand.
- **Request:** `{"action": "decode_clipboard_image", "id": 2}`
- **Response Broadcast (`"clipboard_image_decoded"`):**
  ```json
  {
    "type": "clipboard_image_decoded",
    "id": 2,
    "file_path": "/home/user/.cache/matushell/clip_img_2.png"
  }
  ```

---

### 3.6 Hardware Display Brightness (`display`)

#### `get_display`
Scans DDC/CI buses and returns all external monitors with current brightness levels.
- **Request:** `{"action": "get_display"}`
- **Response Broadcast (`"display"`):**
  ```json
  {
    "type": "display",
    "displays": [
      { "bus": 3, "model": "DELL U2720Q", "brightness": 65, "max_brightness": 100 }
    ]
  }
  ```

#### `set_brightness`
Sets the hardware brightness percentage on a specific DDC bus.
- **Request:** `{"action": "set_brightness", "bus": 3, "brightness": 75}`

---

### 3.7 Keyboard LED Locks (`keyboard`)

#### `get_keyboard_locks`
Queries sysfs input LED states.
- **Request:** `{"action": "get_keyboard_locks"}`
- **Response Broadcast (`"keyboard_locks"`):**
  ```json
  {
    "type": "keyboard_locks",
    "caps_lock": false,
    "num_lock": true
  }
  ```

---

### 3.8 Synchronized Lyrics (`lyrics`)

#### `fetch_lyrics` / `save_lyrics_pref` / `get_lyrics_map`
Queries LRCLIB / NetEase for synced LRC lyrics for the specified track metadata, or saves user provider preferences.
- **Request:**
  ```json
  {
    "action": "fetch_lyrics",
    "title": "Starboy",
    "artist": "The Weeknd",
    "duration_sec": 230
  }
  ```
- **Save Preference:** `{"action": "save_lyrics_pref", "title": "Starboy", "artist": "The Weeknd", "provider": "lrclib"}`
- **Get Map:** `{"action": "get_lyrics_map"}`
- **Response Broadcast (`"lyrics"`):**
  ```json
  {
    "type": "lyrics",
    "title": "Starboy",
    "artist": "The Weeknd",
    "synced": true,
    "lines": [
      { "time_ms": 12400, "text": "I'm tryna put you in the worst mood, ah" },
      { "time_ms": 15800, "text": "P1 cleaner than your church shoes, ah" }
    ]
  }
  ```

---

### 3.9 Weather Forecast (`weather`)

#### `get_weather` / `fetch_weather`
Returns cached weather data (or forces an immediate network refresh).
- **Request:** `{"action": "get_weather"}`
- **Response Broadcast (`"weather"`):**
  ```json
  {
    "type": "weather",
    "city": "London",
    "temp": 18.5,
    "condition": "Partly Cloudy",
    "code": 2,
    "icon": "weather-partly-cloudy",
    "humidity": 68,
    "wind_kmh": 14.2,
    "hourly": [
      { "time": 1720000000, "temp": 18.5, "code": 2, "pop": 10 }
    ],
    "daily": [
      { "date": "2026-09-27", "temp_max": 22.0, "temp_min": 14.0, "code": 1 }
    ]
  }
  ```

---

### 3.10 Screen Recorder (`recorder`)

#### `record_start` / `record_stop` / `record_pause` / `get_recorder`
- **Start:** `{"action": "record_start", "mode": "region", "x": 0, "y": 0, "width": 1920, "height": 1080, "audio": true}`
- **Stop:** `{"action": "record_stop"}`
- **Response Broadcast (`"recorder"`):**
  ```json
  {
    "type": "recorder",
    "status": "recording",
    "elapsed_sec": 42,
    "output_path": "/home/user/Videos/recording_20260926_180000.mp4"
  }
  ```

---

### 3.11 Night Light (`nightlight`)

#### `get_nightlight` / `set_nightlight` / `toggle_nightlight`
Queries or adjusts the display color temperature in Kelvin.
- **Get:** `{"action": "get_nightlight"}`
- **Set:** `{"action": "set_nightlight", "temperature": 4500, "enabled": true}`
- **Toggle:** `{"action": "toggle_nightlight"}`
- **Response Broadcast (`"nightlight"`):**
  ```json
  {
    "type": "nightlight",
    "data": {
      "enabled": true,
      "temperature": 4500,
      "day_temperature": 6500,
      "night_temperature": 4500,
      "mode": "manual"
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
      "active_profile": "balanced",
      "profiles": ["power-saver", "balanced", "performance"],
      "performance_inhibited": ""
    }
  }
  ```

---

## 4. QML Frontend Consumer Contract (`MatusDaemonService.qml`)

In QML, `Services/MatusDaemonService.qml` wraps the socket connection using `Quickshell.Io.Socket` and `SplitParser`:

```qml
// Example: Sending an action from QML
MatusDaemonService.send("recolor", {
    image_path: wallpaperPath,
    mode: Theming.isDark ? "dark" : "light",
    scheme: Theming.activeScheme
});

// Example: Handling typed signals in QML services
Connections {
    target: MatusDaemonService
    function onMetricsReceived(data) {
        cpuPercent = data.cpu.usage_percent;
        ramPercent = data.memory.used_percent;
    }
    function onSnipDone(data) {
        SnipThumbnail.show(data.path);
    }
}
```
