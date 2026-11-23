<!--
Agent Navigation Card:
- Domain: Desktop Background Widgets, Continuous Percentage Scaling, Layout Mode Decoupling, and Fixed Design Metrics
- Reference Repository: P3DROVFX/ii-p3drovfx (cloned locally at ~/.opensrc/repos/github.com/P3DROVFX/ii-p3drovfx/dev)
- Key Reference Files (ii-p3drovfx):
  - dots/.config/quickshell/ii/modules/common/widgets/ResizeGrip.qml (Corner resize grip component & interaction)
  - dots/.config/quickshell/ii/modules/ii/background/widgets/AbstractBackgroundWidget.qml (Lines 584–691 resize gesture lifecycle, lines 1563–1600 counter-scaled resizeReadout pill badge)
  - dots/.config/quickshell/ii/modules/ii/background/widgets/ExpressiveCardWidget.qml (contentScale, designWidth, designHeight layout pattern)
  - dots/.config/quickshell/ii/modules/ii/background/widgets/Supersampled.qml (Canvas / FBO supersampling and counter-scaling)
  - dots/.config/quickshell/ii/modules/settings/configs/widgets/WidgetSizeSlider.qml (Percentage slider 50%–200%)
- Primary Code Locations (Matushell):
  - quickshell/Core/MatusConfig.qml
  - quickshell/Modules/Background/BackgroundWidgets/BackgroundWidgets.qml
  - quickshell/Modules/Background/BackgroundWidgets/Components/BackgroundWidgetWrapper.qml
  - quickshell/Components/Visual/MatusSupersampled.qml
  - quickshell/Modules/Background/BackgroundWidgets/Clock/ (CookieClock.qml, PixelClock.qml, StackedClock.qml)
  - quickshell/Modules/Background/BackgroundWidgets/Weather/ (WeatherCard.qml, WeatherPill.qml)
  - quickshell/Modules/Background/BackgroundWidgets/Misc/ (TodoWidget.qml, CalendarWidget.qml, NotesWidget.qml, TimersWidget.qml, UserCardWidget.qml, MediaWidget.qml, ImageConverterWidget.qml, CustomTextWidget.qml, CustomImageWidget.qml, StickerWidget.qml)
  - quickshell/Modules/Background/BackgroundWidgets/System/ (ResourcesWidget.qml)
  - quickshell/Modules/Hub/Pages/BackgroundWidgets/
- Key Symbols: BackgroundWidgetWrapper, ResizeGrip, resizeReadout, MatusSupersampled, MatusConfig.backgroundWidgets.*.scale, sizeMode, visualWidth, visualLeftOffset, settledScale
- Related Docs:
  - .agents/docs/architecture/background-widgets.md
  - .agents/docs/architecture/background-widget-styles.md
  - .agents/docs/constraints/performance.md
  - .agents/docs/constraints/gotchas.md
  - .agents/docs/ui/design-tokens.md
- Relevant Skills: code-structure, frontend-design, code-convention, code-review
-->

# Desktop Background Widgets: Uniform Scaling & Layout Modes Decoupling Plan

## 1. Overview & Motivation

Matushell's desktop background widgets currently conflate **layout modes** with **scaling**:
- Dragging a resize handle steps through arbitrary pixel width thresholds to switch discrete layout modes (`1x1` → `1x2` → `2x2` → `2x3`).
- Inside widgets, dimensions, fonts, paddings, and radii are multiplied by theme multipliers (`* Theming.paddingMultiplier`, `* Theming.fontMultiplier`, etc.). When a user alters a global font or padding slider to tune their status bar or control center, desktop background widgets distort their aspect ratios and lose optical balance.
- Users cannot scale a widget to be larger or smaller in percentage (e.g. 125% or 80%) independently of its layout mode.

