# Font & Shape Rendering Strategy

<!--
Agent Navigation Card:
- Domain: Font & Shape Rendering, Native FreeType Rasterization, Scaling Text, and Shape.CurveRenderer
- Primary Code Locations: `quickshell/shell.qml`, `quickshell/Core/Theming.qml`, `quickshell/Components/Visual/MatusIcon.qml`, `dots/fontconfig/fonts.conf`
- Key Rules: Default NativeRendering, QtRendering for scaling text (no layers), Shape.CurveRenderer for smooth shapes
- Related Docs: .agents/docs/ui/design-tokens.md, .agents/docs/ui/components.md, .agents/docs/constraints/performance.md
- Relevant Skills: frontend-design
-->

Matushell uses a multi-layer font and vector shape rendering strategy to achieve crisp, good-looking typography and perfectly smooth geometry across high-DPI displays.

---

## 1. Global Native Text Rendering

**Pragma:** `//@ pragma NativeTextRendering` in `quickshell/shell.qml`

This calls `QQuickWindow::setTextRenderType(NativeTextRendering)`, setting the global default so all `Text` / `TextInput` elements use **FreeType** rasterization (via Qt's `QFreeTypeFontEngine`) instead of Qt's default distance-field pipeline.

| Pipeline | Crispness | Transforms & Scaling | Fontconfig Hinting | Default In Matushell |
|---|---|---|---|---|
| **`NativeRendering`** | **Ultra-crisp** at small UI sizes (10–16px) | Blurs if scaled/rotated dynamically | **Honored** | **YES (Global Default)** |
| **`QtRendering`** | Soft at small sizes | **Survives smooth scaling & rotation** | Ignored | **Only when text scales** |

Native rendering is the optimal default for a desktop shell where text is static and axis-aligned. It honors the system fontconfig hinting policy (§2) and produces sharper glyph stems.

---

## 2. Dynamic Scaling Text (`renderType: Text.QtRendering`)

### The Scaling Text Rule
When a `Text` element or its parent container undergoes **continuous dynamic scaling, rotation, or zoom transitions**:
- Explicitly set `renderType: Text.QtRendering` on the `Text` item.
- Distance-field vector textures scale smoothly across any fractional scale without rasterization blur.

```qml
Text {
    text: "Scaling Label"
    font.family: Theming.fontFamily
    renderType: Text.QtRendering  // Use distance-field rendering for scaling text
}
```

With `MatusText` the same override applies on the instance — the primitive defaults to NativeRendering, so scaling text sets `renderType: Text.QtRendering` explicitly (e.g. `StyledTextInput`'s floating label, `LyricsView`'s scaled current line).

### ⚠️ Never Use `layer.enabled` on `QtRendering` Text
- **RULE:** Do NOT set `layer.enabled: true` on text using `QtRendering` (or on its immediate container).
- **Reason:** Distance-field rendering evaluates vectors directly in the shader at screen resolution. Wrapping it in `layer.enabled` captures it into an offscreen fixed-resolution FBO texture, destroying vector sharpness, forcing continuous FBO reallocations during scale animations, and introducing blur.
- **Documented exception:** `LyricsLine` (`quickshell/Modules/Bar/Popout/Dashboard/Music/LyricsLine.qml`) renders karaoke glyph rows with the global NativeRendering default into a `ShaderEffectSource` (`hideSource`) + `ShaderEffect` per row (lyrics_fill.frag.qsb): the text item supplies only alpha coverage and the shader paints the fill edge across the glyphs. This is the same fixed-resolution-FBO trade-off (each row rasterizes into an FBO grabbed once per laid-out row; only in-viewport lyric rows pay it), ported verbatim from dux-shell — rows are measured by the same text type that draws them (LineMeasure probe), so advances never drift. Do not extend this pattern to continuously scaling text.

---

## 3. Shape Rendering & Smooth Curves (`preferredRendererType: Shape.CurveRenderer`)

For all QtQuick `Shape` elements (e.g. curved fillets, custom polygon paths, arcs, or wave paths):
- **ALWAYS declare `preferredRendererType: Shape.CurveRenderer`**.

```qml
import QtQuick.Shapes

Shape {
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer  // Enforce GPU analytic curve evaluation

    ShapePath {
        strokeWidth: 2
        strokeColor: Theming.primary
        fillColor: "transparent"
        // Smooth path curves...
    }
}
```

### Why `Shape.CurveRenderer`?
1. **Analytic Anti-Aliasing:** `CurveRenderer` evaluates mathematical quadratic and cubic Bézier curves directly on the GPU without pre-tessellating into polygon approximations.
2. **Zero Jagged Edges:** Prevents stepped polygon artifacts on high-DPI displays and during scale/morph animations.
3. **High Performance:** Offloads curve evaluation to the fragment shader, eliminating CPU path tessellation stalls.

---

## 4. Fontconfig Policy

**File:** `dots/fontconfig/fonts.conf`

| Setting | Value | Rationale |
|---|---|---|
| `rgba` | `none` (grayscale AA) | Subpixel rendering breaks under fractional Wayland scaling, `layer.enabled` FBOs, and Hyprland blur — colored fringes smear into halos. Grayscale stays clean across all compositing paths. |
| `hinting` | `true` | Enables FreeType hinting for stem-grid alignment. |
| `hintstyle` | `hintslight` | Enough grid snap for sharp stems, no shape distortion on modern high-DPI displays. `hintfull` mangles glyphs on 150+ DPI panels. |
| `lcdfilter` | `lcddefault` | Standard LCD filter, harmless under grayscale AA. |
| `antialias` | `true` | Enables anti-aliased glyph edges. |

> **RULE:** Never switch `rgba` to `rgb`/`bgr`. Colored subpixel fringes survive through Hyprland blur and layer FBO compositing as visible orange-blue halos.

---

## 5. Variable Font Axes (Google Sans Flex)

Google Sans Flex is a variable font with `wght`, `wdth`, and `GRAD` axes. Matushell uses `font.variableAxes` (Qt 6.7+) instead of `font.weight` for all Google Sans Flex text elements.

### Token Mapping

| Token | `wght` | Purpose |
|---|---|---|
| `Theming.fontAxesLight` | 300 | Light text |
| `Theming.fontAxesRegular` | **400** | Body text (matches standard Regular) |
| `Theming.fontAxesMedium` | 500 | Labels, values |
| `Theming.fontAxesDemiBold` | **550** | Titles (Font.DemiBold=600 cannot reach 550) |
| `Theming.fontAxesBold` | 600 | Headers, emphasis |

```qml
MatusText {
    text: "Label"                     // family, size, color, vCenter default in
    size: Theming.fontSizeNormal      // alias to font.pixelSize
    weight: MatusText.Weight.Medium   // resolves fontAxesMedium (wght 500) + enum weight
}
```

> **RULE:** Never set `font.variableAxes` or raw `font.weight` on Flex text directly — use the `MatusText.weight` enum (or the `axes` override for off-ladder values). Bare-`Text` exceptions carry a `// matus-text-keep:` marker.

### Dark-Mode Grade Compensation
`Theming.fontIconGrad` returns `-25` in dark mode, `0` in light mode. This is used by `MatusIcon` to lighten icon strokes so they read as the same visual weight on dark backgrounds.

---

## 6. MatusText — Standard Text Primitive

**File:** `quickshell/Components/Visual/MatusText.qml`

All body and label text uses `MatusText` instead of bare `Text`. The primitive encapsulates the global NativeRendering default (§1), the Flex family + variable-axis ladder (§5), vCenter alignment, on-surface color, and link color — so call sites declare only what differs.

| Property | Default | Purpose |
|---|---|---|
| `weight` | `Weight.Regular` (400) | `Light` 300 / `Regular` 400 / `Medium` 500 / `DemiBold` 550 / `Bold` 600 — resolves `variableAxes` (Flex; mono/nerd fonts fall back to the enum weight, `Bold` = 700) automatically |
| `size` | `Theming.fontSizeSmall` | Alias to `font.pixelSize`; set from `Theming.fontSize*` tokens |
| `axes` | `null` | Raw `variableAxes` override for off-ladder values (`{"wght": 900, "wdth": 100}` heroes); wins over `weight` |

Standard `Text` properties (elide, wrap, `font.features: {"tnum": 1}`, family overrides, `textFormat`) still work on instances. Scaling/animated text overrides `renderType: Text.QtRendering` (§2). Intentional bare-`Text` survivors (Titan One display digits, whole-group `font:` placeholders, icon-as-text) are marked `// matus-text-keep: <reason>`.

---

## 7. MatusIcon Component

**File:** `quickshell/Components/Visual/MatusIcon.qml`

All Material Symbols icons must use `MatusIcon` instead of bare `Text`. It encapsulates:
- `font.family: Theming.fontFamilyIcon` (Material Symbols Rounded)
- `font.hintingPreference: Font.PreferNoHinting` (hinting distorts symbol shapes)
- `font.variableAxes` with:
  - `FILL`: 0 (outlined) or 1 (filled) — exposed via the `fill` property
  - `GRAD`: theme-aware via `Theming.fontIconGrad`
  - `opsz`: tracks `fontInfo.pixelSize` (optical size adapts to render size)
  - `wght`: mirrors `fontInfo.weight` (inherits caller's weight)

```qml
MatusIcon {
    text: "bluetooth"
    color: Theming.primary
    font.pixelSize: Theming.iconSize
    fill: 1  // filled variant
}
```

> **RULE:** Never use bare `Text { font.family: Theming.fontFamilyIcon }` — always use `MatusIcon`.

---

## 8. Font Loading

Google Sans Flex is loaded via `FontLoader` from bundled `quickshell/assets/fonts/GoogleSansFlex.ttf`:
```qml
FontLoader {
    id: flexLoader
    source: Qt.resolvedUrl("../assets/fonts/GoogleSansFlex.ttf")
}
```
`Theming.fontFamily` binds to `flexLoader.name`. This registers the font application-private (not system-wide).

Titan One (single-weight display font for the pixel clock style) is bundled the same way (`TitanOne-Regular.ttf` + `TitanOne-OFL.txt`, SIL OFL 1.1) and exposed as `Theming.fontFamilyDisplay`. It has one weight — do not apply `font.variableAxes` or weight tokens to it.

Material Symbols Rounded, Google Sans Code, and JetBrainsMono Nerd Font are system-installed and resolved via fontconfig by family name.

---

## 9. Mono / Nerd Font Exception

Non-variable fonts (Google Sans Code, JetBrainsMono Nerd Font) do not support `font.variableAxes`. With `MatusText` this is automatic: the `weight` enum resolves to `Theming.fontWeight*` enums when the family override is a non-variable font — just set `font.family: Theming.fontFamilyMono` (or `fontFamilyNerd`) and `weight` as usual.
