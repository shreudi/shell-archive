# Shaders

GLSL fragment shaders (`frag/*.frag`) compiled to Qt shader binaries (`qsb/*.frag.qsb`) and consumed by `ShaderEffect` items. Pipeline rationale lives in `docs/architecture/zesis-optimizations.md`.

| Shader | Consumer | Purpose |
|--------|----------|---------|
| `cava.frag` | `Modules/Background/BackgroundWidgets/Visualiser/BackgroundVisualiser.qml` | Audio visualiser: bars / outlined wave / pure wave styles |
| `ripple.frag` | `Components/Visual/MatusRipple.qml` | Expanding press ripple clipped to per-corner rounded rect |
| `concavedcard.frag` | `Components/Visual/MatusConcavedCard.qml` | Concaved-card silhouette: rounded body unioned with up to 4 concave fillet flares (bar waterdrop, drawer, dock preview, popout backgrounds) |
| `snipdim.frag` | `Modules/AreaPicker/Common/AreaSelection.qml` | Dim scrim with a rounded selection cutout |
| `waveslider.frag` | `Components/Sliders/MatusWaveSlider.qml` | Wave-shaped media seek track |
| `liquidshape.frag` | `Modules/Bar/Popout/SystemMonitor/Components/LiquidShape.qml` | Liquid fill inside an M3 shape (mask texture) |
| `wavegauge.frag` | `Modules/Bar/Popout/PowerProfile/Components/WaveBatteryGauge.qml` | Battery wave fill inside a rounded rect |
| `spokehalo.frag` | `Modules/Bar/Popout/Dashboard/Home/HomeVisualiser.qml` | Audio-reactive radial spoke halo |
| `discart.frag` | `Modules/Bar/Popout/Dashboard/Home/HomeVisualiser.qml` | Circular album art crop |
| `wavydivider.frag` | `Components/Visual/MatusWavyDivider.qml` | Flowing sinusoidal divider line (animated SDF wave) |
| `wavyprogress.frag` | `Components/Visual/MatusCircularProgress.qml` (`Type.Wavy`) | Wavy circular progress ring (SDF arc, sine-modulated radius) |

Rebuild all binaries after editing any `.frag` (also run by `install.sh`):

```bash
./scripts/internal/compile-shaders.sh
```

Gotchas:

- Every `.frag` starts with `mat4 qt_Matrix; float qt_Opacity;` in its uniform block — Qt injects those two; all custom uniforms follow.
- **QML `color` uniforms arrive premultiplied** (see Qt's `ShaderEffect` docs). Never multiply `.rgb` by `.a` again; scale the whole vec4 by coverage instead.
- Output must be premultiplied alpha, with `blending: true` on the consuming `ShaderEffect`.
- GLSL ES 1.00 (a compile target) lacks `min`/`max` integer overloads — use ternaries for int math.