Following reference architecture analysis of **`ii-p3drovfx`** (`https://github.com/P3DROVFX/ii-p3drovfx`), this plan establishes:
1. **Decoupled Scale vs. Layout Modes:** Scale is a continuous uniform percentage (`50%` to `200%`, default `100%`) stored per widget. Layout modes (`1x1`, `1x2`, `2x2`, `2x3`) represent distinct structural variants switched via a dedicated **Mode Button** on the widget handle cluster (or in Settings). Changing the mode retains the user's chosen scale factor, and scaling a widget scales all its modes uniformly.
2. **Fixed Design Metrics (Elimination of Multiplier Soup):** All widgets discard the brittle `* Theming.*Multiplier` expressions and adopt strictly fixed, pixel-perfect design metrics per layout mode. The uniform scale multiplier handles overall sizing cleanly.
3. **Corner Resize Grip with Live Readout Badge:** A diagonal drag grip with 5% quantization, magnetic detent at 100%, Shift-bypass for 1% precision, double-click to reset, and a floating pill readout (`"100%"`, `"125%"`) counter-scaled to remain 1:1 pixel-crisp on screen.
4. **Sharpness & Pixel Quality Protection:** Canvas supersampling (`MatusSupersampled.qml`), settled-scale latching (preventing mid-drag texture reallocations), and visual bounds offset compensation for edge clamping and `MatusDitherBlur` wallpaper sampling.

---

## 2. Architectural Comparison: Current vs. Target

| Aspect | Current Matushell Implementation | Target Implementation (`ii-p3drovfx` model) |
| :--- | :--- | :--- |
| **Scaling Model** | None. Only stepped width resizing that flips `sizeMode`. | Continuous uniform scale (`0.50` to `2.00`) per widget + optional global master. |
| **Layout Mode Change** | Dragging horizontal edge past width thresholds. | Dedicated **Mode Button** in handle cluster (or Hub settings). |
| **Internal Metrics** | Multiplied by `paddingMultiplier`, `fontMultiplier`, etc. | Strictly fixed design pixels per mode (e.g. fixed 14px font, fixed 16px pad). |
| **Resize Interaction** | Horizontal width drag handle (`resizeHandle`). | Diagonal corner resize grip (`ResizeGrip`) with pointer distance math. |
| **Scale Readout** | None. | Floating M3 pill badge above widget (`"125%"`), counter-scaled to 1:1. |
| **Sharpness Protection** | None (assumes native layouts). | `MatusSupersampled.qml` for Canvas/dials; settled-scale latching for FBOs. |
| **Blur Shader UVs** | Assumes 1:1 layout bounds on desktop canvas. | UV scale and offset compensated by `effectiveScale` and visual center offsets. |

---

## 3. Reference Source of Truth: `ii-p3drovfx`

When implementing or delegating tasks under this plan, refer to the local clone in `opensrc`:
- **Repository path:** `~/.opensrc/repos/github.com/P3DROVFX/ii-p3drovfx/dev/`

### 3.1 Key Files & Implementation Locations in `ii-p3drovfx`

#### 1. Resize Grip Component (`dots/.config/quickshell/ii/modules/common/widgets/ResizeGrip.qml`)
- Hit target size 40×40px, anchored bottom-right (`margins: -6px`), with `cursorShape: Qt.SizeFDiagCursor`.
- Inner 22×22px rounded rectangle (`radius: 7`), displaying icon `"open_in_full"`.
- Prevents drag stealing on parent (`preventStealing: true`). Emits `pressed`, `positionChanged`, `released`, `doubleClicked`.

#### 2. Scale Gestures & Counter-Scaled Readout (`dots/.config/quickshell/ii/modules/ii/background/widgets/AbstractBackgroundWidget.qml`)
- **Distance-based Scale Calculation (Lines 594–672):**
  ```js
  // beginResizeGesture
  const centre = Qt.point(width / 2, height / 2);
  const p = resizeHandle.mapToItem(frame, mouse.x, mouse.y);
  _resizeStartDist = Math.max(1, Math.hypot(p.x - centre.x, p.y - centre.y));
  _resizeStartScale = _currentScaleFactor();

  // updateResizeGesture
  const dist = Math.max(1, Math.hypot(gp.x - _resizeCentreGlobal.x, gp.y - _resizeCentreGlobal.y));
  _resizePreviewScale = _quantiseScale(_resizeStartScale * (dist / _resizeStartDist));
  ```
- **Quantization & Magnetic Detent (Lines 584–592):**
  ```js
  function _quantiseScale(raw) {
      const v = WidgetDragMath.clamp(raw, _resizeMinScale, _resizeMaxScale);
      if (_resizeFreeStep) return Math.round(v * 100) / 100; // Shift key = 1%
      if (Math.abs(v - 1) <= _resizeDetent) return 1;        // ±0.03 = snap to 100%
      return Math.round(v / _resizeStep) * _resizeStep;      // 0.05 (5% steps)
  }
  ```
