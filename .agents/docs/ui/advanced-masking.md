# Advanced Masking & Seamless Transparency

<!--
Agent Navigation Card:
- Domain: Shell Silhouette Engine (Blob Field), GPU Masking, MultiEffect, Shadow-Flatten, and Hole-Cutting Patterns
- Primary Code Locations: `quickshell/Modules/UnifiedShell/ShellBackgrounds.qml`, `quickshell/Modules/UnifiedShell/BlobField.qml`, `quickshell/Shaders/frag/blobfield.frag`, `quickshell/Modules/AreaPicker/Common/AreaPickerOverlay.qml`
- Key Techniques: `ShaderEffect` SDF blob field, `MultiEffect`, `layer.enabled`, `ClippingRectangle`, Single-Pass FBO Flattening
- Related Docs: ../ui/shell-silhouettes.md, .agents/docs/constraints/performance.md, .agents/docs/constraints/gotchas.md, .agents/docs/architecture/unified-shell.md
- Relevant Skills: design-standard
-->

When building complex panel shapes (drawers, hugging docks, frame rings) from multiple QML primitives, combining them with semi-transparent colors and drop shadows natively causes severe visual artifacts in Quickshell/Wayland:
1. **Lego Brick Seams:** Two adjacent semi-transparent shapes double-blend their anti-aliased edge pixels, creating a dark seam.
2. **White Fringing:** Qt's FBO (Frame Buffer Object) alpha-premultiplication often leaves white halos around curved edges on transparent Wayland surfaces.
3. **Hidden Geometry Bugs:** Complex shapes (`Shape`, `ClippingRectangle`) silently fail to render to FBOs if their parent is `visible: false`.

The animated shell chrome solves this with the **blob field** (one SDF shader, no seams by construction); everything that still assembles silhouettes from multiple primitives uses one of two `MultiEffect` masking patterns.

---

## Pattern 0: Blob Field (the shell silhouettes — current engine)

Every animated, frame-fused silhouette in the unified shell (frame ring, bar waterdrop/section islands, drawers, dock preview, bar popouts, sidebar, connected dynamic-island notch) renders through the shared `ShaderEffect` SDF field (`quickshell/Modules/UnifiedShell/BlobField.qml` + `blobfield.frag`), hosted inside the `shellBackground` layer. An independent island notch uses the same `BlobField` locally under `IslandBackground`'s bounded shadow host, so its opacity override bypasses the shell group's global fade without splitting its silhouette. Engine overview and decision rules (field vs static `MatusConcavedRect`): [shell-silhouettes.md](shell-silhouettes.md).

### Contract

- **Shapes:** feeders (`BarFloatPill`, `BarFieldShapes`, `BarPopoutBackground.fieldShapes`, `DrawerBackground.fieldShapes`, `SidebarBackground.fieldShapes`, `IslandConnectedBackground.fieldShapes`) emit plain JS descriptors — `{ id, x/y/width/height, corners {tl,tr,br,bl} or radius, fuse, joins, material }` — in window pixels, built through the shared `BlobFieldShapes.js` helpers (`edgeCorners` dock-edge corner table, `edgeShape` synthetic edge strip). `ShellBackgrounds` concatenates them into `BlobField.shapes`.
- **Capacity:** the field packs at most 12 shapes (`capacity`); extras are silently dropped — keep the concatenated feeder list well under the cap and re-count it when adding a feeder.
- **Selective joins:** a shape melts **only** into what its `joins` names (`0` none, `-1` the frame, `n` the shape at `n-1` in the packed table). Never fold everything into one global union — a panel would melt into unrelated neighbors.
- **Frame member:** the ring is the complement of the window's inner rounded rect (4 independent thicknesses + inner radius), fed from the same single-source `ShellBackgrounds` bindings that drove the old mask (hugging blend + fullscreen hover fade included). Notch cutouts are gone — bodies union with the ring instead.
- **Growth melts:** reveals animate the shape's across extent with the existing `revealProgress` sources; bezel-side corners stay `0` while attached. Flares at junctions come from the smooth-union `fuse` depth, not fillet Repeaters.
- **Edge strips:** shapes docked to a screen edge melt into the frame ring when it exists; without one (float bar) the feeder adds a synthetic strip just off the screen edge (`islandEdge`, `drawerEdge`, `sidebarEdge` — fully off-screen, so only the union flare shows) and the hide flattens toward the edge instead of the ring.
- **Materials:** `material: 0` = connected chrome; `material: 1` = float chrome (blended per-pixel by nearness). Both stay at local opacity/alpha `1` — the single `shellBackground` group fade (`Theming.shellSurfaceOpacity`) applies once. Never bake alpha into shape uniforms.
- **Perf contract:** disjoint non-overlapping `ShaderEffect` quad tiling (`_poolSize: 24`, 2D Y-band interval merging in `_computeQuads`) skips empty screen interior even while framed; analytical in-shader Gaussian CDF (`erfc`) drop shadow eliminates the fullscreen `MultiEffect` FBO; bounded shape walk with fuse-aware 2-comparison cull and gated `nearnessOf()` (`exp()` skipped when `blendMaterials` is false); `fwidth` AA at top level (derivatives in a per-pixel branch are undefined); premultiplied output; imperative active-slot uniform writes once per frame via `Window.afterAnimating`.

