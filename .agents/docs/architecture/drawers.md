# Drawers & Dock Architecture (`quickshell/Modules/Drawers`)

<!--
Agent Navigation Card:
- Domain: Bottom Drawer, Dock, App Launcher, Window Tracking, and Command Registry
- Primary Surface: `matushell:shell` (DrawersContent at z4, DrawerBackground at z1)
- Primary Code Locations: `quickshell/Modules/Drawers/`, `quickshell/Modules/Drawers/Dock/`, `quickshell/Modules/Drawers/Launcher/`, `quickshell/Services/MatusTaskbarService.qml`
- Key Symbols: `DrawersContent`, `DrawerBackground`, `Dock`, `DockPreview`, `Launcher`, `LauncherCommands`, `MatusTaskbarService`
- Related Docs: .agents/docs/architecture/unified-shell.md, .agents/docs/architecture/bar-panels.md, .agents/docs/backend/architecture.md
- Relevant Skills: code-structure, design-standard
-->

## 1. Overview & Unified Content Surface

The **Drawer** is Matushell's bottom-anchored container unifying the **Dock** and the **App Launcher** into a single continuous surface. The dock stays bottom-anchored when the bar is on the left/right — there is no vertical dock (deferred).

```
┌─────────────────────────────────────────────────────────────────────────────┐
│ Drawers Container States (quickshell/Modules/Drawers/DrawersContent.qml)               │
│                                                                             │
│ 1. Hidden: Retracted below screen edge                                      │
│                                                                             │
│ 2. Dock Mode: Pinned or revealed on bottom hover                            │
│    ┌─────────────────────────────────────────────────────────────┐          │
│    │ [Grid] [Pinned Apps...] | [Active Toplevel Windows...]      │          │
│    └─────────────────────────────────────────────────────────────┘          │
│                                                                             │
│ 3. Launcher Mode: Morphs width & height dynamically                         │
│    ┌─────────────────────────────────────────────────────────────┐          │
│    │ Dynamic View: AppView / ClipboardView / Calc / Wallpaper    │          │
│    │ ┌─────────────────────────────────────────────────────────┐ │          │
│    │ │ Search Box (>command prefix support)                    │ │          │
│    │ └─────────────────────────────────────────────────────────┘ │          │
│    └─────────────────────────────────────────────────────────────┘          │
└─────────────────────────────────────────────────────────────────────────────┘
```

- **Content (`DrawersContent.qml`):** Renders on `matushell:shell` at z4 (stacked above the status bar at z2 to give launcher search and outside-click scrim priority).
- **Background (`DrawerBackground.qml`):** Rendered inside `ShellBackgrounds.qml` at z1, sharing the single blur/shadow pass with the frame ring and bar. The connected drawer feeds blob-field shapes (`DrawerBackground.fieldShapes`) — the union with the frame ring / dock body replaces the curtain clip and the concaved card; the legacy trees were deleted.
- **Reveal/close motion:** Connected drawer reveal uses the same gentle jelly spring as the island, deforming the field shape and content together. On close, `DrawerBackground.dent` sends a separate close-biased spring into the frame band, including launcher-only slide sessions when the dock is disabled.

**Drawer chrome fade (`DrawerBackground`):** follows the shell-wide chrome fade model (canonical doc: [bar-panels.md](bar-panels.md) §1.4). Every drawer style is drawn inside the shared `shellBackground` layer and stays at local opacity `1` — the layer applies the user fade (`Theming.shellSurfaceOpacity`) once for the whole silhouette; OLED mode resolves it to `1` (opaque black).

**Dock icon styles (`DockContent.qml`):** Hub-selectable via `MatusConfig.dock.style`, clamped to `simple`/`material` in `MatusConfig`. `simple` renders plain icons with a hover highlight and running dots. `material` (`Theming.dockMaterial`) wraps each icon in an M3 shape container (`MaterialShape`) that morphs on activation, hides the running dots, and monochrome-tints icons through `MatusIconThemeService` — a lazily instantiated singleton that indexes the `yet-another-monochrome-icon-set` theme (AUR: `yamis-icon-theme-git`) on first material-mode use, falling back to `Quickshell.iconPath` for unknown icons. In simple mode, icon tint/saturation/contrast/brightness are Hub sliders clamped in `MatusConfig`.

---

## 2. Window Tracking & App Management (`MatusTaskbarService.qml`)

The Dock is driven by `quickshell/Services/MatusTaskbarService.qml`, which interfaces with Wayland toplevels and system desktop files:

### 2.1 Foreign Toplevel Management
- Integrates with `Quickshell.Wayland.ToplevelManager` to track all open application windows across workspaces.
- Exposes reactive window properties: `toplevels`, `activeToplevel`, `fullscreenToplevels`.
- Dispatches window actions: `activate()`, `close()`, `minimize()`, `maximize()`.

### 2.2 Desktop Entry Resolution & Launching
- Uses `DesktopEntries` to match running toplevel window app-ids to `.desktop` launcher entries.
- Resolves application icons, names, categories, and exec lines.
- **`$HOME` Working Directory Fix:** Launches applications with `workingDirectory: Quickshell.env("HOME")` to prevent CLI apps and daemons from inheriting shell configuration paths.

