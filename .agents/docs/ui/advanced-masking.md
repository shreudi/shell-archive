# Advanced Masking & Seamless Transparency

<!--
Agent Navigation Card:
- Domain: GPU Masking, MultiEffect, Shadow-Flatten, and Hole-Cutting Patterns
- Primary Code Locations: `quickshell/Modules/UnifiedShell/ShellBackgrounds.qml`, `quickshell/Modules/AreaPicker/Common/AreaPickerOverlay.qml`
- Key Techniques: `MultiEffect`, `layer.enabled`, `ClippingRectangle`, Single-Pass FBO Flattening
- Related Docs: .agents/docs/constraints/performance.md, .agents/docs/constraints/gotchas.md, .agents/docs/architecture/unified-shell.md
- Relevant Skills: frontend-design
-->

When building complex panel shapes (e.g., drawers, hugging docks, frame rings) from multiple QML primitives, combining them with semi-transparent colors and drop shadows natively causes severe visual artifacts in Quickshell/Wayland:
1. **Lego Brick Seams:** Two adjacent semi-transparent shapes will double-blend their anti-aliased edge pixels, creating a dark seam.
2. **White Fringing:** Qt's FBO (Frame Buffer Object) alpha-premultiplication often leaves white halos around curved edges on transparent Wayland surfaces.
3. **Hidden Geometry Bugs:** Complex shapes (`Shape`, `ClippingRectangle`) silently fail to render to FBOs if their parent is `visible: false`.

To fix this uniformly, all shell surfaces use one of two `MultiEffect` masking patterns, depending on whether they need a **shadow** or a **cut-out hole**.

---

## Pattern 1: Shadow-Flatten (the shell backgrounds)

Used by the unified shell background (`shellBackground` in `quickshell/Modules/UnifiedShell/ShellBackgrounds.qml`) and the connected-overlay panel background (`BarPopoutBackground` in `quickshell/Modules/Bar/Popout/BarPopoutBackground.qml`, rendered inside `ShellBackgrounds`). This is the pattern for a group of opaque shapes that share one drop shadow and one user-transparency.

### Steps

1. **Draw all shapes fully opaque** (`Theming.surfaceContainer` / `Theming.surface`). Never `Theming.withAlpha` on the shapes themselves — semi-transparent edges destroy the anti-aliasing gradient when the FBO is later composited (see `gotchas.md`).
2. **Group them under one `Item` with `layer.enabled: true`.** This flattens every child shape into a single FBO, eliminating double-blend seams at shared edges in one GPU pass.
3. **Apply a shadow-only `MultiEffect` as `layer.effect`** — no `maskEnabled`, no `maskSource`. The flattened FBO's own alpha silhouette is what the shadow is cast from.
4. **Apply the connected-chrome user fade once at the group `Item`** (`shellBackground` binds `opacity: Theming.connectedSurfaceOpacity`, which resolves to `baseTransparency`, or `1` in bezel mode) — *not* per chrome container and *not* to the individual shapes. The shapes and their hosted backgrounds (`frameFill`, bar/drawer/popout/dock-preview backgrounds) stay at local opacity `1`, so every layer still captures 1.0-alpha shapes and masks/shadows stay clean, and the deliberate 1–2px connect bleeds between chrome pieces composite opaquely inside the FBO instead of double-blending into dark 1px junction seams. Float/detached chrome (float/isolated bar, float drawer, float-styled popouts/previews) is not part of that single silhouette and self-fades with `Theming.floatSurfaceOpacity` (user fade, kept in bezel mode while connected chrome goes opaque).

```qml
Item {
    id: shellBackground

    // One fade for the whole connected silhouette (step 4) — never per hosted background
    opacity: Theming.connectedSurfaceOpacity
    anchors.fill: parent
    layer.enabled: true
    layer.smooth: true
    layer.effect: MultiEffect {
        autoPaddingEnabled: false
        paddingRect: Qt.rect(0, 0, shellBackground.width, shellBackground.height)
        shadowEnabled: true
        blurMax: Theming.shellShadowBlurMax
        shadowColor: Theming.shellShadowColor
        shadowOpacity: Theming.shellShadowOpacity
    }

    // Opaque shapes only — the frame ring fill, bar backgrounds, dock body, MatusConcavedRect shapes, RoundCorner swoops.
    // (Float/detached chrome outside this group self-fades with Theming.floatSurfaceOpacity.)
    Rectangle { color: Theming.surfaceContainer; /* ... */ }
    MatusConcavedRect { color: Theming.surface; /* ... */ }
}
```

