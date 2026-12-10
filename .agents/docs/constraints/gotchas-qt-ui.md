# Quickshell & Wayland Gotchas: Qt Scene Graph, Layouts & UI Lifecycle

<!--
Agent Navigation Card:
- Domain: Qt Scene Graph, FBO/MultiEffect/Blur, ScriptModel/FolderListModel, Variants, Layouts, Anchors, Loaders & activePopups
- Index: .agents/docs/constraints/gotchas.md
- Key Symbols: `MultiEffect`, `ClippingRectangle`, `ScriptModel`, `FolderListModel`, `Variants`, `Loader`, `LazyLoader`, `activePopups`
- Related Docs: .agents/docs/constraints/performance.md, .agents/docs/ui/advanced-masking.md
- Relevant Skills: code-review, design-standard
-->

## 5. List Recreation Stutter (`ScriptModel`)
*   **Problem:** Assigning a JavaScript array to a QML view model forces QML to recreate the entire delegate list on every update. This breaks enter/exit animations and causes visual stutter.
*   **Rule:** Use Quickshell's built-in `ScriptModel` for lists that update incrementally.
*   **Pattern:** Specify `objectProp` to track object identity (e.g., `notifId`) so the list calculates minimal updates:
```qml
ListView {
    model: ScriptModel {
        objectProp: "notifId"
        values: MatusNotificationService.popups
    }
}
```
*   **Note (QObject lists):** For lists of QObject wrappers (e.g. `BluetoothDevice`), use `comparisonMode: ObjectComparison.Identity` instead of `objectProp`/`Structure` mode — structural comparison walks every exposed property, so a `name`/`connected` flip registers as remove+insert and recreates delegates. Identity mode diffs by QObject pointer: delegates are reused, moved, or updated in place. See `MatusBluetoothService.pairedDevicesModel`.
*   **Note (change + move combos):** The diff (`scriptmodel.cpp updateValuesUnique`) silently drops a value update that lands together with a row move — the move branch relocates the *stale* object, and `dataChanged` only fires for objects whose index is unchanged in the diff walk. A `map`+`sort` toggle (flip a flag + float to top in one reassignment) therefore shows stale delegate state, position-dependently. Split it into two reassignments: first the new object at its *original* index (aligned → `dataChanged`), then a reordered copy of the same references (pure move → glide transitions still work). See `MatusNotesService.togglePin`.


---

## 6. List Delegate Binding Loops
*   **Problem:** Binding the `height` of a list delegate (`NotificationCard`) to the height of its child `ColumnLayout` triggers QML layout engine recursion warnings (`Binding loop detected for property "height"`).
*   **Rule:** Never use `ColumnLayout` as the root element inside resizing delegates.
*   **Pattern:** Use a standard QML `Column` and position elements using explicit `x` offsets rather than `Layout.margins`.


---

## 7. Anti-Aliasing Destruction (Hyprland Blur & MultiEffect)
*   **Problem:** If you apply transparency directly to the color of shapes (e.g. `Theming.withAlpha(color, 0.8)`) and then use them in a `MultiEffect` mask or blur them with Hyprland, the edges will appear heavily pixelated and jagged.
*   **Cause 1 (MultiEffect):** When shapes have an anti-aliased edge, their alpha smoothly gradients to 0. `MultiEffect` requires `maskThresholdMin: 0.5` to cut silhouettes. If the shape is already semi-transparent (e.g. max alpha 0.8), the 0.5 threshold slices off the smooth anti-aliasing gradient, destroying the curve.
*   **Cause 2 (Hyprland Blur):** Hyprland's `ignore_alpha` layer rule acts as a hard cutoff. If set to `ignore_alpha = 0.2`, it stops blurring the moment an anti-aliased pixel falls below 20% opacity, leaving a sharp, unblurred "cliff" visible behind the edge.
*   **Rule:** Never apply `Theming.withAlpha` to shapes participating in a `MultiEffect` mask. 
*   **Pattern:** 
    1. Draw all shapes **fully opaque** (so their anti-aliased edges reach 1.0 alpha).
    2. Apply the user fade to the **container that owns the mask/layer**, never to the individual shapes. `ShaderEffectSource` reads local opacity (meaning it captures the 1.0 opaque shapes), allowing `MultiEffect` to cut a perfect mask, and then Qt fades the final result. The chrome fade is applied ONCE at the shared `shellBackground` layer (`Theming.shellSurfaceOpacity`, which resolves to `1` in OLED mode) — never per chrome container: the deliberate 1–2px connect bleeds between frame/bar/drawer/popout/dock-preview would double-blend into dark 1px junction seams. Surfaces painted outside that layer consume the color-alpha form of the same gate (`Theming.shellSurface`) instead of hand-rolling color × opacity.
    3. Dynamically set Hyprland's `ignore_alpha` rule to exactly match `baseTransparency` so the compositor skips blurring the thin anti-aliased edge altogether.


