# Font Rendering Strategy

<!--
Agent Navigation Card:
- Domain: Font Rendering Pipeline, Native FreeType Rasterization, Variable Axes, and MatusIcon
- Primary Code Locations: `shell.qml`, `Core/Theming.qml`, `Components/Visual/MatusIcon.qml`, `dots/fontconfig/fonts.conf`
- Key Symbols: `NativeTextRendering`, `Google Sans Flex`, `Material Symbols Rounded`, `font.variableAxes`
- Related Docs: docs/ui/design-tokens.md, docs/ui/components.md
-->

Matushell uses a multi-layer font rendering strategy to achieve crisp, good-looking text. Every decision is intentional and documented here — do not change these settings without understanding the trade-offs.

---

## 1. Global Native Text Rendering

**Pragma:** `//@ pragma NativeTextRendering` in `shell.qml`

This calls `QQuickWindow::setTextRenderType(NativeTextRendering)`, flipping the global default so all `Text` / `TextInput` elements use **FreeType** rasterization (via Qt's `QFreeTypeFontEngine`) instead of Qt's default distance-field texture pipeline.

| Pipeline | Crispness | Transforms | Fontconfig hinting |
|----------|-----------|------------|-------------------|
| `QtRendering` (default) | Soft at small sizes | Survives scaling/rotation | Ignored |
| `NativeRendering` (Matushell) | Crisp at small sizes | Blurs if scaled/rotated | Honored |

Native rendering is the right choice for a desktop shell where text is static and axis-aligned. It honors the fontconfig hinting policy (§2) and produces sharper glyphs at 10–16px UI sizes.

---

## 2. Fontconfig Policy

**File:** `dots/fontconfig/fonts.conf`

| Setting | Value | Rationale |
|---------|-------|-----------|
| `rgba` | `none` (grayscale AA) | Subpixel rendering breaks under fractional Wayland scaling, `layer.enabled` FBOs, and Hyprland blur — colored fringes smear into halos. Grayscale stays clean across all compositing paths. |
| `hinting` | `true` | Enables FreeType hinting for stem-grid alignment. |
| `hintstyle` | `hintslight` | Enough grid snap for sharp stems, no shape distortion on modern high-DPI displays. `hintfull` mangles glyphs on 150+ DPI panels. |
| `lcdfilter` | `lcddefault` | Standard LCD filter, harmless under grayscale AA. |
| `antialias` | `true` | Enables anti-aliased glyph edges. |

> **RULE:** Never switch `rgba` to `rgb`/`bgr`. The colored subpixel fringes survive through Hyprland blur and layer FBO compositing as visible orange-blue edges.

---

## 3. Variable Font Axes (Google Sans Flex)

Google Sans Flex is a variable font with `wght`, `wdth`, and `GRAD` axes. Matushell uses `font.variableAxes` (Qt 6.7+) instead of `font.weight` for all Google Sans Flex text elements.

### Token mapping

| Token | `wght` | Purpose |
|-------|--------|---------|
| `Theming.fontAxesLight` | 300 | Light text |
| `Theming.fontAxesRegular` | **450** | Body text (Font.Normal=400 cannot reach 450) |
| `Theming.fontAxesMedium` | 500 | Labels, values |
| `Theming.fontAxesDemiBold` | **550** | Titles (Font.DemiBold=600 cannot reach 550) |
| `Theming.fontAxesBold` | 700 | Headers, emphasis |

> **Why axes over enums:** Qt's `Font.Normal` is fixed at 400, but Google Sans Flex is designed for 450 as the regular weight. Only `font.variableAxes` can express the true intermediate weights. The old `fontWeight*` tokens remain for non-variable fonts (mono, nerd fonts).

### Usage pattern
```qml
Text {
    font.family: Theming.fontFamily
    font.variableAxes: Theming.fontAxesMedium  // NOT font.weight
}
```

### Dark-mode grade compensation
`Theming.fontIconGrad` returns `-25` in dark mode, `0` in light mode. This is used by `MatusIcon` to lighten icon strokes so they read as the same visual weight on dark backgrounds.

---

## 4. MatusIcon Component

**File:** `Components/Visual/MatusIcon.qml`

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

## 6. Text Inside `layer.enabled` Subtrees

When `layer.enabled: true` is set on an item, its entire subtree renders to an offscreen FBO texture. `NativeRendering` text inside an FBO can lose crispness if the FBO is subsequently scaled or transformed.

**Current architecture (no overrides needed):**
- `MatusCenteredModal` — background/shadow separated from content (content renders directly, not in the shadow FBO)
- `BarPopout` / `BarPopoutBackground` — popout background shapes (rendered inside `ShellBackgrounds`) are separate from the content slot
- `MediaPlayer` — layers are for album art masking only
- `LockscreenSurface` — `mainCard` layer is shadow-only (no scaling), FBO at correct DPR = pixel-identical text

**Future rule:** If you add text inside a `layer.enabled` container that applies scaling, rotation, or fractional-size animation, set `renderType: Text.QtRendering` on that text — distance-field text survives texture resampling better than native glyphs.

---

## 7. Font Loading

Google Sans Flex is loaded via `FontLoader` from bundled `assets/fonts/GoogleSansFlex.ttf`:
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

## 8. Mono / Nerd Font Exception

Non-variable fonts (Google Sans Code, JetBrainsMono Nerd Font) do not support `font.variableAxes`. These text elements use `font.weight: Theming.fontWeight*` (the old enum-based tokens). This is correct — do not convert them to axes tokens.
