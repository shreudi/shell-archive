# Drawers Architecture
`Keywords: drawers, dynamic island, dock, launcher, PanelWindow, hugging shape, input mask, exclusive zone, Wayland, animation curves, ClippingRectangle, RoundCorner, MultiEffect, ShaderEffectSource, masking, shadow`

The Drawers module (`Modules/Drawers/`) is Matushell's bottom-anchored "dynamic island." Instead of maintaining separate windows for the application dock and the app launcher, it unifies them into a single continuous `PanelWindow` (`matushell:drawers`). This design allows seamless, fluid width and height morphing between the compact dock and the massive launcher without Wayland surface-creation stutter.

---

## 1. The Dynamic Island Concept

The Drawers window operates as an invisible full-screen-width container docked to the bottom edge. Visual boundaries are drawn strictly by internal clipping containers and a native hardware-accelerated shape background.

### 1.1 State Transitions
The island shifts between three primary logical states:
*   **Hidden:** Fully translated off-screen (y-offset pushes it below the monitor bounds).
*   **Dock Mode (`showDock`):** Triggered by edge-hover or pinned via `MatusConfig.dockPinned`. The island morphs to the exact `dockWidget.desiredWidth` and `Theming.dockHeight`.
*   **Launcher Mode (`launcherActive`):** Triggered by global shortcuts or clicking the dock's app-grid button. The island morphs to `Theming.dockPanelWidth` and the height of the active command view (e.g., `AppView`, `ClipboardView`).

---

## 2. Wayland Integration & Input Masking

A core architectural challenge of an edge-anchored island is handling mouse inputs. A Wayland `PanelWindow` defaults to capturing all clicks within its bounds, which would block interaction with the maximized windows beneath it.

### 2.1 The Two-Tiered Region Mask
To solve this, the Drawers panel utilizes `Quickshell.Wayland.Region` to dynamically shape the compositor's input-hit-test geometry:
```qml
mask: Region {
    // 1. Full-screen catcher (active ONLY when launcher is open)
    Region {
        width: launcherActive ? root.width : 0
        height: launcherActive ? root.height : 0
    }
    // 2. Dock hover detector (always active at the screen edge)
    Region {
        item: bottomHoverZone
    }
}
```
*   **Why?** When the dock is collapsed, the mask is physically restricted to a tiny strip at the bottom of the screen (`bottomHoverZone`). This prevents the invisible bounds of the `PanelWindow` from blocking normal desktop usage. 
*   **Outside-Click Catcher:** When the launcher opens, the mask instantly expands to the full screen. This allows the transparent background of the launcher to catch stray clicks, which are routed to a `MouseArea` that calls `launcherLoader.item.close()`.

### 2.2 Keyboard & Exclusive Zones
*   **Keyboard Focus:** The Dock is fully passive (`WlrKeyboardFocus.None`). When transitioning to Launcher mode, the panel requests `WlrKeyboardFocus.Exclusive` so the `MatusTextInputRow` search field can immediately capture typing.
*   **Exclusive Zone:** Only the Dock reserves screen space (`exclusiveZoneHeight`). The Launcher expands as an overlay, covering existing windows rather than pushing them up.

---

## 3. The Island Background (`islandVisuals`)

The physical shape of the island is built from native Qt hardware-accelerated primitives rather than a `Canvas`. This avoids the alpha-premultiplication artifacts (white fringing, Lego-brick seams) that arise when compositing semi-transparent shapes on a transparent Wayland surface.

*   **Shape assembly:** A `ClippingRectangle` forms the main rounded body. Two `RoundCorner` items (using Quickshell's `Shape.CurveRenderer`-based inverse corner component) extend the left and right "bulge" transitions into the screen edge. Two `Rectangle` skirts (height 100, extending below the screen floor) fill the gap during spring overshoot bounce.
*   **Self-masking shadow pattern:** All shape primitives live inside an `Item` (`islandMask`) with `layer.enabled: true`. A `ShaderEffectSource` captures this group's FBO with `hideSource: true` (using `visible: false` would silently kill geometry generation for `ClippingRectangle`). That texture is fed back into a `MultiEffect` applied as `layer.effect` on the same `islandMask` item — the item masks itself with its own snapshot — sharpening alpha edges and casting a drop shadow in a single GPU pass.
*   **Why not Canvas?** `Canvas` requires explicit `requestPaint()` calls and repaints synchronously on the QML thread. Native shapes offload path tessellation to the scene graph's render thread and integrate with Qt's layer/FBO system without any paint callbacks.
*   **Tight bounding box:** `islandVisuals` is sized to exactly `islandWidth + (bulge * 2)` × `islandHeight + 100`, anchored `bottom: parent.bottom` with `bottomMargin: -100`. This guarantees `MultiEffect`'s mask texture coordinates map 1:1 to the shapes — a full-screen bounding box causes the shadow to mismatch the silhouette.

For the complete masking rules and code template, see `docs/ui/advanced-masking.md`.

---

## 4. Animation Engine & State Sync

Animating a dual-purpose container requires careful orchestration to prevent height bounds from fighting each other.

### 4.1 Target Tracking
The container sets `targetWidth` and `targetHeight` bindings. The components inside (`islandContainer` and `islandBgCanvas`) animate towards these targets.
*   **Standalone Close Retention:** If the launcher is closed while the dock is disabled, `_closingLauncher` keeps the `targetHeight` pegged to the massive ~400px launcher height during the slide-down. Without this, the container would instantly snap to 52px, causing the mathematical slide-down translation (`_revealTranslateY`) to clip the panel out of existence mid-frame.

### 4.2 Decoupled Spring Animations
The island does not use a monolithic `Behavior on height`. Instead, the drawer translates up and down via a mathematical translation (`_revealTranslateY`), which intersects with internal content expansions (like the `repopulateTimer` jump). 
*   For the exact math on how the launcher achieves its bouncy expansion without double-animating, and how shrinking overshoot is mitigated, see the comprehensive breakdown in `docs/ui/motion-and-shapes.md` sections 5.1 and 5.5.
