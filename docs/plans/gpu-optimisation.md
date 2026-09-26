### 1. GPU & Scene Graph Rendering (Active Stutter & Frame Drops)

| Severity | Anti-Pattern | Location | Root Cause & Impact |
| --- | --- | --- | --- |
| HIGH | Continuous FBO Reallocation During Resizing | `WallpaperView.qml:243,250`<br>`WallpaperPicker.qml:306,313` | Delegate wpCard animates width during carousel navigation while holding active `layer.enabled: true` and MultiEffect masks. Qt reallocates GPU offscreen framebuffer textures every single frame across visible delegates, causing micro-stutters during scrolling. |
| HIGH | Interactive UI Trapped in Root FBO Shadow | `LockscreenSurface.qml:203-220` | mainCard has `layer.enabled: true` and MultiEffect shadow, wrapping the entire interactive lock screen (subCard, live clock, avatar, password dots, errors, power button). Every keystroke or clock tick forces the entire lockscreen FBO to re-render. |
| HIGH | Permanent Multi-FBO Clock Display | `PixelClock.qml:86,101,154,169,215,230` | Allocates 6 permanent widget-sized FBO layers feeding 3 MultiEffect masks for background desktop clock display. |
| MEDIUM | Overuse of MultiEffect for Basic Rounded Clipping | `PowerProfileToggle.qml:86,100`<br>`PowerMenu.qml:354,366`<br>`LockPowerButton.qml:54,67`<br>`SnipThumbnail.qml:162,171`<br>`MediaPlayerContent.qml:90,109` | Allocating pairs of `layer.enabled: true` items feeding MultiEffect solely to clip child rectangles/images to a corner radius. Can be replaced with zero-FBO ClippingRectangle or MatusMaskedImage. |
| MEDIUM | Ripple FBO Left Permanently Enabled | `PlayPauseButton.qml:179,222`<br>`MediaShapeButton.qml:71,112` | Unconditionally enables `layer.enabled: true` on ripple items even when idle. |
| MEDIUM | Redundant / Nested `clip: true` | `BarPopout.qml:292,300`<br>`LauncherList.qml:45,54`<br>`NotificationPanel.qml:468,481`<br>`StyledTextInput.qml:193,212`<br>`NetworkDetail.qml:80,146,233` | Outer container and inner scrollable view both set `clip: true`, forcing Qt Scene Graph to push and pop redundant scissor states for the exact same geometry. |
| LOW | Ghost Scene Graph Nodes (`opacity: 0` without `visible: false`) | `MatusFabMenu.qml:102`<br>`BarPopout.qml:301`<br>`ClockProgress.qml:273`<br>`TodoList.qml:328` | Items hidden via `opacity: 0` remain `visible: true`, forcing Qt Scene Graph to traverse and dirty-check hidden subtrees. |

### 2. Services, Timers & Main-Thread Event Loops

| Severity | Anti-Pattern | Location | Root Cause & Impact |
| --- | --- | --- | --- |
| HIGH | 30 FPS Background Timer in Inactive Popout | `MatusStopwatchService.qml:65-74` | `Timer { interval: 33; running: root.active }` runs at ~30 FPS continuously across the entire session when a stopwatch is active, even when the Dashboard popout is completely closed. |
| MEDIUM | 100ms Background Timer in Inactive Popout | `MatusTimerService.qml:80-94` | `Timer { interval: 100; running: root.active }` ticks at 10 Hz in the background for running timers when Dashboard is closed. |
| HIGH | CAVA 60 FPS JSON.parse on Single QML Thread | `MatusDaemonService.qml:90-126`<br>`MatusCavaService.qml:94-108` | Go daemon sends JSON visualizer bar arrays over the Unix socket. QML thread executes JSON.parse 30–60 times per second during audio playback, creating heavy GC churn in the V4 JS engine. |
| MEDIUM | Workspace Map Full Object Recreation in Bindings | `Workspaces.qml:20-37,122-132` | `property var wsMap: { const map = {}; ... return map; }` rebuilds a fresh JS dictionary and iterates all workspaces on every workspace/focus update, invalidating all dependent bindings across bar delegates. Also creates per-dot Connections solely for debug logging. |