> **`layer.enabled` is mandatory and must stay `true` at all times** for the unified shell background — do not gate it behind an `_animating` flag. The flattened FBO *is* the unit Hyprland blurs; without the layer, separate shapes blur independently and seams reappear. This is the one documented, tested exception to [`.agents/docs/constraints/performance.md §1`](../constraints/performance.md), which normally forbids layers on resizing items. The per-frame FBO reallocation during frame/dock morph is the *cost of seamless blur*.

---

## Pattern 2: Hole-Cutting Mask (the frame ring)

Used by the frame ring (`frameFill` in `ShellBackgrounds.qml`). This is the pattern when you need a solid fill with a transparent *hole* cut through its center — i.e. a border ring around the screen.

### Steps

1. **A full-rect fill** (`frameFill`, color `Theming.surfaceContainer`) with `layer.enabled: true` and a `MultiEffect` effect that has `maskEnabled: true` + `maskInverted: true`.
2. **A separate mask source `Item`** (`frameMask`, `visible: false`, `layer.enabled: true`) containing a white `Rectangle` sized to the *hole* (inner screen area). `maskSource` points to this item, not to the fill itself.
3. `maskInverted: true` means the mask **cuts away** everywhere the white rect covers — leaving only the ring border visible. `maskThresholdMin: 0.5` + `maskSpreadAtMin: 1.0` are required for a clean silhouette cut.

```qml
Rectangle {
    id: frameFill
    anchors.fill: parent
    color: Theming.surfaceContainer
    visible: root.frameRingVisible
    layer.enabled: true
    layer.effect: MultiEffect {
        maskEnabled: true
        maskSource: frameMask
        maskInverted: true
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
    }
}

Item {
    id: frameMask
    anchors.fill: parent
    visible: false
    layer.enabled: true

    Rectangle {
        x: root.leftThickness; y: root.topThickness
        width: parent.width - (root.leftThickness + root.rightThickness)
        height: parent.height - (root.topThickness + root.bottomThickness)
        radius: root.innerRadius
        color: "white"
        visible: width > 0 && height > 0
    }
}
```

> **Never use a `visible:` binding to gate the mask child's *dimensions*.** `visible: false` on the mask *Item* itself is fine (it only hides the source from the scene, the FBO is still captured via `layer.enabled`), but a `visible: false` binding on the inner white `Rectangle` stops its geometry from propagating through the parent's layer — the mask texture goes stale and only recovers after a manual property change. Use conditional *dimensions* (width/height → 0) instead of conditional visibility. This is a real trap hit during the frame-ring build (`ShellBackgrounds.qml:146-150`).

### Application: dim-with-selection-cutout (the screen snipper)

The snip overlay (`AreaPickerOverlay.qml`) dims everything outside the selection cutout with a **single custom fragment shader** (`quickshell/Shaders/frag/snipdim.frag` → `snipdim.frag.qsb`): a fullscreen pass whose uniforms carry the selection rect + corner radius, with an SDF rounded-rect test and `fwidth` anti-aliasing.

*   **Uniform-only hot path:** during a drag, every mouse-move updates scalar uniforms on one quad — no scene-graph geometry re-tessellation of four rects, and the rounded cutout falls out of the SDF for free. `MultiEffect`/OpacityMask remain rejected: their mask-source FBOs re-render every frame during high-frequency drags.
*   **Idle state:** When no selection exists (`selW/selH <= 0`), the shader dims the entire surface uniformly.
*   **Precedent:** same pipeline as `MatusRipple`/`MatusWaveSlider` — hand-written `.frag`, compiled by `scripts/internal/compile-shaders.sh`, consumed via `ShaderEffect` with `blending: true` and premultiplied output.

---

## Shared rules (both patterns)

*   **Opaque shapes only.** Transparency is applied to the *parent wrapper*, never baked into the shape colors. This is what defeats the white-fringing and AA-cliff artifacts under Hyprland blur (see `gotchas.md` §7).
*   **Never `visible: false` on a `ClippingRectangle` or `Shape` whose geometry you need.** Qt's scene graph skips geometry generation for invisible shapes, so the FBO is empty. For mask sources use a `visible: false` *parent Item* (its `layer.enabled` still captures children); for conditional content use zero dimensions, not zero visibility.
*   **One surface, one blur sample.** Because every shell background (frame ring, bar, dock) lives under the single `shellBackground` layer on the `matushell:shell` surface, Hyprland blurs them as one composite — there are no inter-surface seams. Splitting backgrounds across surfaces reintroduces them.
