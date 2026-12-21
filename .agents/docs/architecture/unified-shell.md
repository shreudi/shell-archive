# Unified Shell Architecture (`quickshell/Modules/UnifiedShell`)

<!--
Agent Navigation Card:
- Domain: Unified Single-Surface Layer Shell Architecture
- Primary Surface: `matushell:shell` (WlrLayer.Overlay, ExclusionMode.Ignore)
- Primary Code Locations: `quickshell/Modules/UnifiedShell/`, `quickshell/Modules/Bar/`, `quickshell/Modules/Drawers/`
- Key Symbols: `ShellWindow`, `ShellMask`, `ShellBackgrounds`, `ShellOverlays`, `MatusOverlays`, `BarPopout`
- Related Docs: .agents/docs/architecture/bar-panels.md, .agents/docs/architecture/island-and-dashboard.md, .agents/docs/architecture/drawers.md, .agents/docs/architecture/capture-and-overlays.md
- Relevant Skills: code-structure, design-standard
-->

## 1. The Single-Surface Principle

Every primary desktop shell component — status bar, dock/launcher drawers, frame ring, popout panels, and connected popout backgrounds — renders inside **one fullscreen `PanelWindow` per monitor** (`matushell:shell`, `WlrLayer.Overlay`, `ExclusionMode.Ignore`).

```
┌─────────────────────────────────────────────────────────────────────────────┐
│ matushell:shell (Single Fullscreen PanelWindow per Monitor)                 │
│                                                                             │
│  z5 ┌────────────────────────────────────────────────────────────────────┐  │
│     │ ShellShortcuts (Non-visual GlobalShortcuts router)                 │  │
│  z4 ├────────────────────────────────────────────────────────────────────┤  │
│     │ DrawersContent (Dock + Launcher dynamic drawer & hitboxes)         │  │
│  z3 ├────────────────────────────────────────────────────────────────────┤  │
│     │ ShellOverlays (Sidebar (CC/Notifications), Dashboard, Media,   │  │
│     │ PowerProfile, SystemMonitor, Tray, toast window)               │  │
│  z2 ├────────────────────────────────────────────────────────────────────┤  │
│     │ BarContent (Widgets, dynamic sections, auto-hide geometry)         │  │
│  z1 ├────────────────────────────────────────────────────────────────────┤  │
│     │ ShellBackgrounds (Single blur pass: Frame Ring + Bar + Drawers +   │  │
│     │                   BarPopoutBackground connected shapes)            │  │
│  z0 ├────────────────────────────────────────────────────────────────────┤  │
│     │ Hover Sink (Full-window MouseArea preventing pointer poisoning)    │  │
│     └────────────────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────────────────┘
```

### Why One Surface?
1. **Seamless Blur & Compositing:** Hyprland and Wayland compositors blur each layer surface independently. Multiple overlapping surfaces cause dark halo seams and multi-pass compositor overhead. A single surface produces **one unified blur sample**.
2. **Zero Popout Desync:** Popout content and its backdrop shape animate synchronously on the same display frame clock.
3. **Unified Single-Window Architecture:** Consolidates drawers, bar, popouts, and island overlays into a single unified surface.

---

## 2. File Map & Responsibilities