- **Floating Percentage Readout Pill (Lines 1563–1588):**
  ```qml
  Rectangle {
      id: resizeReadout
      visible: root.isResizing
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.bottom: parent.top
      anchors.bottomMargin: 10 / Math.max(0.001, root.effectiveScale)
      scale: 1 / Math.max(0.001, root.effectiveScale)
      transformOrigin: Item.Bottom
      color: Appearance.colors.colPrimary
      radius: Appearance.rounding.full
      // Contains StyledText displaying root.resizePreviewPercent + "%" in colOnPrimary
  }
  ```

#### 3. Fixed Canvas Design Pattern (`dots/.config/quickshell/ii/modules/ii/background/widgets/ExpressiveCardWidget.qml`)
- Cards define fixed design bounds (`designWidth: 240`, `designHeight: 240`).
- Sizing maps through content ratio:
  ```qml
  readonly property real contentScale: (root.options?.widgetSize ?? 100) / 100.0
  implicitWidth: root.designWidth * root.contentScale
  implicitHeight: root.designHeight * root.contentScale
  ```

#### 4. Canvas Supersampling (`dots/.config/quickshell/ii/modules/ii/background/widgets/Supersampled.qml`)
- Canvas expanded by `renderScale` (clamped 1.0 to 3.0) and counter-scaled by `1 / renderScale`:
  ```qml
  Item {
      id: holder
      width: root.width * root._f
      height: root.height * root._f
      transformOrigin: Item.TopLeft
      scale: 1 / root._f
  }
  ```

---

## 4. Mathematical & Technical Foundations (Matushell Port)

### 4.1 Live Resize Gesture & Quantization Math
In `BackgroundWidgetWrapper.qml`:
1. **Gesture Start (`beginResizeGesture`)**:
   - Freeze the widget's global center coordinates:
     ```js
     const centre = Qt.point(root.x + root.width / 2, root.y + root.height / 2);
     ```
   - Compute initial Euclidean distance from center to handle:
     ```js
     _resizeStartDist = Math.max(1, Math.hypot(mouse.x - centre.x, mouse.y - centre.y));
     _resizeStartScale = root.scale;
     _resizeActive = true;
     ```
2. **Live Distance & Quantization (`updateResizeGesture`)**:
   - On pointer movement, compute live distance `dist` and raw scale:
     ```js
     const rawScale = _resizeStartScale * (dist / _resizeStartDist);
     _resizePreviewScale = quantizeScale(rawScale);
     ```
3. **Quantization with Magnetic Detent (`quantizeScale`)**:
   ```js
   function quantizeScale(raw) {
       const v = Math.max(0.50, Math.min(2.00, raw));
       if (shiftHeld) // Shift held: free 1% step
           return Math.round(v * 100) / 100;
       if (Math.abs(v - 1.0) <= 0.03) // ±3% magnetic snap to 100%
           return 1.0;
       return Math.round(v / 0.05) * 0.05; // 5% quantization steps
   }
   ```
4. **Gesture Commit (`endResizeGesture`)**:
   - Commit `root.scale = _resizePreviewScale` to `MatusConfig.backgroundWidgets.<widget>.scale`.
   - Double-click on the grip immediately resets `root.scale = 1.0`.

### 4.2 Visual Bounds Offsets & Screen Edge Clamping
Because QtQuick scales items from `transformOrigin: Item.Center`, the visual bounds on screen differ from layout geometry:
```js
readonly property real visualWidth: width * root.scale
readonly property real visualHeight: height * root.scale
readonly property real visualLeftOffset: width * (1.0 - root.scale) / 2.0
readonly property real visualTopOffset: height * (1.0 - root.scale) / 2.0
```
- **Clamp Math (`clampX` / `clampY`)**:
  - The maximum allowed visual X is `canvas.width - visualWidth`.
  - In root coordinates:
    ```js
    function clampX(targetX) {
        if (!root.canvas) return targetX;
        const minX = visualLeftOffset;
        const maxX = root.canvas.width - root.width + visualLeftOffset;
        return Math.max(minX, Math.min(maxX, Math.round(targetX)));
    }
    ```
  - This guarantees widgets never clip past screen edges regardless of whether `scale` is 0.5x or 2.0x.