---

## 11. `activePopups` Leak on Pending Bar Reveals & Mid-Close Reversal
*   **Problem:** When opening a popout while the bar is auto-hidden, the popout parks in `isPendingBarReveal` and increments `MatusOverlays.activePopups++` to force the bar to reveal. If `performOpen()` subsequently runs and blindly increments `activePopups++` again, or if a rapid `open → close → open` toggle occurs during the close animation window, `activePopups` increments to 2 but decrements only once on close. Because `activePopups` remains 1, the bar stays permanently revealed and the fullscreen click mask remains dropped.
*   **Rule:** Any panel managing `activePopups` must use an idempotent local registration boolean guard so that multiple calls to `open()`, `performOpen()`, or pending reveal transitions increment at most once, and close/destruction paths decrement at most once.
*   **Pattern (`BarPopout.qml`):**
```qml
property bool popupRegistered: false

function registerPopup() {
    if (!popupRegistered) {
        popupRegistered = true;
        MatusOverlays.activePopups++;
    }
}

function unregisterPopup() {
    if (popupRegistered) {
        popupRegistered = false;
        MatusOverlays.activePopups = Math.max(0, MatusOverlays.activePopups - 1);
    }
}

Component.onDestruction: unregisterPopup()
```


---

## 13. `LazyLoader` Force-Completing `item` Getter
*   **Problem:** Quickshell's `LazyLoader` (unlike QtQuick's `Loader`) has no `loaded` signal — the completion hooks are `itemChanged`/`activeChanged`. Worse, its `item` getter **force-completes asynchronous incubation synchronously** when read mid-load (`LazyLoader::item()` calls `setActive(true)` → `forceCompletion`, `src/core/lazyloader.cpp`): touching `loader.item` from a binding or signal handler during incubation blocks the frame for the remainder of a potentially expensive component creation (Control Center is the known slow case), causing a visible hitch.
*   **Rule:** Don't build a pending-toggle queue for `LazyLoader`-hosted panels — reading `item` cannot observe a "still loading" state, because the read itself self-completes the load. The only window where `item` is genuinely `null` is before the config-reload pass finishes (incubation is gated on `reloadComplete`), i.e. the first milliseconds of boot.
*   **Pattern:** A plain guard is sufficient (`ShellOverlays.qml`):
```qml
function onToggleControlCenter() {
    if (controlCenterLoader.item)
        controlCenterLoader.item.toggle();
}
```
*   **Note:** Plain QtQuick `Loader` does *not* force-complete on `item` access — that is why panels like ControlCenter, SystemTray, and Hub use native async `Loader` with pending method/args dispatch in `MatusOverlays.requestOverlay` without hitching incubation.


---