| File | Path | Responsibility |
| :--- | :--- | :--- |
| `UnifiedShell.qml` | `quickshell/Modules/UnifiedShell/` | Thin root entry: Iterates `Variants` over `Quickshell.screens` to spawn a `ShellWindow` per monitor. Handles primary monitor detection (`barScreen`). |
| `ShellWindow.qml` | `quickshell/Modules/UnifiedShell/` | The `PanelWindow` definition: Sets `matushell:shell` namespace, `WlrLayer.Overlay`, `ExclusionMode.Ignore`, keyboard-focus escalation, dynamic input mask, and the z-stack of sub-loaders. |
| `ShellMask.qml` | `quickshell/Modules/UnifiedShell/` | Dynamic `Region` input mask: dumb union of the nullable mask items exposed by `BarContent`/`DrawersContent` (and their `Hitboxes/` owners) — the active-time clickability predicates live beside the state they read, not here. When popups are closed, all other screen regions pass through to desktop windows. When popups open, mask drops to `null` to capture click-outside dismissal scrim. |
| `ShellBackgrounds.qml` | `quickshell/Modules/UnifiedShell/` | All visual background geometry in one multi-effect blurred layer: the **blob field** (`BlobField.qml` — one SDF ShaderEffect unioning frame ring, float-free pill, bar waterdrop/section islands, drawers, dock preview, connected popouts, sidebar, and the dynamic-island notch from feeder descriptors; the mask frame ring, clip melts, and concaved-card trees were deleted). Each feeder exposes a `fieldFeed` grouping shapes, an optional dent, and deformation matrices; ShellBackgrounds unions these generically over its feeder list. See [../ui/advanced-masking.md](../ui/advanced-masking.md) Pattern 0 and the Island pair in [island-and-dashboard.md](island-and-dashboard.md) §3. |
| `ShellOverlays.qml` | `quickshell/Modules/UnifiedShell/` | Hosts item-hosted overlay panels via a declarative `_overlayDescriptors` table + `Repeater` of `OverlaySlot` `Loader` instances (warm: `sidebar` hosting CC + notifications view, `dashboard`; destroy-on-close: `powerProfile`, `mediaPlayer`, `systemMonitor`, `activeWindow`, `systemTray`, `taskbarPreview`) plus window-hosted `LazyLoader` instances (`powerMenu`, `hub`, destroy-on-close), all registered/unregistered automatically in `MatusOverlays`. The notification toast window (`Modules/Notifications/Notifications.qml`, `matushell:notifpopup`) is a persistent direct child that self-unmaps while empty. |
| `ShellShortcuts.qml` | `quickshell/Modules/UnifiedShell/` | Global Hyprland shortcuts router (`appid: matushell`); triggers overlay toggles via `MatusOverlays`. |
| `ReservationWindows.qml`| `quickshell/Modules/UnifiedShell/` | 4 invisible `PanelWindow` strips per screen (`matushell:reservation`, `ExclusionMode.Normal`) reserving space for window tiling. |

---

## 3. Z-Stack Execution Hierarchy

Inside `ShellWindow.qml`, children are stacked by z-index:

| z | Layer | Screen Scope | Description |
|---|---|---|---|
| **0** | Hover Sink | All screens | Full-window `MouseArea` (`hoverEnabled: true`, `acceptedButtons: Qt.NoButton`) preventing pointer velocity tracker poisoning (gotchas §14). |
| **1** | `ShellBackgrounds` | All screens | Base blurred background shapes (frame ring on all screens; bar/popout/dock shapes on primary screen). |
| **2** | `BarContent` | Primary screen | Top status bar widgets, sections, and auto-hide hitboxes. |
| **3** | `ShellOverlays` | Primary screen | Interactive popout panels and notification toast containers. |
| **4** | `DrawersContent` | Primary screen | Bottom dock and launcher drawer; stacked above bar for priority click events. |
| **5** | `ShellShortcuts` | Primary screen | Non-visual keyboard shortcut bindings. |

### Critical `anchors.fill` Propagation Chain
A Qt Quick `Loader` does **not** automatically resize loaded items to its parent geometry. `ShellOverlays` explicitly declares `anchors.fill: parent`. This screen-sized dimension cascades down through the native `Loader` → Panel root → `BarPopout` → `clickScrim`. Without it, the outside-click scrim collapses to `0×0`, preventing click-outside dismissal.

---

## 4. Coordination Hub (`quickshell/Core/MatusOverlays.qml`)

`MatusOverlays` is the central singleton orchestrator:

1. **Module Registry:** Content hosts publish their instances on creation (`barContent`, `drawersContent`, `dynamicIsland`, `activeOverlay`, `systemTrayPopup`, `taskbarPreviewPopup`, `activePopups`), and overlay loaders register/unregister via `registerOverlay`/`unregisterOverlay`.
2. **Dynamic Popup Counter (`activePopups`):** Tracks the number of open modal overlays. When `activePopups > 0`, `ShellWindow` sets input mask to `null` (capturing all mouse clicks) and disables bar auto-hide retraction.
3. **Direct Overlay Routing (`requestOverlay`):** Bar widgets, shortcuts, and services call `MatusOverlays.requestOverlay(key, methodName, args)` directly (which also resolves `controlCenter`/`notifications` `clickAction` routing and Dynamic Island delegation for `dashboard`/`powerMenu`). Non-loader actions call the host directly (e.g., `drawersContent.toggleLauncher()`, `taskbarPreviewPopup.hidePreview()`).

---

## 5. Two-Part Popout Render Contract (`BarPopout`)

Bar-anchored panels (Dashboard, Media Player, Power Profile, System Monitor, System Tray, Active Window) utilize `quickshell/Modules/Bar/Popout/BarPopout.qml`. The Control Center and notification panel instead render via the edge-docked sidebar (`quickshell/Modules/Bar/Sidebar/Sidebar.qml` + `SidebarBackground.qml`) — same two-part contract, own host:

- **Interactive Content Slot (z3):** Houses the interactive UI, lists, buttons, and sliders.
- **Connected Background Blur (z1):** Rendered by `BarPopoutBackground.qml` inside `ShellBackgrounds.qml` to share the unified blur layer.

### Geometry Contract
`BarPopout` calculates and exports geometry properties read directly by `BarPopoutBackground`:
- `bgX`, `bgY`, `bgWidth`, `bgHeight`
- Corner styling: `isRight`, `isLeft`, `doubleRoundedCorners`, `bottomCornerSize`, `contentSpatialProgress`.

The background half is **field-fed**: `BarPopoutBackground.fieldShapes` turns the body rect into one blob-field shape (docked-edge corners 0, open corners `Theming.radiusLg`, joins `[bar section, frame]`, float material on a non-connected bar) whose union with the bar/ring replaces the concave flare fillets and hugging `RoundCorner` extras. On a float-free bar, `barMiddle` is the pill shape, allowing connected-mode popouts to fuse to it while only the bar section at the popout anchor deforms. The two-part contract (content at z3, background at z1 sharing the blur layer) is unchanged; float popouts still draw the plain self-fading `Rectangle`.

---

## 6. External Surfaces Summary

| Surface | Namespace / Type | Lifecycle | Why Outside Unified Shell |
| :--- | :--- | :--- | :--- |
| **Space Reservations** | `matushell:reservation` | Persistent | Must use `ExclusionMode.Normal` to reserve tiling margins in Hyprland. |
| **On-Screen Display** | `matushell:osd` | Transient | Ephemeral overlay with independent hide timers for volume/brightness. |
| **Power Menu** | `matushell:powermenu` | On demand | `MatusCenteredModal` requiring modal focus for power confirmation. |
| **Confirm Popup** | `matushell:cc:popup` | On demand | `MatusCenteredModal` requiring modal focus for destructive actions. |
| **Area Picker / Snip** | `matushell:snip`, `matushell:snippreview` | On demand | Fullscreen capture overlay and preview toast. |
| **Color Picker Loupe** | `matushell:colorpicker` | On demand | Fullscreen GPU magnifying loupe surface. |
| **Wallpaper & Widgets**| `matushell:wallpaper`, `matushell:bgwidgets` | Persistent | Bottom background layer surfaces (`WlrLayer.Background`). |
| **Lockscreen** | `WlSessionLockSurface` | On lock | Secure session lock protocol surface (`ext-session-lock-v1`). |
| **Settings Hub** | `matushell:hub` (`MatusFloatingWindow`) | Lazy / Destroy-on-close | Standard xdg toplevel window (movable, resizable, tileable). |
| **Polkit Agent** | `MatusFloatingWindow` | On auth request | Standard xdg toplevel window for privilege escalation (avoids layer grab drop). |