### 4.3 Counter-Scaling Chrome (Readout Badge & Handles)
- **Floating Percentage Readout (`resizeReadout`)**:
  - Anchored above widget: `anchors.horizontalCenter: parent.horizontalCenter`, `anchors.bottom: parent.top`, `anchors.bottomMargin: 10`.
  - Counter-scaled so it stays constant 1:1 pixel size regardless of widget scale:
    ```qml
    scale: 1 / Math.max(0.001, root.scale)
    transformOrigin: Item.Bottom
    ```
  - Pill styling: `Theming.primary` fill, `Theming.radiusFull` radius, `Theming.primaryOn` text (`MatusText`), displaying `Math.round(root.resizePreviewScale * 100) + "%"`.
  - Opacity-animated: visible strictly while `_resizeActive` is true.
- **Corner Handles & Settings Gear**:
  - Sized at fixed 28×28px, counter-scaled so buttons do not balloon when widgets are scaled up.

### 4.4 `MatusDitherBlur` Coordinate Compensation
For `blur` style widgets, `MatusDitherBlur.qml` samples the wallpaper using normalized UV offsets:
```qml
property vector2d uvOffset: Qt.vector2d(visualX / screenWidth, visualY / screenHeight)
property vector2d uvScale: Qt.vector2d(visualWidth / screenWidth, visualHeight / screenHeight)
```
Where `visualX = canvasX - visualLeftOffset` and `visualY = canvasY - visualTopOffset`. This ensures the frosted glass shader aligns with wallpaper pixels underneath down to the exact subpixel.

### 4.5 Canvas & FBO Supersampling (`MatusSupersampled.qml`)
For Canvas elements and custom dials (e.g. `CookieClock`, circular gauges):
- Multiplies internal buffer size by `renderScale = Math.max(1.0, Math.min(3.0, root.scale))`.
- Counter-scales by `1 / renderScale`:
  ```qml
  Item {
      id: holder
      width: root.width * root.renderScale
      height: root.height * root.renderScale
      transformOrigin: Item.TopLeft
      scale: 1 / root.renderScale
  }
  ```
- Result: vector paths and canvas strokes rasterize at high density without blurriness.

### 4.6 Settled-Scale Latching (Performance Constraint)
- In compliance with `.agents/docs/constraints/performance.md`: live dragging gestures manipulate `Item.scale` directly (fast GPU matrix transform).
- Expensive FBO re-allocations (`MultiEffect`, `layer.enabled`, Canvas redraws) bind to `settledScale` (the persisted scale), updating only when the resize drag ends.

---

## 5. Decoupling Layout Modes from Scaling

### 5.1 The Mode Switch Button
Multi-mode widgets declare their supported layout modes:
```qml
// In BackgroundWidgetWrapper:
property var availableModes: [] // e.g. ["1x1", "1x2", "2x2", "2x3"]
property string currentMode: ""
signal modeCycleRequested()
```
- In the handle cluster (beside settings gear), a **Mode Button** appears for widgets where `availableModes.length > 1`.
- Displays icon `"dashboard_customize"` or `"view_quilt"`.
- Clicking cycles to the next mode (`1x1` → `1x2` → `2x2` → `2x3` → `1x1`).
- The transition updates `MatusConfig.backgroundWidgets.<widget>.sizeMode`.
- **The widget scale is preserved:** switching from `1x1` to `2x2` keeps the widget at the user's chosen scale factor (e.g. 130%).

### 5.2 Standard Fixed Design Metrics Per Layout Mode
All widgets abandon token multiplier formulas and adhere to the standardized fixed baseline:

| Layout Mode | Design Width | Design Height | Typical Content Structure |
| :--- | :--- | :--- | :--- |
| **`1x1`** | `132px` | `128px` | Glance tile: single primary metric, glyph, or compact status |
| **`1x2`** | `276px` | `128px` | Horizontal strip: metric + detail row or 7-day compact bar |
| **`2x2`** | `276px` | `268px` | Interactive square deck: month calendar, todo list, sticky note editor |
| **`1x3`** | `420px` | `128px` | Panoramic bar: wide weather summary, now-playing media bar |
| **`2x3`** | `420px` | `268px` | Studio split deck: hero showcase left + interactive matrix/list right |

---

## 6. Widget Inventory & Design Matrix

