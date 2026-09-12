# Unified Shell Architecture

**Keywords:** unified shell, matushell:shell, ShellWindow, ShellMask, ShellBackgrounds, ShellOverlays, ShellShortcuts, ReservationWindows, MatusOverlays, BarPopout, BarPopoutBackground, one surface, caelestia, z-stack, input mask, popout.

**Focus:** How the entire shell renders on a single Wayland surface per monitor, the file responsibilities (modeled after caelestia's drawers architecture), and the two-part popout render contract.

---

## 1. The single-surface principle

Every shell surface — bar, dock/launcher drawer, frame ring, popout panels, popout backgrounds — renders inside **one fullscreen `PanelWindow` per monitor** (`matushell:shell`, `WlrLayer.Overlay`, `ExclusionMode.Ignore`). No panel owns its own window except deliberately external surfaces (see §5).

Why one surface: Hyprland blurs each Wayland surface independently. When bar/dock/frame backgrounds lived on separate surfaces, blur created visible seams at their boundaries. One surface = one blur sample = seamless result.

This mirrors caelestia's `Drawers` architecture: their `ContentWindow` is one fullscreen window whose children (`Panels`, bar, rounded-corner backgrounds, interactions) are plain `Item`s.

## 2. File map

The unified shell entry lives in `Modules/UnifiedShell/`; the two content modules it loads live in their own feature modules:

| File | Caelestia equivalent | Responsibility |
|---|---|---|
| `UnifiedShell.qml` (`Modules/UnifiedShell/`) | `Drawers.qml` | Thin entry: `Variants` over `Quickshell.screens` → `ShellWindow` per monitor. Holds the `barScreen` (primary) selection. |
| `ShellWindow.qml` (`Modules/UnifiedShell/`) | `ContentWindow.qml` | The ONE `PanelWindow`: namespace, layer, `ExclusionMode.Ignore`, keyboard-focus escalation, input mask, and the z-stack of Loaders below. |
| `ShellMask.qml` (`Modules/UnifiedShell/`) | `Regions.qml` | Input `Region` tree: union of interactive hitboxes exposed by `BarContent`/`DrawersContent`. Everything else passes through to windows below. |
| `ShellBackgrounds.qml` (`Modules/UnifiedShell/`) | `PanelBg` background layer | All visual backgrounds in one shadowed layer (single blur sample): frame ring, plus the hosted background modules — `BarBackground` (`Modules/Bar/BarBackground.qml`: float/waterdrop/hugging), `DrawerBackground` (`Modules/Drawers/DrawerBackground.qml`: dock drawer), `BarPopoutBackground` (`Modules/Bar/Popout/BarPopoutBackground.qml`: active popout). |
| `ShellOverlays.qml` (`Modules/UnifiedShell/`) | `Panels.qml` | Hosts every overlay panel behind warm/cold `MatusDestroyableLoader`s (CC + notification toasts preloaded via `LazyLoader`, notification panel/media/power profile warm, system monitor/tray/power menu/Hub cold) and consumes the `MatusOverlays` toggle signals. |
| `ShellShortcuts.qml` (`Modules/UnifiedShell/`) | `Shortcuts.qml` | All `GlobalShortcut`s (appid `matushell`); each emits the same `MatusOverlays` toggle signal as the corresponding bar widget click. |
| `ReservationWindows.qml` (`Modules/UnifiedShell/`) | `Exclusions.qml` | 4 invisible 1px-ish `PanelWindow`s per screen (`matushell:reservation`, `ExclusionMode.Normal`) claiming edge space the unified window cannot (it uses `ExclusionMode.Ignore`). |
| `BarContent.qml` (`Modules/Bar/`) | `BarWrapper` + `Bar` | Bar host: sections, widgets, auto-hide reveal state, section anchoring API (`getSectionForWidget`, `getSectionAnchorX`, `barBottomY`), plus `BarBackground.qml` and `BarAutoHideEvents.qml` siblings. Publishes itself to `MatusOverlays.barContent`. Primary-screen only. |
| `DrawersContent.qml` (`Modules/Drawers/`) | bottom-edge `Wrapper`s | Dock + launcher drawer host: reveal geometry (`targetWidth`/`targetHeight`/`reveal`/`revealProgress`), hover zones, keyboard focus request, focus-grab lifecycle, plus the `DrawerBackground.qml` sibling. Publishes itself to `MatusOverlays.drawersContent`. Primary-screen only. |

### Z-stack inside ShellWindow

| z | Content | Loader |
|---|---|---|
| 1 | `ShellBackgrounds` (all backgrounds) | always active, every screen |
| 2 | `BarContent` | primary screen only |
| 3 | `ShellOverlays` | primary screen only |
| 4 | `DrawersContent` (above bar for click-priority) | primary screen only |
| 5 | `ShellShortcuts` (non-visual) | primary screen only |

Content beyond backgrounds only exists on the primary screen — mirrors the pre-unification single-bar behavior and avoids duplicating sub-panels per monitor. `ShellBackgrounds` still runs on every screen for the frame ring; it suppresses bar/dock/popout backgrounds via the `hasBar`-style gates.

**Load-bearing `anchors.fill` chain:** a `Loader` never resizes its loaded item, so `ShellOverlays`' root `anchors.fill: parent` is what feeds screen-sized geometry down the whole chain (`MatusDestroyableLoader`s → panel roots → `BarPopout` root → `clickScrim`). Without it the chain collapses to 0×0 — **silently**: the popup card still renders and receives input (`popoutHost` self-sizes, and Qt Quick does not clip input to ancestor bounds), but with the mask `null` while a popup is open, outside clicks are swallowed by the surface instead of closing it.

## 3. Coordination: `Core/MatusOverlays.qml`

Caelestia equivalent: `ShellState` + per-screen `ScreenState`. `MatusOverlays` is a singleton hub with three documented sections:

1. **Registry** — content modules publish themselves during construction; hosts read back: `barContent` (BarContent), `drawersContent` (DrawersContent), `activeOverlay` (open `BarPopout`, read by `BarPopoutBackground`), `systemTrayPopup`, `activePopups` (open counter gating mask/keyboard-focus/bar-reveal).
2. **Toggle signals** — bar widgets and `ShellShortcuts` *emit*; `ShellOverlays`/`DrawersContent` *consume*. Emitters never hold panel references, so a bar widget can toggle a panel without importing it.
3. **Helpers** — `isMonitorFullscreen()` shared by bar, backgrounds, and reservations.

`shellReady` (config + both content modules loaded) gates the boot fade-in (`ShellWindow.revealOpacity`) and the reservation windows' `visible`.

## 4. Popouts: the two-part render contract

Bar-widget panels (Control Center, notification panel, media player, power profile, system monitor, tray menu) use `Modules/Bar/Popout/BarPopout.qml` — a bar-anchored popout host with anchor-widget/section positioning, pending-bar-reveal parking, and the sliding-curtain animation, rendered as a plain `Item` at z3.

Rendering is split across the z-stack on purpose (both parts inside the same surface):

- **Content** (z3): interactive panel UI inside the popout's `contentSlot`.
- **Background** (z1): connected-mode blur surface with concave rounded corners and tuck seams, rendered by `Modules/Bar/Popout/BarPopoutBackground.qml` inside `ShellBackgrounds`, so it shares the single background blur layer with the frame ring/bar/dock.

The two communicate through `MatusOverlays.activeOverlay` plus the geometry contract exported by `BarPopout`: `bgX`/`bgY`/`bgWidth`/`bgHeight` and the corner vocabulary (`isRight`/`isLeft`/`doubleRoundedCorners`/`tuckLeft`/`tuckRight`/`bottomCornerSize`/`contentSpatialProgress`). Keep the two files' vocabularies in sync.

`MatusCenteredModal` (`Components/Overlays/`) is deliberately NOT part of this contract: centered prompts (confirm popup, power menu) own their separate `PanelWindow` — they don't connect to the bar and don't need the unified blur layer.

## 5. What stays outside the unified surface

| Surface | Namespace | Why separate |
|---|---|---|
| Reservations | `matushell:reservation` | Must use `ExclusionMode.Normal`; the unified window ignores exclusion. |
| OSD | `matushell:osd` | Independent transient surface, own timing. |
| Notification toasts | `matushell:notifpopup` | Popup-level surface; the *service* wiring lives inside `ShellOverlays`. |
| Centered modals | `matushell:cc:popup`, `matushell:powermenu` | `MatusCenteredModal` windows. |
| Screen corners | `matushell:screencorners` | Independent overlay above everything. |
| Wallpaper / background widgets | `matushell:wallpaper`, `matushell:bgwidgets` | Background/bottom layers. |
| Lockscreen | `WlSessionLock` | Session lock protocol, not a layer surface. |
| Hub, Polkit | xdg toplevel | Regular windows matched by Hyprland window rules. |

## 6. Data flow examples

**Bar widget click → popout:**
widget `onClicked` → `MatusOverlays.toggle<X>()` → `ShellOverlays` Connections → loader `.toggle()` → panel's `BarPopout.open()` → `activePopups++`, position from bar sections/anchor widget → content at z3, background at z1 via `activeOverlay` → mask drops to `null` (full-surface input) → close on scrim/Esc → `closeFinished` → `activePopups--`.

**Shortcut → launcher:**
`GlobalShortcut` → `MatusOverlays.toggleLauncher()` → `DrawersContent` → launcher Loader toggle → drawer reveal animation + `MatusFocusGrab` + `keyboardFocus: OnDemand`.
