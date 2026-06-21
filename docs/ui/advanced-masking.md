# Advanced Masking & Seamless Transparency
`Keywords: masking, ShaderEffectSource, MultiEffect, transparency, alpha blending, FBO, white edge artifact, drop shadow, ClippingRectangle, RoundCorner, seamless`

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
* Apply the **actual semi-transparent color** (`Theming.withAlpha`) directly to these shapes.
* The parent `Item` must have `layer.enabled: true` and `layer.smooth: true`.

```qml
    Item {
        id: panelMask
        anchors.fill: parent
        layer.enabled: true
        layer.smooth: true

        ClippingRectangle {
            id: mainBody
            color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.panelTransparency)
            // ... radii and anchors ...
        }

        RoundCorner {
            color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.panelTransparency)
            // ...
        }
    }
```

### 3. The ShaderEffectSource (The Middleman)
Do **not** use `visible: false` or `opacity: 0` on the mask, as it breaks Qt's geometry generation for complex shapes. Instead, feed the visible mask into a `ShaderEffectSource` and use `hideSource: true`. This hides the item from the screen while guaranteeing the FBO texture is perfectly rendered.

```qml
    ShaderEffectSource {
        id: panelMaskTexture
        sourceItem: panelMask
        hideSource: true
        live: true
    }
```

### 4. The Shadow Caster
Create a base `Rectangle` that fills the tight bounding box.
* Set its color to **`"transparent"`**. This makes the base invisible, acting purely as a vehicle for the shadow and the mask.
* Apply `layer.enabled: true` and `MultiEffect`.
* You **must** include `maskThresholdMin: 0.5` and `maskSpreadAtMin: 1.0` to ensure the alpha channel cuts perfectly.

```qml
    Rectangle {
        anchors.fill: parent
        color: "transparent"

        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: panelMaskTexture
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
            
            shadowEnabled: true
            shadowBlur: 1.0
            shadowColor: Qt.rgba(0, 0, 0, 0.5)
            shadowVerticalOffset: 0
            shadowHorizontalOffset: 0
        }
    }
```

### Summary of Data Flow
1. Solid pieces are drawn semi-transparently.
2. `layer.enabled` flattens them into a single seamless FBO, bypassing double-blending.
3. `ShaderEffectSource` safely hides them from the UI while keeping the FBO alive.
4. `MultiEffect` reads the FBO's transparent pixels, draws them, and casts a smooth shadow from their exact alpha silhouette behind a fully transparent base.