## 18. `Variants` Delegates: Never Redeclare `required property modelData` Inside the Component File
*   **Problem:** A `Variants` delegate whose root component *also* declares `required property var modelData` in its own file fails creation with `Required property modelData was not initialized` followed by `failed to create variant` — even though `Variants` passes `modelData` in `createWithInitialProperties` (verified in `src/core/variants.cpp`: the initial-property map is `{modelData: variant}`). Quickshell reports the failure as a bare qWarning at boot; the affected per-screen surface silently never exists (hit in the ScreenSnip overlay, since refactored into `quickshell/Modules/AreaPicker/Common/AreaPickerOverlay.qml` — no overlay mapped, no shortcut feedback).
*   **Root Cause:** `modelData` must be declared exactly once. The outer delegate instance (in the host file, e.g. `ShellWindow { required property var modelData ... }`) is the declaration site; redeclaring it in the component's own root is a duplicate property, and Qt reports it as an unsatisfied required property instead of the real error.
*   **Rule:** For per-screen/`Quickshell.screens` modules, declare `required property var modelData` ONLY in the host file's delegate. The component file binds nothing to it directly — the host passes what the component needs (`screen: modelData`, `host: root`) as ordinary bindings.
*   **Related (Repeater delegate whose root is an inline component):** the same duplicate-declaration trap fires when the delegate root itself declares a `required property` (e.g. an inline `component NavPill: Item { required property int subIdx ... }` used as `delegate: NavPill { ... }`). Redeclaring that property in the delegate instance (`readonly property int subIdx: ...`) leaves the required property uninitialized → "Required property subIdx was not initialized" + "Cannot create delegate" for every item. Bind it instead of redeclaring: `subIdx: group.startIdx + index`. Hit in `HubChapterSidebar.qml` `ChapterNavPill`.
*   **Pattern (`ScreenSnip.qml`):**
```qml
Variants {
    model: Quickshell.screens
    AreaPickerOverlay {
        required property var modelData  // the ONLY declaration
        screen: modelData
        host: root
        freezeFrame: true
    }
}
```
*   **Related (snipper freeze-frame):** the two-phase open still guarantees the dim/pill never bake into the capture, but the mechanism changed: the displayed backdrop is a **single-shot `ScreencopyView { live: false }`** that delivers its first frame while the surface maps drawing nothing — showing content on `hasContent` therefore cannot race our own pixels into the shot (a *live* view, still rejected, would). The `grim -t ppm` Process remains, captured in the same pre-content window, but the ppm is now only the capture-chain crop source (`magick` reads the file) — it is never decoded as an `Image`, which removes the old sync-decode fullscreen upload from the frame budget. Both sources must complete (`screencopyReady && cropCaptureDone`) before input arms, so a commit can never read a half-written ppm.
*   **Related (session-close resets must cover coordinates, not just flags):** the snip overlay originally reset `dragging`/`hoveredWindow` on session close but left `pressX/pressY/curX/curY` untouched. The next open then re-armed the previous session's selection rect the instant the dim faded in — a stale cutout "left over" from the last snip. Rule: when a session-scoped surface closes, reset **every** transient input field its derived bindings read (drag origins/current points included), because bindings like the selection cutout recompute from them the moment the surface reappears. Alternative structural fix: host the surface in a `Loader`/`LazyLoader` so state dies with the instance (caelestia's areapicker does this) — heavier, but immune by construction.
*   **Related (capture-on-freeze via daemon holds):** a confirm-time screencopy is a **re-capture**, not the freeze the user selected on — it drifts from moving content and races the overlay teardown (the `matushell:snip` surface can still be mapped mid-unmap and bake the dim/border into the "clean" shot). Rule: `snip_arm` holds every output's raw frame while a picker is open; confirms send `"frozen": true` **before** closing the overlays so the daemon crops/samples the held frame (`frameFor`), and `snip_done`/`color_picked` disarm what's left. A 30s TTL is the backstop for a missed disarm. `snip_fullscreen` (FullscreenNow) must stay unfrozen — its semantics are capture *now*.
*   **Related (never disarm on a cross-tool switch where the other tool re-arms):** both pickers' `Connections` handlers fire on the same `MatusOverlays` signal and inter-file handler order is undefined — if the old tool's `snip_disarm` lands after the new tool's `snip_arm`, the new session's freeze frames are wiped and confirms silently fall back to fresh captures. Rule: the snip↔color switch paths only `closeInstant()`; the arming tool's `storeHold` overwrite releases the previous holds. Disarm belongs on paths where nothing re-arms: cancel fade, record switch, idle/sleep/lock/screen-off, and post-`snip_done`.


---