### 2.3 Pinned Apps Model
- Manages user-configured pinned applications stored in `MatusConfig.dock.pinnedApps`.
- Unifies pinned apps and running unpinned toplevels into a single reactive list model.

### 2.4 Launch Feedback (Bouncing Dock Icons)
- `MatusTaskbarService.launchApp()` records a `_launching` marker (lowercased appId → wall-clock start); `DockContent` binds `launching` via `isLaunching()` (property reads inside the call keep the binding reactive).
- Markers clear when `_updateApps()` finds a matching entry with windows, or a 2s sweep timer drops entries older than 10s (failed / single-instance launches).
- While launching, the dock icon runs a macOS-style loop on `MatusMotion` tokens: hop away from the dock edge → fall with a landing squash → recover, composed as `transform: [Scale, Translate]` beside the hover `scale`. The transform list ignores `transformOrigin`, so the squash `Scale` pins its `origin` to the dock edge manually (centered x, edge y) to avoid a lateral shift. When the window appears mid-bounce, a `bounceFinish` parallel settles the props to rest instead of snapping.

---

## 3. Dock Window Previews (`DockPreview.qml`)

Hovering over a running application icon in the dock summons a live window preview card:
- **`DockPreview.qml`:** A detached card floating above/below the target app icon (clamped to the screen edges), showing live `ScreencopyView` thumbnails, window title, close button, and activation on click.
- **`DockPreviewBackground.qml`:** Plain rounded rectangle (`Theming.surface`, `MatusConfig.dock.floatRadius`) at the exact content rect, hosted inside `ShellBackgrounds.qml` so the shared shell-wide fade applies once for the whole silhouette (see [bar-popouts.md](bar-popouts.md) §2.3); OLED mode resolves it to `1` (opaque black). No blob-field feeder — the card is intentionally detached from the dock silhouette.
- Displays window title, close button, and activation on click.

---

## 4. Input Masking & Hitbox Zones

Because `DrawersContent` lives on the fullscreen overlay window, `quickshell/Modules/UnifiedShell/ShellMask.qml` uses a dynamic `Region` tree:

| Hitbox Region | Condition for Active Geometry | Purpose |
| :--- | :--- | :--- |
| `dockEdgeHitbox` | `dockHoverZoneActive` | Thin bottom bezel strip that catches mouse entry to reveal dock. |
| `dockContentHitbox` | `reveal` | Covers the visible dock / launcher viewport. |
| `dockBufferHitbox` | `dockHoverZoneActive && reveal` | Buffer zone above the dock preventing accidental close on mouse drift. |
| `launcherHitbox` | `launcherActive` | Fullscreen scrim; captures clicks outside the launcher to close it. |

Vertical Island/Dashboard mirror the dock edge pattern at the top: a full-width top-edge strip reveals the Island at rest, the Island body expands immediately, and without an Island the same strip opens the dashboard. Height grows on reveal (top-anchored, so growing keeps a stationary cursor hovered); the dock shrinks because it is bottom-anchored. See [island-and-dashboard.md](island-and-dashboard.md) §4.

---

## 5. Launcher Command Plugin Registry (`LauncherCommands.qml`)

The launcher provides an extensible plugin registry in `LauncherCommands.qml`:

### 5.1 Command Types
1. **View Commands:** Dynamically load a dedicated sub-view into the drawer:
   - `>apps` (`AppView.qml`): Application search and category filters.
   - `>clip` (`ClipboardView.qml`): Clipboard history with daemon-assisted thumbnail decoding.
   - `>calc` (`CalculatorView.qml`): Live expression evaluator.
   - `>emoji` (`EmojiView.qml`): Categorized emoji picker with copy-on-click.
   - `>wall` (`WallpaperView.qml`): Live wallpaper carousel with instant dry-run recoloring.
   - `>scheme` (`SchemeView.qml`): Matugen scheme type picker — swatch rows with live dry-run trios, same list and apply flow as the Hub's ThemeSettings.
2. **Action Commands:** Execute immediate functions without switching views:
   - `>settings` → Invokes `MatusOverlays.requestOverlay("hub")`.
   - `>dark` / `>light` / `>smart` → Invokes `Theming.setThemeMode(...)` (persist + recolor; smart defers the flip to matugen output).
   - `>random` → Invokes `MatusWallpaperService.applyRandomWallpaper()` behind the gamemode IPC lock (same guard as `WallpaperIpc.random`).
   - `>lock` → Invokes `Hyprland.dispatch("lockscreen")`.
   - `>snip` → Triggers screen snipping overlay.

---

## 6. Warm Loading & Close Lifecycle

The Launcher is hosted inside native `Loader { asynchronous: true }` in `DrawersContent.qml`:
- **First Open:** Asynchronously incubates QML delegates without stuttering the display frame.
- **On Close:** Retains state in RAM; resets search field text and active selection.
- **On Sleep / Screen Off:** Flushed on `sleepRequested` / `lockRequested` / `screenIsOff` to reclaim memory.
