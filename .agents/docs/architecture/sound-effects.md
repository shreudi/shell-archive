# Desktop Sound Effects Architecture (`MatusSoundService`)

<!--
Agent Navigation Card:
- Domain: Shell-Wide Audio Feedback, Low-Latency Sound Playback, Voice Pooling & Asset Pipeline
- Primary Code Locations: `quickshell/Services/MatusSoundService.qml`, `quickshell/Services/MatusStartService.qml`, `quickshell/assets/sounds/`, `quickshell/Modules/Hub/Pages/Services/Subpages/SoundEffectsSettings.qml`
- Key Symbols: `MatusSoundService`, `SoundVoicePool`, `MediaDevices`, `MatusStartService.sound`, `MatusConfig.services.sound`
- Related Docs: .agents/docs/architecture/system-services.md, .agents/docs/constraints/performance.md, .agents/docs/architecture/unified-shell.md, .agents/docs/architecture/settings-hub.md
- Relevant Skills: docs-writer, code-structure
-->

Matushell provides low-latency, non-blocking audio feedback across UI interactions, panel transitions, lockscreen events, battery/power state changes, capture tools, timers, and notifications through the `MatusSoundService` singleton (`qs.Services`).

---

## 1. Architectural Decisions (The "Why")

### 1.1 `QtMultimedia.SoundEffect` Over `pw-play` Subprocesses
UI and system feedback sounds are played via `QtMultimedia.SoundEffect` backed by preloaded uncompressed `.wav` assets in `quickshell/assets/sounds/`.
- **Why not `pw-play`?** Forking `pw-play` via `Quickshell.execDetached` incurs ~30–100ms of process-spawn and PipeWire client-connection latency per trigger and violates the zero-fork performance budget in [performance.md](../constraints/performance.md).
- **Fallback only:** `pw-play --media-role=event` is retained strictly as a fallback for explicit user file paths (`/` or `file://`) and unknown keys (which log a `MatusLogger.warn("Snd", ...)`). Its `command -v pw-play` presence check is triggered lazily on the first fallback call (zero boot-time `Process` spawns).

### 1.2 48 kHz / 16-bit Mono PCM Assets
All bundled `.wav` files in `quickshell/assets/sounds/` are encoded as **48000 Hz, 16-bit signed PCM, mono**.
- **Why 48 kHz?** PipeWire's default audio graph clock runs at 48 kHz. Matching the native clock rate eliminates on-the-fly resampling latency and CPU overhead on every trigger.
- **Why uncompressed PCM?** `SoundEffect` decodes `.wav` buffers into RAM once and triggers playback asynchronously on Qt's audio thread with zero disk I/O or codec overhead on the 8ms QML render thread.

### 1.3 Live Default Sink Binding (`MediaDevices`)
In Qt 6 on Linux/PipeWire, a long-lived `SoundEffect` captures the default output device at instantiation and can become **stale** (playing to a disconnected sink or going silent) when headphones are plugged in, Bluetooth connects, or the default sink changes in WirePlumber.
- `MatusSoundService` instantiates `MediaDevices { id: mediaDevices }` **inside** `soundPoolLoader.sourceComponent` and binds `audioDevice: mediaDevices.defaultAudioOutput` on every `SoundEffect` instance so output routing follows system sink switches immediately while keeping zero PipeWire/PulseAudio device monitors alive when sounds are disabled.
- **Qt 6 value-type gotcha:** `SoundEffect.audioDevice` is a C++ `QAudioDevice` value type (`audioDevice` has no QML class name `AudioDevice` for `required property` declarations). Wrapper components like `SoundVoicePool` accept `required property MediaDevices mediaDevices` and bind `pool.mediaDevices.defaultAudioOutput` directly on each inner `SoundEffect`.

### 1.4 Round-Robin Voice Pooling (`SoundVoicePool`)
Calling `.play()` on a `SoundEffect` that is already playing abruptly cuts off the previous playback and restarts it, causing audible clipping on rapid triggers.
- High-frequency UI sounds (`ui-click`, `ui-tick`, `key-type`, `key-delete`) use the inline `SoundVoicePool` component: **2 preloaded `SoundEffect` voices** that rotate round-robin, preferring an idle voice (`!v.playing && v.status === SoundEffect.Ready`). Since these clips are ~35–50ms and gated by 20–40ms cooldowns, 2 voices prevent overlap cutoff without unnecessary memory overhead.
- Low-frequency sounds (`panel-open`, `panel-close`, `lockscreen`, `charging-started`, system alerts, etc.) use single `SoundEffect` instances guarded by `status === SoundEffect.Ready`.