| Widget | File Location | Supported Modes | Design Size (px) | Special Scale Considerations |
| :--- | :--- | :--- | :--- | :--- |
| **Cookie Clock** | `Clock/CookieClock.qml` | Fixed | `230×230` | `MatusSupersampled` for cookie shape and clock hands. |
| **Pixel Clock** | `Clock/PixelClock.qml` | Horizontal, Vertical | H: `420×150`, V: `276×252` | Overlapping display typography, Titan One or GSans. |
| **Stacked Clock** | `Clock/StackedClock.qml` | Fixed (content-driven) | ~`230×230` | Variable font weight axes, ordinal date banner. |
| **Weather Card** | `Weather/WeatherCard.qml` | `1x1`, `1x2`, `1x3`, `2x3` | Standard grid | Hero condition panel, 6-metric weather grid. |
| **Weather Pill** | `Weather/WeatherPill.qml` | Fixed | `240×240` | Masked to `MaterialShape.Shape.Pill`. |
| **At a Glance** | `AtAGlance/AtAGlance.qml` | Dynamic width | `275×120` base | Headline typography; scale scales text cleanly. |
| **Visualiser** | `Visualiser/BackgroundVisualiser.qml` | Fullscreen bottom | Fixed screen height | Pinned to screen bottom; not scaled by widget scale. |
| **Todo Widget** | `Misc/TodoWidget.qml` | `1x1`, `1x2`, `2x2`, `2x3` | Standard grid | Reference style state machine; morphing checkboxes. |
| **Calendar** | `Misc/CalendarWidget.qml` | `1x1`, `1x2`, `2x2`, `2x3` | Standard grid | Interactive month grid, day cells, month navigation. |
| **Notes** | `Misc/NotesWidget.qml` | `1x1`, `1x2`, `2x2` | Standard grid | List view, note editor, color tags. |
| **Timers** | `Misc/TimersWidget.qml` | Horizontal, Vertical | H: `420×132`, V: `140×420` | Pomodoro, Stopwatch, Countdown cards. |
| **Resources** | `System/ResourcesWidget.qml` | Grouped (H/V) or Free Cards | Card: `132×136` | Wave fills and morphing shape fills; free positioning. |
| **User Card** | `Misc/UserCardWidget.qml` | `1x1`, `1x2`, `2x2`, `2x3` | Standard grid | Profile avatar, uptime stats, greeting. |
| **Media** | `Misc/MediaWidget.qml` | `1x1`, `1x2`, `2x2`, `1x3`, `2x3` | Standard grid | Album art, wave seek slider, player controls. |
| **Lyrics** | `Misc/LyricsWidget.qml` | Small, Medium, Large | Dynamic | **Scaling Exception**: Excluded from GPU transform scaling (`resizable: false`) because GPU matrix scaling blurs offscreen `ShaderEffectSource` text glyphs in the karaoke sweep. Uses native font size (14–32px, default 20px) and display size presets (Small, Medium, Large) instead for 100% razor-sharp vector rendering. |
| **Image Converter** | `Misc/ImageConverterWidget.qml` | Fixed | `276×200` | Drop zone, format selector chips, progress bar. |
| **Custom Text** | `Misc/CustomTextWidget.qml` | Fixed | Content-driven | Drop shadow layer, edited via Settings Hub. |
| **Custom Image** | `Misc/CustomImageWidget.qml` | Fixed | `200×200` base | Clips to 35 Material shapes; scale replaces custom size. |
| **Sticker** | `Misc/StickerWidget.qml` | Fixed | `200×200` base | Outline glow shader; scale replaces custom size. |

---

## 7. Detailed Phased Execution Roadmap

### Phase 1: Foundation (Config, Wrapper, Grip & Supersampling)
- **1.1 Config Schema (`quickshell/Core/MatusConfig.qml`):**
  - Add `property real scale: 1.0` to every widget object under `backgroundWidgets.*`:
    `clock.cookie.scale`, `clock.pixel.scale`, `clock.stacked.scale`, `atAGlance.scale`, `weather.card.scale`, `weather.pill.scale`, `calendar.scale`, `todo.scale`, `notes.scale`, `timers.scale`, `resources.scale`, `usercard.scale`, `media.scale`, `imageConverter.scale`, `customText.scale`.
  - Add master scale property: `property real globalScale: 1.0` (range 0.5–2.0).
- **1.2 Supersampling Primitive (`quickshell/Components/Visual/MatusSupersampled.qml`):**
  - Implement wrapper item that expands child layout size by `renderScale` and counter-scales by `1 / renderScale` (porting `Supersampled.qml` from `ii-p3drovfx`).