### Rules the field makes obsolete (and where they still apply)

- **No connect bleeds, no melt-clip containers, no concave-fillet Repeaters, no mask FBO** for connected shell chrome — the union has no inter-shape seams to bleed and no clip to allocate. `MatusConcavedRect` remains for static Hub chrome only. It renders its body and fillets through one `ShapePath`; both `WallpaperFloatingBar.qml` and `HubDockIllustrator.qml` use it directly.
- **Field under bodies:** never subtract a body's interior from the union; painting bodies stay opaque. A hole punched on close is not a morph (iRiS' documented bug).
- **Disjoint quad tiling** (`_computeQuads` in `BlobField.qml`) pads each shape by its own `fuse`, `shadowMargin`, and outward `shapeDent` bulge so smooth-union fillets and drop shadows are never clipped and adjacent quads never double-shade.
- **Float material:** connected-*styled* chrome on a float bar (popout/sidebar/preview have their own mode settings) emits `material: 1` and paints `floatTint` (`Theming.surface`) at `floatAlpha` — replacing the old `chromeColor`/`chromeOpacity` switches on the deleted concaved trees.

---

## Pattern 1: Group-Opacity Flatten & Zero-FBO Shadows

In `quickshell/Modules/UnifiedShell/ShellBackgrounds.qml`, `shellBackground` no longer wraps the screen in a fullscreen `MultiEffect` shadow FBO: `BlobField` renders its drop shadow analytically in-shader, and detached floating sibling cards (`BarFloatIsolated`, `BarHugging`, `BarPopoutFloatCards`, `SidebarBackground`, `DockPreviewBackground`, `DrawerBackground`) use `QtQuick.Effects.RectangularShadow` (`z: -1`, zero FBO, zero resize reallocation, zero bounds clipping).

### Steps