### 1.5 Asynchronous Boot-Anchored Lazy Pool (`Loader`)
All `SoundEffect` instances, `SoundVoicePool`s, and `MediaDevices` live inside:
```qml
Loader {
    id: soundPoolLoader

    active: MatusConfig.services.sound.enabled && MatusOverlays.shellReady
    asynchronous: true
}
```
- **Why `MatusStartService` + `asynchronous: true`?** `MatusSoundService` is anchored at boot in `MatusStartService` (`readonly property var sound: MatusSoundService`) and waits for `MatusOverlays.shellReady`, then incubates the pool asynchronously in the background. Without boot anchoring + `asynchronous: true`, the first user click would synchronously instantiate `MediaDevices` and ~30 `SoundEffect` objects on the 8ms QML thread, freezing the UI.
- **Incubation guard:** While `soundPoolLoader.active && !soundPoolLoader.item`, `_playUnchecked` returns early for non-path keys instead of falling through to `pw-play`.
- **Unload behavior:** When `MatusConfig.services.sound.enabled` becomes `false`, `soundPoolLoader` destroys all `SoundEffect`s, `SoundVoicePool`s, and `MediaDevices` (note: QtMultimedia `.so` shared libraries stay mapped in process memory until Quickshell restarts).

---

## 2. Public API & Usage

Import `qs.Services` and call one of the typed entry points on `MatusSoundService`:

```qml
import qs.Services

// Generic playback (routes by _categoryMap, checks enabled/gamemode/DND/cooldowns)
// Prefer MatusSoundService.keys.* constants for new callers to avoid key typos
MatusSoundService.play(MatusSoundService.keys.cameraShutter)

// UI interaction shorthand (defaults to "ui-click" when kind is empty)
MatusSoundService.playUi(MatusSoundService.keys.uiNav)
MatusSoundService.playUi(MatusSoundService.keys.uiToggleOn)

// Keyboard typing / backspace feedback
MatusSoundService.playKey(false) // "key-type"
MatusSoundService.playKey(true)  // "key-delete"
// Text-input helper: plays delete/type sound and returns newLen
_prevLen = MatusSoundService.playKeyEdit(_prevLen, text.length)

// Panel / drawer / overlay open & close
MatusSoundService.playPanel(true)  // "panel-open"
MatusSoundService.playPanel(false) // "panel-close"

// Settings preview (bypasses category toggles, cooldowns, and gamemode; still requires enabled)
MatusSoundService.playPreview("ui-click")
```

### 2.1 Category Routing, Volumes & Gating

Every sound key maps to a category in `_categoryMap`, which controls its toggle in `MatusConfig.services.sound` and its volume tier:

| Category | Config Toggle (`MatusConfig.services.sound.*`) | Volume Tier | Extra Gating |
| :--- | :--- | :--- | :--- |
| `ui` | `uiInteractions` | `uiVolume` | 20ms cooldown (`key-type`/`key-delete`), 40ms cooldown (other UI; `edit-enter`/`edit-exit`/`grid-sweep` exempt) |
| `panel` | `panels` | `uiVolume` | 60ms cooldown |
| `lock` | `lockUnlock` | `uiVolume` | — |
| `power` | `powerBattery` | `uiVolume` | — |
| `capture` | `captureRecording` | `uiVolume` | — |
| `timers` | `timersAlarms` | `alertsVolume` | — |
| `notifications` | `notifications` | `alertsVolume` | Suppressed when `MatusNotificationService.dndEnabled` is `true` |
| `system` | *(always on when enabled)* | `uiVolume` | Dialog/alert/bell/trash system feedback |

All `play()` calls are globally gated by:
1. `MatusConfig.services.sound.enabled`
2. `!(MatusGamemodeService.active && MatusConfig.services.gamemode.muteSoundEffects)`

---

## 3. Panel Sound Ownership Contract

To prevent double-firing open sounds when panels transition:
- **Managed `activeOverlay` surfaces** (`BarPopout`, `Sidebar`, `DynamicIsland`): `MatusOverlays.onActiveOverlayChanged` owns the **open** sound (`playPanel(true)`). Each surface only calls `playPanel(false)` on close.
- **Standalone / non-`activeOverlay` surfaces** (`PowerMenu`, `Launcher`, `Hub`, `DrawersContent`, `BarState`): Each surface owns both open and close via `playPanel(isOpen)` / `playPanel(reveal)`.

---

## 4. Adding a New Sound Effect

1. **Encode the asset** as 48 kHz, 16-bit mono PCM `.wav` in `quickshell/assets/sounds/`:
   ```bash
   ffmpeg -i input.ogg -ar 48000 -ac 1 -c:a pcm_s16le quickshell/assets/sounds/my_sound.wav
   ```
2. **Register the key** in `MatusSoundService.qml`:
   - Add a named constant to `keys` (e.g. `mySound: "my-sound"`).
   - Add `"my-sound": "<category>"` to `_categoryMap`.
   - Declare a `SoundEffect` (or `SoundVoicePool` if rapid-fire) inside `soundPoolLoader.sourceComponent` with `audioDevice: mediaDevices.defaultAudioOutput` and `source: Qt.resolvedUrl("../assets/sounds/my_sound.wav")`.
   - Expose `"my-sound": mySoundEffect` in `effects`.
3. **Verify** with `make qml-lint` and confirm no unused `.wav` files are left in `quickshell/assets/sounds/`.