- **1.3 Overhaul `BackgroundWidgetWrapper.qml`:**
  - Remove horizontal width drag handle and `widthResized` sizeMode switching.
  - Implement diagonal corner `ResizeGrip`:
    - Distance-from-center math.
    - 5% quantization steps (`0.05`).
    - Magnetic snap at `1.0` (±0.03 detent).
    - Shift key held: fine 1% step (`0.01`).
    - Double-click: resets scale to `1.0`.
  - Implement floating `resizeReadout` pill badge above widget, counter-scaled with `scale: 1 / root.scale` so text is 1:1 screen pixel crisp.
  - Implement `Mode Button` in the handle cluster for multi-mode widgets, emitting `modeCycleRequested`.
  - Add visual offset compensation (`visualLeftOffset`, `visualTopOffset`) to `clampX`/`clampY`.
  - Bind `root.scale = (widgetConfig.scale ?? 1.0) * MatusConfig.backgroundWidgets.globalScale`.
- **1.4 Verification Gate:**
  - `make qml-lint` clean; test wrapper drag, lock, resize grip, and badge display in isolation.

### Phase 2: Clock Widgets & Background Visualiser
- **2.1 `CookieClock.qml`:**
  - Strip `* Theming.*Multiplier` tokens; fix base size to clean `230×230`.
  - Wrap dial/hands in `MatusSupersampled` to maintain crisp vector edges at 200% scale.
  - Bind scale to `MatusConfig.backgroundWidgets.clock.cookie.scale`.
- **2.2 `PixelClock.qml`:**
  - Remove multiplier formulas from digits and margins.
  - Fix base dimensions: Horizontal `420×150`, Vertical `276×252`.
  - Bind scale to `MatusConfig.backgroundWidgets.clock.pixel.scale`.
- **2.3 `StackedClock.qml`:**
  - Fix typography sizes and ordinal banner dimensions.
  - Bind scale to `MatusConfig.backgroundWidgets.clock.stacked.scale`.
- **2.4 `BackgroundVisualiser.qml`:**
  - Verify full-width bottom alignment remains unimpacted by desktop widget scaling.
- **2.5 Verification Gate:**
  - `make qml-lint`; verify all three clocks scale smoothly from 50% to 200% without dial blur.

### Phase 3: Multi-Mode Styleable Widgets (Weather, Calendar, Todo, Notes, Timers)
- **3.1 `TodoWidget.qml` (Reference Implementation):**
  - Fix design sizes: `1x1` (`132×128`), `1x2` (`276×128`), `2x2` (`276×268`), `2x3` (`420×268`).
  - Strip multiplier soup from internal paddings (replace `Math.round(12 * Theming.spacingMultiplier)` with fixed 12px, etc.).
  - Register `availableModes: ["1x1", "1x2", "2x2", "2x3"]` with the wrapper.
  - Cycle `sizeMode` on `modeCycleRequested`.
  - Bind root scale to `MatusConfig.backgroundWidgets.todo.scale`.
  - Update `MatusDitherBlur` UV coordinates with visual center offset compensation.
- **3.2 `WeatherCard.qml` & `WeatherPill.qml`:**
  - Fix design sizes per mode; strip multiplier soup.
  - Register modes `["1x1", "1x2", "1x3", "2x3"]` on `WeatherCard`.
  - Bind scale to config.
- **3.3 `CalendarWidget.qml`:**
  - Fix design metrics for month matrix, day cells, and hero cards.
  - Register modes `["1x1", "1x2", "2x2", "2x3"]`.
  - Bind scale to config.
- **3.4 `NotesWidget.qml`:**
  - Fix design metrics for list view and note editor.
  - Register modes `["1x1", "1x2", "2x2"]`.
  - Bind scale to config.
- **3.5 `TimersWidget.qml`:**
  - Fix card dimensions (`132×132` per card).
  - Bind scale to config.
- **3.6 Verification Gate:**
  - `make qml-lint`; test mode cycling via button and scale resizing via corner grip for all 5 widgets across Glass, Material, and Blur styles.

### Phase 4: System, Identity & Media Widgets
- **4.1 `ResourcesWidget.qml`:**
  - Fix base card dimensions to standard `132×136`.
  - Support uniform scale in both grouped mode and `freePositioning` individual cards.
  - Bind scale to config.