1. **Draw all shapes fully opaque** (`Theming.surfaceContainer` / `Theming.surface`). Never `Theming.withAlpha` on the shapes themselves — semi-transparent edges destroy the anti-aliasing gradient when the FBO is later composited (see `gotchas.md`).
2. **Gate `layer.enabled` on translucency** (`layer.enabled: Theming.shellSurfaceOpacity < 0.999`) on `shellBackground`. When translucent, this flattens overlapping siblings into one FBO so they do not double-blend at shared edges; at default opaque `1.0`, it allocates **0 FBOs**.
3. **Apply the chrome user fade once at the group `Item`** (`shellBackground` binds `opacity: Theming.shellSurfaceOpacity` — `baseTransparency`, or `1` in OLED mode) — *not* per chrome container and *not* to the individual shapes. Surfaces painted outside the single silhouette use the color-alpha form of the same gate (`Theming.shellSurface`); inside the field this is `material`-level alpha `1`.
4. **Use `RectangularShadow` for standalone rounded cards** instead of `layer.effect: MultiEffect` on resizing `Rectangle`s (attaching `layer.effect` directly to a `Rectangle` both clips the shadow to the card's `width × height` and reallocates the FBO every resize frame).

```qml
Item {
    id: shellBackground

    // One fade for the whole silhouette (step 3) — never per hosted background.
    // Group-opacity flattening is only needed when translucent; opaque 1.0 allocates 0 FBOs.
    opacity: Theming.shellSurfaceOpacity
    layer.enabled: Theming.shellSurfaceOpacity < 0.999
    anchors.fill: parent

    // The blob field (analytical SDF shadow) + floating sibling cards (RectangularShadow)
    BlobField { /* ... */ }
}
```

> **Note:** For other groups of opaque shapes that genuinely need a shared `MultiEffect` drop shadow (e.g., `IslandBackground`'s fixed-size shadow host), wrap them in a fixed max-bounding-box host `Item` padded by `2 * Theming.shellShadowBlurMax` so the shadow is never clipped and the FBO never reallocates on resize.

---

## Pattern 2: Hole-Cutting Mask (solid fill with a transparent hole)

Reserved for surfaces that genuinely need a cut-out hole and are not silhouettes in the field — the pattern's last shell consumer (the frame ring) retired with the blob field. Still valid for Hub/static chrome, the snipper's dim, or lockscreen effects if a hole is ever needed again.

### Steps

1. **A full-rect fill** with `layer.enabled: true` and a `MultiEffect` effect that has `maskEnabled: true` + `maskInverted: true`.
2. **A separate mask source `Item`** (`visible: false`, `layer.enabled: true`) containing a white shape sized to the *hole*. `maskSource` points to this item, not to the fill itself.
3. `maskInverted: true` cuts away everywhere the white shape covers. `maskThresholdMin: 0.5` + `maskSpreadAtMin: 1.0` are required for a clean silhouette cut.

> **Never use a `visible:` binding to gate the mask child's *dimensions*.** `visible: false` on the mask *Item* itself is fine (it only hides the source from the scene, the FBO is still captured via `layer.enabled`), but a `visible: false` binding on the inner white shape stops its geometry from propagating through the parent's layer — the mask texture goes stale and only recovers after a manual property change. Use conditional *dimensions* (width/height → 0) instead of conditional visibility. This is a real trap hit during the frame-ring build.

### Application: dim-with-selection-cutout (the screen snipper)

The snip overlay (`AreaPickerOverlay.qml`) dims everything outside the selection cutout with a **single custom fragment shader** (`quickshell/Shaders/frag/snipdim.frag` → `snipdim.frag.qsb`): a fullscreen pass whose uniforms carry the selection rect + corner radius, with an SDF rounded-rect test and `fwidth` anti-aliasing.

*   **Uniform-only hot path:** during a drag, every mouse-move updates scalar uniforms on one quad — no scene-graph geometry re-tessellation of four rects, and the rounded cutout falls out of the SDF for free. `MultiEffect`/OpacityMask remain rejected: their mask-source FBOs re-render every frame during high-frequency drags.
*   **Idle state:** When no selection exists (`selW/selH <= 0`), the shader dims the entire surface uniformly.
*   **Precedent:** same pipeline as `MatusRipple`/`MatusWaveSlider`/`BlobField` — hand-written `.frag`, compiled by `scripts/internal/compile-shaders.sh`, consumed via `ShaderEffect` with `blending: true` and premultiplied output.

---

## Shared rules (all patterns)

*   **Opaque shapes only.** Transparency is applied to the *parent wrapper* (or the field's `material`), never baked into the shape colors. This is what defeats the white-fringing and AA-cliff artifacts under Hyprland blur (see `gotchas.md` §7).
*   **Never `visible: false` on a `ClippingRectangle` or `Shape` whose geometry you need.** Qt's scene graph skips geometry generation for invisible shapes, so the FBO is empty. For mask sources use a `visible: false` *parent Item* (its `layer.enabled` still captures children); for conditional content use zero dimensions, not zero visibility.
*   **One surface, one blur sample.** Because every shell background (field, float capsules, dock) lives under the single `shellBackground` layer on the `matushell:shell` surface, Hyprland blurs them as one composite — there are no inter-surface seams. Splitting backgrounds across surfaces reintroduces them.
