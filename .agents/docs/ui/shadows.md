# Shadow System & Selection Guide

<!--
Agent Navigation Card:
- Domain: Unified Shell Shadow Tokens, Zero-FBO MatusShellShadow, BlobField Analytical Shadows, and MultiEffect Complex-Shape Fallback
- Primary Code Locations: quickshell/Components/Visual/MatusShellShadow.qml, quickshell/Core/Theming.qml, quickshell/Modules/UnifiedShell/ShellBackgrounds.qml, quickshell/Shaders/frag/blobfield.frag
- Key Symbols: `MatusShellShadow`, `Theming.shellShadowColor`, `Theming.shellShadowOpacity`, `Theming.shellShadowBlurMax`, `BlobField`, `MultiEffect`
- Related Docs: .agents/docs/ui/design-tokens.md, .agents/docs/ui/shell-silhouettes.md, .agents/docs/constraints/performance.md, .agents/docs/constraints/gotchas-qt-ui.md
-->

Matushell uses a single unified shadow recipe (`Theming.shellShadow*`) across floating surfaces, modals, lockscreen pills, and unified shell silhouettes.

---

## 1. Unified Shadow Tokens

Defined in [`Theming.qml`](../../quickshell/Core/Theming.qml):

| Token | Value | Role |
| :--- | :--- | :--- |
| `Theming.shellShadowColor` | `Theming.shadow` | Matugen M3 `shadow` color |
| `Theming.shellShadowOpacity` | `0.4` | Unified shadow alpha |
| `Theming.shellShadowBlurMax` | `20` | Effective blur radius in px |

All shell shadows are gated by `MatusConfig.appearance.shadowsEnabled` (Hub → Style → Appearance).

---

## 2. Which Shadow Mechanism to Use

Pick the mechanism based on the **shape** of the surface casting the shadow:

| Surface Shape | Mechanism | FBO Cost | Where / Examples |
| :--- | :--- | :--- | :--- |
| **Simple opaque `Rectangle` or uniform rounded `Rectangle`** | `MatusShellShadow` (`qs.Components.Visual`) | **0 FBO** (analytical `RectangularShadow`) | Floating bar islands (`BarFloatIsolated`), float popouts (`BarPopoutFloatCards`), float sidebar/drawer (`SidebarBackground`, `DrawerBackground`, `DockPreviewBackground`), island pill mode (`IslandBackground`), overlays/modals (`MatusFloatingWindow`, `MatusCenteredModal`, `MatusSearchDropdown`, `WallpaperPopupCard`), edit mode (`EditWidgetMenu`, `EditWidgetConfigPanel`, `CardPoster`) |
| **Unified shell / waterdrop / connected silhouettes** | `BlobField` (`ShellBackgrounds.qml`) | **0 extra shadow FBO** (in-shader Gaussian CDF in `blobfield.frag`) | Connected frame ring, hugging bar/sidebar, waterdrop bar/popout/sidebar/drawer, `BarFloatPill` |
| **Complex silhouettes (`MatusConcavedRect`), per-corner radii, translucent frosted glass, or text/artwork** | `layer.enabled` + `MultiEffect` using `Theming.shellShadow*` | **1 FBO** (must be decoupled from interactive children) | `WallpaperFloatingBar`, `EditModeDrawer`, `EditModeToolbar`, `IslandBackground` notch mode (`BlobField`), Lockscreen frosted glass pills/cards (`LockPasswordField`, `LockPowerMenu`, `LockQuickTools`, `LockToast`, `LockNotificationsCard`), `HubClockVisual`, `LyricsLine` |

---

## 3. Usage Patterns

### 3.1 Standard `MatusShellShadow` (Simple Rects & Rounded Rects)

Place `MatusShellShadow` directly inside a `Rectangle`. It fills the parent, sits at `z: -1`, auto-inherits `parent.radius`, and gates visibility on `MatusConfig.appearance.shadowsEnabled && active`:

```qml
import QtQuick
import qs.Core
import qs.Components.Visual

Rectangle {
    radius: Theming.radiusLg
    color: Theming.surface

    MatusShellShadow {}
}
```

Use `active` to tie the shadow to reveal/animation thresholds, or override `radius`/`blur`/`spread`/`color` when animating card elevation (e.g. `EditWidgetConfigPanel.qml`, `CardPoster.qml`):

```qml
MatusShellShadow {
    active: root.panelRevealProgress > 0.001
}
```

### 3.2 `BlobField` Connected & Waterdrop Surfaces

Surfaces that feed shapes into `ShellBackgrounds.qml`'s `BlobField` (`BarFieldShapes`, `BarPopoutBackground`, `BarPopoutTopBackground`, `SidebarBackground` connected/waterdrop, `DrawerBackground` connected/waterdrop) get their shadow analytically from [`blobfield.frag`](../../quickshell/Shaders/frag/blobfield.frag). Do **not** add `MatusShellShadow` or `MultiEffect` to them — only their detached `float` `Rectangle` branches (or non-ring fallback strips) use `MatusShellShadow`.

### 3.3 `MultiEffect` for Complex Shapes & Translucent Frosted Glass

`QtQuick.Effects.RectangularShadow` (`MatusShellShadow`) renders a solid filled rounded rectangle behind the host (`z: -1`) and only supports a single uniform `radius`:
- **Translucent / frosted-glass surfaces** (Lockscreen pills & cards over the blurred `LockscreenSurface` wallpaper): `RectangularShadow` fills behind the translucent interior, darkening and muddying the frosted glass look. `MultiEffect` on a decoupled inert background `Rectangle` preserves the frosted glass translucency while casting the drop shadow.
- **Complex silhouettes & per-corner radii**: `MatusConcavedRect` concave fillets and per-corner connected card stacks (`topLeftRadius` ≠ `bottomLeftRadius`) cannot be expressed with a uniform `radius`.

For those cases, place the shape inside an inert, non-interactive host item (see [performance.md](../constraints/performance.md) §14 and [gotchas-qt-ui.md](../constraints/gotchas-qt-ui.md) §23) and bind `MultiEffect` to the unified tokens:

```qml
Item {
    anchors.fill: parent
    layer.enabled: root.visible && MatusConfig.appearance.shadowsEnabled
    layer.smooth: true

    layer.effect: MultiEffect {
        shadowEnabled: true
        blurMax: Theming.shellShadowBlurMax
        shadowColor: Theming.shellShadowColor
        shadowOpacity: Theming.shellShadowOpacity
    }

    MatusConcavedRect { ... }
}
```

---

## 4. Rules & Anti-Patterns

- **Never use `layer.enabled` + `MultiEffect` on a simple `Rectangle`**: `MultiEffect` allocates an offscreen FBO texture, reallocates on every resize animation frame, and clips shadows to item bounds unless padded. Always use `MatusShellShadow`.
- **Never attach `MultiEffect` to a container with interactive children**: Text cursors, clocks, and hover ripples dirty the FBO every frame. Always decouple the shadow host from content.
- **Never double-shadow `BlobField` feeders**: Connected/waterdrop backgrounds are shaded by `BlobField`; adding `MatusShellShadow` on top duplicates or clips shadows.
