# Desktop Menu & Edit Mode Architecture

<!--
Agent Navigation Card:
- Domain: Desktop Right-Click Menu & Background-Widget Edit Mode
- Primary Surfaces: `matushell:desktopmenu` (`WlrLayer.Overlay`), `matushell:editmode` (`WlrLayer.Overlay`), `matushell:bgwidgets` (lifted to `WlrLayer.Top` while active)
- Primary Code Locations: `quickshell/Core/MatusEditMode.qml`, `quickshell/Core/MatusWidgetRegistry.qml`, `quickshell/Core/EditModeLogic.qml`, `quickshell/Core/EditModeMath.js`, `quickshell/Modules/Background/DesktopMenu/`, `quickshell/Modules/Background/EditMode/`
- Key Symbols: `MatusEditMode`, `MatusWidgetRegistry`, `EditModeLogic`, `DesktopMenuWindow`, `DesktopMenuCard`, `EditModeChrome`, `EditModeChromeWindow`, `EditModeToolbar`, `EditModeDrawer`, `CardPoster`, `EditWidgetMenu`, `EditWidgetConfigPanel`
- Related Docs: .agents/docs/architecture/background-widgets.md, .agents/docs/architecture/unified-shell.md, .agents/docs/constraints/gotchas.md, .agents/docs/constraints/performance.md
- Relevant Skills: code-structure, design-standard
-->

## 1. Overview & Primary-Only v1 Scope

Right-clicking empty desktop space on `matushell:bgwidgets` (or `matushell:wallpaper` when delegated/empty) opens `matushell:desktopmenu`, offering **Edit Desktop** (primary monitor only in v1), **Change Wallpaper**, and **Settings**. Entering edit mode (`Super+Alt+E` / `matushell:editModeToggle` or the desktop menu) transforms the primary desktop into a shrunken interactive sandbox card framed by a frosted wallpaper backdrop (`EditModeBackdrop`), top concaved toolbar (`EditModeToolbar`), and optional left-side widget catalog drawer (`EditModeDrawer`).

- **Primary-only v1:** `MatusEditMode.openEditMode` pins editing to `Quickshell.screens[0]`, and `DesktopMenuCard` hides **Edit Desktop** on secondary screens (`canEditDesktop`) so secondary-monitor right-clicks never enter a half-mapped state.
- **Edit-mode interaction guards:** While `MatusEditMode.presented` is true, normal shell popouts (`BarPopout`, `Sidebar`, `DrawersContent`, `DynamicIsland`) and `ShellShortcuts` popout toggles are suppressed. `openEditMode` also guards against `MatusLockService.locked`, `lockPending`, `MatusIdleService.screenIsOff`, and `MatusPolkitService.isActive`.

---

## 2. Layer Stack, Shrink Stage & Masks

During active edit mode (`MatusEditMode.active`), three surfaces coordinate on the primary screen:

| Layer | Surface | Role |
|---|---|---|
| `WlrLayer.Overlay` | `matushell:editmode` (`EditModeChromeWindow`) | Top toolbar, catalog drawer, per-widget context menu, and options panel. Uses `FocusScope` + `Keys.onPressed` (`Esc` ladder, `Ctrl+Z` / `Ctrl+Shift+Z`). |
| `WlrLayer.Top` | `matushell:bgwidgets` (`BackgroundWidgets`) | Lifted above windows (`WlrLayer.Bottom` on exit so the expand animation settles behind windows). Hosts `EditModeBackdrop`, `CardPoster`, and the transformed `desktopStack` (visualiser + `BackgroundWidgetEntry` wrappers). |
| `WlrLayer.Overlay` (inactive mask) | `matushell:shell` (`ShellWindow`) | Shrinks `shellStage` inside the card (`showBar` / `showDock` in bar/dock/style tabs), drops `mask` to `emptyMask`, and drops `keyboardFocus` to `None`. |

