# Advanced Masking & Seamless Transparency
`Keywords: masking, ShaderEffectSource, MultiEffect, transparency, alpha blending, FBO, white edge artifact, drop shadow, ClippingRectangle, RoundCorner, seamless, self-masking, layer.effect, dynamic island`

When building complex panel shapes (e.g., dynamic islands, hugging docks) from multiple QML primitives, combining them with semi-transparent colors and drop shadows natively causes severe visual artifacts in Quickshell/Wayland:
1. **Lego Brick Seams:** Two adjacent semi-transparent shapes will double-blend their anti-aliased edge pixels, creating a dark seam.
2. **White Fringing:** Qt's FBO (Frame Buffer Object) alpha-premultiplication often leaves white halos around curved edges on transparent Wayland surfaces.
3. **Hidden Geometry Bugs:** Complex shapes (`Shape`, `ClippingRectangle`) silently fail to render to FBOs if their parent is `visible: false`.

To fix this uniformly, **all** complex transparent panels with shadows must strictly follow the `ShaderEffectSource` masking architecture.

---

## The Masking Architecture

Do not apply `MultiEffect` shadows directly to groups of semi-transparent shapes, and do not use full-screen transparent bounding boxes. Follow these exact steps:

### 1. Tight Bounding Box
The parent `Item` must perfectly wrap the physical dimensions of the shapes. Do not use `anchors.fill: parent` for floating panels, as `MultiEffect` will stretch or crop the mask texture unexpectedly.

```qml
Item {
    id: panelVisuals
    width: islandWidth + (bulge * 2)
    height: islandHeight
    // ... tight anchoring ...
```

### 2. The Shape Group (The Mask)
Assemble the physical shape using `ClippingRectangle` and `RoundCorner`. 
* Apply the **solid, opaque color** (`Theming.surfaceContainer`) directly to these shapes. Do not use `Theming.withAlpha` here, or the mask threshold will destroy the anti-aliased edges (see `gotchas.md`).
* The parent `Item` must have `layer.enabled: true` and `layer.smooth: true`.

```qml
    Item {
        id: panelMask
        anchors.fill: parent
        layer.enabled: true
        layer.smooth: true

        ClippingRectangle {
            id: mainBody
            color: Theming.surfaceContainer
            // ... radii and anchors ...
        }

        RoundCorner {
            color: Theming.surfaceContainer
            // ...
        }
    }
```

> **`layer.enabled` is mandatory and must stay `true` at all times — do not gate it behind an `_animating` flag like other panels.** The shape group's flattened FBO *is* the mask texture: without `layer.enabled`, `MultiEffect` has nothing to cut against and the panel renders as nothing (or a flat rectangle). This is the one documented, tested exception to [`docs/constraints/performance.md §1`](../constraints/performance.md), which normally forbids layers on resizing items. For self-masking panels the per-frame FBO reallocation during width/height animation is the *cost of correctness* — keep the layer on whether the panel is static or morphing. If morph-time jank is ever measured, the mitigation is a **fixed-max-size** bounding box (so the FBO stops reallocating), never disabling the layer.

### 3. The Self-Masking Effect
Apply `layer.effect: MultiEffect` directly to the shape group `Item` (not to a separate Rectangle). The `MultiEffect` uses the shape group's **own** `ShaderEffectSource` snapshot as its `maskSource` — the item masks itself. This sharpens the alpha edges of the flattened FBO and casts the shadow from the same exact silhouette in a single pass.

Do **not** use `visible: false` or `opacity: 0` on the shape group — this silently kills Qt's geometry generation for `ClippingRectangle` and `Shape` paths. Use `ShaderEffectSource { hideSource: true }` instead to capture the FBO while hiding the source from the scene.

You **must** include `maskThresholdMin: 0.5` and `maskSpreadAtMin: 1.0`, otherwise `MultiEffect` cannot cut the alpha silhouette correctly and falls back to rendering a flat rectangle.

```qml
    Item {
        id: panelMask
        anchors.fill: parent
        layer.smooth: true
        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: panelMaskTexture   // ← ShaderEffectSource of self (see below)
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
            shadowEnabled: true
            shadowBlur: 1.0
            shadowColor: Qt.rgba(0, 0, 0, 0.5)
            shadowVerticalOffset: 0
            shadowHorizontalOffset: 0
        }

        ClippingRectangle {
            id: mainBody
            color: Theming.surfaceContainer
            // ... radii and anchors ...
        }

        RoundCorner {
            color: Theming.surfaceContainer
            // ...
        }
    }

    ShaderEffectSource {
        id: panelMaskTexture
        sourceItem: panelMask   // ← points back to the shape group
        hideSource: true
        live: true
    }
```

> **Why self-referential?** Qt evaluates `layer.effect` after the item's own FBO is composited. Feeding the item's own `ShaderEffectSource` snapshot back as `maskSource` gives `MultiEffect` a clean, already-flattened alpha texture to cut against — without requiring a second invisible Rectangle or a separate rendering pass.

### Summary of Data Flow
1. Shapes are drawn **fully opaque** inside the shape group to guarantee 1.0 alpha on their edges.
2. `layer.enabled` on the shape group flattens all shapes into a single FBO, eliminating double-blending seams at shared edges.
3. `ShaderEffectSource { hideSource: true }` captures that opaque FBO as a stable texture while removing the source from the visible scene (avoids the `visible: false` geometry-kill bug). Because it ignores parent opacity, it safely captures the 1.0 alpha.
4. `layer.effect: MultiEffect` on the same shape group uses that texture as `maskSource` to sharpen alpha edges, then casts a drop shadow from the silhouette — all in one GPU pass.
5. Apply `opacity: MatusConfig.baseTransparency` to the **outermost parent wrapper** (`panelVisuals`) so the final masked, shadowed composite fades smoothly as one unit.