- **4.2 `UserCardWidget.qml`:**
  - Standardize `1x1`, `1x2`, `2x2`, `2x3` layout sizes.
  - Register modes with wrapper; bind scale to config.
- **4.3 `MediaWidget.qml`:**
  - Standardize `1x1`, `1x2`, `2x2`, `1x3`, `2x3` layout sizes.
  - Fix album art dimensions and wave seek slider; bind scale to config.
- **4.4 `ImageConverterWidget.qml`:**
  - Fix drop-zone dimensions; bind scale to config.
- **4.5 Verification Gate:**
  - `make qml-lint`; verify hardware monitors, media player controls, and user cards scale crisply.

### Phase 5: Freeform Widgets (CustomText, CustomImage, Sticker)
- **5.1 `CustomTextWidget.qml`:**
  - Retain base font size in config; scale uniformly via the wrapper.
- **5.2 `CustomImageWidget.qml` & `StickerWidget.qml`:**
  - Unify with scale system: corner grip adjusts `scale` rather than mutating custom pixel sizes in JSON arrays.
- **5.3 Verification Gate:**
  - `make qml-lint`; verify custom images and stickers scale diagonally without image blur.

### Phase 6: Settings Hub Integration & Polish
- **6.1 Settings Hub Background Widgets Page:**
  - Add a scale slider (`50%` to `200%`, step 5%, default 100%) to each widget's configuration subpage (referencing `WidgetSizeSlider.qml` from `ii-p3drovfx`).
  - Add layout mode selection chips / radio buttons matching the handle button.
  - Add a global scale slider to scale all widgets in unison.
- **6.2 Lint & Performance Audit:**
  - Run `make qml-lint` and `make qml-fmt`.
  - Verify dragging maintains 60/120fps without GPU buffer thrashing or frame drops.

---

## 8. Risks, Gotchas & Mitigations

1. **Wallpaper Blur Misalignment in `blur` Mode:**
   - *Risk:* If `MatusDitherBlur` samples wallpaper using layout coordinates instead of scaled visual coordinates, the blurred wallpaper patch behind the widget will shift out of phase with the desktop wallpaper.
   - *Mitigation:* Compensate UV offset and scale using `visualX = canvasX - visualLeftOffset` and `visualWidth = width * scale` (see §4.4).
2. **GPU Texture Thrashing on Resize Drag:**
   - *Risk:* Re-rasterizing FBOs (`MultiEffect` shadows, `MatusDitherBlur`, Canvas items) on every intermediate frame of a live resize drag will cause massive main-thread frame drops.
   - *Mitigation:* Latch heavy render buffers to `settledScale` (persisted scale); live dragging manipulates only the transient `scale` GPU matrix transform until the mouse is released.
3. **Screen Boundary Clipping with Scale > 1.0:**
   - *Risk:* If clamping only checks `root.x` against `canvas.width - root.width`, widgets scaled to 1.5x or 2.0x will visually overflow outside the screen.
   - *Mitigation:* `clampX` and `clampY` must offset by `visualLeftOffset = width * (1.0 - scale) / 2.0` (see §4.2).
4. **Decoupling Theme Multipliers:**
   - *Risk:* Stripping `Theming.*Multiplier` tokens from widgets means their base size will no longer change when the user adjusts global padding/font multipliers in Settings Hub.
   - *Mitigation:* This is intentional by design — background widgets are fixed desktop canvas components whose size is now explicitly and cleanly governed by the scale percentage slider and corner resize grip.
5. **Lyrics Widget Scaling Exception (FBO Text Blurring):**
   - *Issue:* Scaling `LyricsWidget` via `Item.scale` GPU matrix transforms stretches the offscreen `ShaderEffectSource` FBO texture where glyphs are captured for the karaoke fill shader (`lyrics_fill.frag.qsb`). This causes visible fuzziness and loss of font hinting sharpness at non-1.0 scale values.
   - *Exception Architecture:* `LyricsWidget` is an explicit exception to GPU `scale` transforms. It sets `resizable: false` in `BackgroundWidgetWrapper` and uses native FreeType font sizes (14–32px, default 20px) via `fontSize` and display size presets (Small, Medium, Large) via `size` instead. This ensures glyphs are rasterized directly at 1:1 screen pixel density with 100% crispness.