- **Chrome input mask (`EditModeChromeWindow`):** Restricts pointer capture via `mask: Region` to `{ toolbarItem, drawerItem, menuItem, panelItem }` so clicks pass through to the widget canvas beneath. Whenever a child `MatusSplitButton` / `MatusSearchDropdown` reparents a flyout onto `chromeWindow.contentItem`, `_flyoutOpen` temporarily drops `mask` to `null` so the flyout's dismiss backdrop and options remain clickable.
- **Instant action dismiss (`DesktopMenuWindow`):** Clicking outside or pressing `Esc` plays the 350ms `DesktopMenuCard` exit (`closeDesktopMenu()`), whereas choosing an action (**Edit Desktop**, **Change Wallpaper**, **Settings**) calls `MatusEditMode.finishDesktopMenuClose()` synchronously before opening the target UI so `DesktopMenuWindow` unmaps immediately and never lingers on `Overlay` or triggers `gotchas.md` §12 `OnDemand -> Top/None` refocus.

---

## 3. Workspace Preparation & Focus-Bounce Protocol

1. **Clean empty workspace:** If the target monitor's current workspace already has windows, `_prepareWorkspace()` searches for an empty regular workspace (or allocates one via `MatusLockService.allocateEmptyWorkspaces`) and switches to it during the 260ms `entryDelayTimer`, recording `targetWorkspaceId` so exit anchors cleanly back.
2. **Stale special-workspace focus bounce (`gotchas.md` §12):** Hyprland's `activespecial` close onto an already-empty workspace leaves `Desktop::focusState()->m_focusWindow` pointing at the closed special window; lifting `matushell:bgwidgets` to `Top` (`None`) and later unmapping `Overlay` surfaces would otherwise reopen the special workspace. `_prepareWorkspace()` detects `_staleSpecialFocus[monName]` and bounces `curWs -> tempEmptyWs -> curWs` while `MatusEditMode.focusBounceActive` pins `WallpaperParallaxState.wsId` to `targetWorkspaceId`.
3. **Teardown order (`gotchas.md` §12):** `closeEditMode()` calls `_anchorWorkspace(root.monitor)` 50ms before dropping `_focusHeld` (`focusReleaseTimer`) and again on `_settlingClose` 50ms before unmapping (`unmapHoldTimer`). `_animatingOut` watches `progressAnim.running || revealAnim.running` alongside `Math.abs(...)` so `curveDefaultSpatial` overshoot never triggers premature close teardown at zero-crossings.

---

## 4. Registry, Custom Items & Undo/Redo

- **`MatusWidgetRegistry`:** Catalogs all 19 background widget types (`id`, `name`, `category`, `icon`, `settingsRoute`, `configPath`). Array-backed widgets (`customImage`, `sticker`) use compound `registryId`s (`"<type>:<itemId>"`); `baseId()` / `itemId()` / `arrayListKey()` let selection, menus, config subpages, and undo/redo work uniformly for both singleton nodes and per-item array entries, while `isEnabled()` aligns container counts (`images.length > 0` / `stickers.length > 0`) with `BackgroundWidgetPreviewCatalog`.
- **Closure history stacks:** `undoStack` / `redoStack` (capped at `EditModeMath.undoLimit = 50`) store `{ undo, redo }` closures reassigned immutably so QML bindings (`canUndo`, `canRedo`) update. `BackgroundWidgetWrapper` syncs `initialX` / `initialY`, preserves the declarative `cfg.scale` binding across resizes (`resizeCommitted`), and batches position clamping with scale into a single undo entry.

---

## 5. Pure Math & Helpers (`EditModeMath.js` / `EditModeLogic.qml`)

- `viewportGeometry(input)`: Computes shrunken card `scale`, `centerX`, `shiftedX` (when `EditModeDrawer` is open), `y`, and `drawerX/Y/Height`.
- `atProgress(geometry, t, drawerT)` / `cardX(geometry, drawerT)`: Interpolates the card transform; exposed centrally as `MatusEditMode.currentTransform` and `MatusEditMode.cardCornerRadiusForScale(scale)` for `ShellWindow`, `BackgroundWidgets`, and `CardPoster`.
- `revealAt(reveal, centreX, spanW, band)`: Drives the left-to-right sweep reveal for outlines and corner pips (`MatusMotion.editRevealBand`).
- `anchorBeside(rect, panelW, panelH, winW, winH, spacingGap)`: Places `EditWidgetMenu` and `EditWidgetConfigPanel` cleanly to the left or right of the target widget.
- `resolveEscape(state)`: Enforces the `Esc` precedence ladder (`closeWidgetMenu` → `closeDrawer` → `clearSelection` → `exit`).