### 3. Lifecycle, Window Allocation & Memory Management

| Severity | Anti-Pattern | Location | Root Cause & Impact |
| --- | --- | --- | --- |
| HIGH | Eager Startup Instantiation of Capture Overlay Windows | `shell.qml:39-43`<br>`ScreenSnip.qml`<br>`ScreenRecorder.qml`<br>`ColorPicker.qml` | Instantiates `Variants { model: Quickshell.screens }` creating per-screen PanelWindow instances (AreaPickerOverlay, ColorPickerOverlay, SnipThumbnail), compiling shaders, tracking client windows, and retaining Wayland surfaces in VRAM from boot. |
| HIGH | Synchronous Multi-Tab Pre-Warm Spike in Dashboard | `DashboardContent.qml:53-64` | 200ms after opening Dashboard, prewarmTimer simultaneously sets `weatherLoader.active = true`, `clockLoader.active = true`, and `notesLoader.active = true`, compiling and laying out three complex subtrees at once during the open animation. |
| MEDIUM | Unflushed Warm Loader in Drawers | `DrawersContent.qml:201-214` | launcherLoader (`retainOnClose: true`) and nested command view loaders (Wallpaper, Calculator, Emojis, Clipboard) do not connect to MatusIdleService / MatusOverlays flush signals, keeping loaded views resident across sleep and lock. |
| MEDIUM | Synchronous Loading on Heavy Popouts | `ShellOverlays.qml:116-146` | systemMonitorLoader (liquid shaders + metric rings) and hubLoader (full settings hub) are instantiated synchronously on button click without `asynchronous: true`. |
| MEDIUM | Unbounded Device Lists Using Repeater in Flickable | `BluetoothDetail.qml:186-248`<br>`AudioDeviceList.qml:63-95` | Uses Repeater inside Flickable instead of virtualized ListView for dynamic device lists, instantiating all delegate items upfront. |

## Implementation Plan

1. Scope: All Critical Fixes (P1–P4 across rendering, timers, IPC, and lifecycle).
2. AreaPicker Overlays: Lazy-Init-Then-Keep-Warm (load on first capture shortcut trigger, keep resident until sleep/lock).
3. Dashboard Tabs: Pure On-Demand (remove synchronous 200ms bulk pre-warm; load Weather, Clock, and Notes tabs only when clicked).
4. FBO Masking: Replace MultiEffect FBO Masks with zero-allocation ClippingRectangle and MatusMaskedImage.

## Work Packages

```
Phase 1: GPU & Scene Graph Anti-Patterns
├── 1.1 Replace Wallpaper carousel FBO masks with ClippingRectangle (WallpaperView.qml, WallpaperPicker.qml)
├── 1.2 Decouple Lockscreen surface shadow FBO from interactive child UI (LockscreenSurface.qml)
├── 1.3 Replace MultiEffect masks with ClippingRectangle / MatusMaskedImage (PowerProfileToggle, PowerMenu, LockPowerButton, SnipThumbnail, MediaPlayerContent)
├── 1.4 Gate ripple layer.enabled to active animation states (PlayPauseButton, MediaShapeButton)
└── 1.5 Eliminate redundant clip: true nesting and add visible: opacity > 0 guards

Phase 2: Timers, Background CPU & Event Churn
├── 2.1 Throttle MatusStopwatchService (33ms -> wall-clock on-demand) when Dashboard is closed
├── 2.2 Throttle MatusTimerService / MatusPomodoroService background tick rate when popout is closed
├── 2.3 Optimize Workspaces.qml (remove wsMap binding churn and per-dot Connections)
└── 2.4 Verify Go daemon CAVA frame suppression & silence hysteresis

Phase 3: Lifecycle, Memory & Loader Architecture
├── 3.1 Convert AreaPicker overlays to Lazy-Init-Then-Keep-Warm with idle flush
├── 3.2 Switch DashboardContent to pure on-demand tab loading (remove 200ms prewarm timer)
├── 3.3 Add idle/lock/screen-off flush hooks to DrawersContent launcherLoader
├── 3.4 Add asynchronous: true to systemMonitorLoader and hubLoader in ShellOverlays
└── 3.5 Convert BluetoothDetail and AudioDeviceList from Repeater to ListView
```