## 19. `MultiEffect` Snapshots the Source in Local Coordinates (Rotation Ghosting)
*   **Problem:** In the cookie clock, the drop-shadow `MultiEffect` sat outside the rotating container (`source: cookieContainer`) with `RotationAnimation` on the container. Enabling constant rotation rendered a second, static cookie "in the back" while the live shape rotated on top — a ghost/desync instead of one rotating shape.
*   **Cause:** `MultiEffect` wraps its source in an internal `QQuickShaderEffectSource` (see `qgfxsourceproxy.cpp`; `hideSource` is never set, so the real item still draws on top of the effect copy). The texture is grabbed in the source item's **own local coordinates** — the item's own `rotation`/`scale` are transforms applied when the quad is drawn, never baked into the texture. An effect declared outside the rotating subtree therefore keeps drawing an unrotated snapshot while the live item moves.
*   **Rule:** Any `MultiEffect`/`ShaderEffectSource` shadowing (or texturing) a transforming item must live in the same transformed space — put the effect inside the rotating/scaling container and point `source` at the inner shape. The shadow then rotates with the item (its blur offset swings around too; accepted, matches end4's DropShadow-in-rotating-container). If a screen-fixed light direction is ever needed, the only correct route is re-grabbing per frame (expensive) — don't.


---

## 21. Layouts Overwrite Explicit `implicitWidth`/`implicitHeight` Bindings
*   **Problem:** Declaring `implicitWidth: <expr>` directly on a `RowLayout`/`ColumnLayout` root (e.g. `ClockProgress`) is silently ignored — the layout recomputes its implicit size from its children and overwrites the binding. If the children declare no width (`Rectangle` defaults to 0), the whole column collapses to zero and the hosting popout sizes around only the siblings.
*   **Rule:** Never rely on an explicit `implicitWidth`/`implicitHeight` binding on a `Layout` type. Declare the footprint through the children instead.
*   **Pattern:** Put the intended width in a `readonly property int columnWidth` and give every top-level child `Layout.preferredWidth: root.columnWidth`. The layout's computed implicit size then derives from the children and propagates to parents reading `.implicitWidth` (e.g. `DashboardContent` sizing the popout). Plain `Item`/`Rectangle` roots (e.g. `ClockTools`) are unaffected — explicit `implicit*` bindings are safe there.
*   **Related — `Layout.fillWidth` + zero implicit width collapses to zero:** Stretch space is weighted by the item's preferred (implicit) width, so a `fillWidth` child whose type has no natural `implicitWidth` (`ListView`, `Item`, plain `Text`-free views) receives **zero** of the extra space and renders 0px wide at the row's end. Found by rendering a minimal harness offscreen (`qml6 -platform offscreen` + `grabToImage`) after the MediaPlayer popout's inline `LyricsView` came out invisible. **Fix:** give the child an explicit `Layout.preferredWidth` (any sane baseline — `fillWidth` still stretches it to the real remaining space); height via `implicitHeight` is fine because the layout reads it for the cross axis. Anchor/embed sizes (`anchors.fill`) are unaffected.


---

## 23. Interactive UI Trapped in Root FBO Shadow Layers (Whole-Surface Rerenders on Keystroke/Tick)
*   **Problem:** Placing `layer.enabled: true` with a `MultiEffect` shadow on a root card container (`mainCard`) that encloses dynamic child components (live clocks, password dots, avatar, power buttons) causes severe CPU/GPU stalls. Every keystroke, mouse hover, or clock tick marks the child dirty, forcing Qt to re-render the entire window-sized offscreen FBO texture and re-blur the drop shadow.
*   **Rule:** Decouple drop shadows into a sibling background rectangle behind the interactive content.
*   **Pattern (`LockscreenSurface.qml`):**
```qml
// Outer card: inert background + shadow layer ONLY
Rectangle {
    id: mainCard
    anchors.fill: parent
    radius: Theming.radiusLockCard
    color: Theming.withAlpha(Theming.surface, MatusConfig.lockscreen.elementTransparency)
    layer.enabled: MatusConfig.appearance.shadowsEnabled
    layer.effect: MultiEffect { shadowEnabled: true; shadowBlur: 0.5 }
}

// Inner card: active interactive content (NO layers)
Rectangle {
    id: subCard
    anchors.fill: parent
    anchors.margins: root.subCardMargin
    // Live clock, avatar, password field, power buttons live here
}
```


---

## 25. MultiEffect Mask FBO Churn During Resizing / Carousel Animations
*   **Problem:** Continuous resizing (e.g. wallpaper carousel width animations in `WallpaperView` or `WallpaperPicker`) while holding active `MultiEffect` mask pairs forces Qt Scene Graph to reallocate GPU offscreen framebuffer textures every single frame across visible delegates, causing visible micro-stutters during scrolling.
*   **Rule:** Replace `MultiEffect` rounded mask pairs with `Quickshell.Widgets.ClippingRectangle` or `MatusMaskedImage`. `ClippingRectangle` grabs children through a single internal `ShaderEffectSource` FBO (~half the mask-pair cost, no mask-threshold pass) — but still reallocates when resized, so keep the same static-size-content discipline.



---

## 26. Warm Loaders Construct While Already Open — Change Handlers Miss the Initial State
*   **Problem:** A warm native `Loader` can finish incubating its content *after* the host panel's `isOpen` already flipped true. A `revealActive: isOpen` binding then evaluates `true` at construction, so `onRevealActiveChanged` **never fires** and initial-state setup is silently skipped (`MatusWaveSlider._revealFactor` stayed 0 → wave progress pinned at zero until an open/close cycle happened to fire the handler).
*   **Rule:** Any behavior gated on a property *change* that can be `true` at construction needs a `Component.onCompleted: if (prop) samePath()` safety net. Factor the open-time logic into a function and call it from both handlers. Existing nets: `MediaPlayerContent` entrance (`Qt.callLater(startEntrance)`), `MatusWaveSlider.startReveal()`. The inverse trap (both handlers firing on a real change + completion) is §24 — guard idempotently.


---

## 27. Opposing Anchor Flipping with `undefined` Causes Fullscreen Item Stretching & Anchor Loops
*   **Problem:** Dynamically flipping an item's vertical anchoring between top and bottom using ternary bindings with `undefined` (e.g. `anchors.top: isTop ? parent.top : undefined; anchors.bottom: !isTop ? parent.bottom : undefined`) causes Qt Quick's `QQuickAnchors` engine to evaluate the incoming anchor before clearing the outgoing anchor during the property update pass. When both `anchors.top` and `anchors.bottom` are attached simultaneously, Qt Quick overrides the explicit `height` and stretches the item across the full parent height (e.g. 1080px). If children inside that item use `anchors.verticalCenter: parent.verticalCenter` (e.g. status bar sections in `contentArea`), they snap to the vertical center of the screen (`y = 540`). In drawer/dock background silhouettes (`drawerVisuals`, `drawerViewport`), this stretches the visual card across the entire monitor and breaks coordinate clipping. Furthermore, opposing ternary anchor chains between siblings (e.g. search field, list view, and hint row in `LauncherContent`) trigger circular dependency cycles that permanently break the anchor solver.
*   **Rule:** Never toggle opposing anchors (`top` vs `bottom`, or `left` vs `right`) on the same `Item` using ternary `undefined` expressions when the item has an explicit/fixed dimension. Use deterministic, arithmetic `y` (or `x`) property bindings instead.
*   **Pattern:**
```qml
// BAD (Stretches item to parent height during runtime isBottom toggle):
Item {
    id: contentArea
    height: Theming.barHeight
    anchors.top: !root.isBottom ? parent.top : undefined
    anchors.bottom: root.isBottom ? parent.bottom : undefined
    anchors.topMargin: !root.isBottom ? root.topPad : 0
    anchors.bottomMargin: root.isBottom ? root.bottomPad : 0
}

// GOOD (Deterministic coordinate calculation, immune to anchor evaluation race):
Item {
    id: contentArea
    height: Theming.barHeight
    y: !root.isBottom ? root.topPad : (parent.height - height - root.bottomPad)
    anchors.horizontalCenter: parent.horizontalCenter
}
```


---

## 30. `FolderListModel` Filter Changes Are Remove-All + Insert-All — Never Combine With Item Transitions
*   **Problem:** `Qt.labs.folderlistmodel` `nameFilters` changes do NOT reset the model. They set `UpdateType::Contents` in `FileInfoThread`, so the async result lands in `QQuickFolderListModelPrivate::_q_directoryUpdated`, which applies any size change as `beginRemoveRows(0, all)` followed by `beginInsertRows(0, all)`. A view bound to that model fires its `remove`/`add` transitions for **every delegate on every filter switch**. Rapid switching (e.g. the wallpaper category split button: sorted → all → other sort) interrupts transitions mid-flight; Qt does not restore transition-modified properties (`opacity`, `scale` animating to 0) on `reuseItems`-pooled delegates, leaving flickering/blank cells — and fading delegates remain clickable while still holding the previous filter's `fileUrl`, so a click applies the wrong wallpaper. Only the genuinely-empty result takes the clean `beginResetModel` path (`directoryChanged`).
*   **Rule:** Never put `add:`/`remove:`/`displaced:` transitions on a `ListView`/`GridView` whose model is a `FolderListModel` with dynamic `nameFilters` (or any model that churns via remove-all/insert-all). Treat `count`/`status` as stale for 1–N frames after a filter change — the fetch runs on `FileInfoThread` and lands via a queued cross-thread signal, so anything reading `count` synchronously after assigning `nameFilters` sees the previous filter's data.
*   **Safe swap animation:** animate the container, never delegates — one restart-safe fade on the view (`SequentialAnimation`: quick `FastEffects` leg out, single long `DefaultEffects` leg back in, `restart()` on the filter driver). Worst case under rapid switching is a quicker fade; no per-delegate property is ever written, so pooled reuse stays clean. **Not yet implemented:** `WallpaperLocalView.qml` (`localGrid`) currently hard-cuts on filter/sort switches (transitions removed, no container fade yet); when adding it, name it `gridFade` and `restart()` it from every filter driver (category button, sort button, search debounce).
*   **Reference:** `WallpaperLocalView.qml` (`localGrid` using `WallpaperGrid.qml`, transitions removed — `displaced` could never even fire under all-removed/all-inserted churn); confirmed against Qt 6.12 `qtdeclarative/src/labs/folderlistmodel/{fileinfothread,qquickfolderlistmodel}.cpp`.


---

## 31. Loader Size Deadlocks & 0-Width Collapses on Content-Driven Sizing
*   **Problem:** When a `Loader` declares explicit size bindings tracking its loaded item (e.g. `width: item ? item.width : 0`) or the loaded item specifies `anchors.horizontalCenter: parent.horizontalCenter` where the parent's width depends on the item, Qt Quick creates a circular geometry constraint cycle. The Loader's width initializes to 0 before the item loads and locks the loaded item's width at 0. Furthermore, sibling background renderers (such as `IslandConnectedBackground.qml` or `ShellBackgrounds.qml`'s frame cutout) binding strictly to `item.width` receive 0 during initial Loader incubation, mode switches, or unmount. For the shared SDF field, that can collapse a fed background shape and expose the wallpaper underneath. `MatusConcavedRect` is static Hub chrome only and is not used by these shell background renderers.
*   **Rule:** 
    1. Never set explicit `width` or `height` bindings on a `Loader` when its loaded item owns its dimensions — let Qt Quick automatically size the Loader to the loaded item's footprint.
    2. Never anchor a loaded child item to `parent.horizontalCenter` when the parent is an auto-sizing `Loader`. Center the `Loader` itself in the outer host layout.
    3. Sibling background renderers and frame cutouts must bind with a fallback to the declarative target dimension: `item ? (item.width > 0 ? item.width : item.currentWidth) : 0`. This guarantees the background immediately renders with its resting base width (`180 * Theming.paddingMultiplier`) on frame 0 before the loaded view tree completes measurement, while still tracking live animated morphs.
    4. Gate spatial morph Behaviors (`Behavior on width`, `Behavior on height`) on dynamically loaded root items with `enabled: MatusOverlays.shellReady` so the item initializes at its rest size on boot instead of animating up from 0.

