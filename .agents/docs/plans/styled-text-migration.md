# Global StyledText (`MatusText`) Migration Plan

<!--
Agent Navigation Card:
- Domain: Typography Modernization & Global StyledText (MatusText) Migration
- Status: COMPLETED (all phases landed; MatusText is the standard text primitive — see .agents/docs/ui/components.md §6.0 and .agents/docs/ui/font-rendering.md §6)
- Primary Component: `quickshell/Components/Visual/MatusText.qml` (qs.Components.Visual)
- Primary References: pctrade/end4-pC (`modules/common/widgets/StyledText.qml`, `modules/common/Appearance.qml`)
- Related Docs: .agents/docs/ui/font-rendering.md, .agents/docs/ui/design-tokens.md, .agents/docs/ui/components.md, .agents/docs/constraints/performance.md
- Relevant Skills: frontend-design, refactor-readability, code-structure
-->

## 1. Operating Directives for Implementing Agents

> ⚠️ **CRITICAL: DO NOT BLINDLY EXECUTE THIS PLAN STEP-BY-STEP WITHOUT LOCAL INSPECTION.**
>
> 1. **Inspect Before Editing:** Always read the target file and check its current imports, property bindings, and layout context before applying edits. Code evolves rapidly; do not assume line numbers or properties match historical notes.
> 2. **Cross-Reference Reference Shells:** When in doubt about styling decisions, typography scales, variable axes, or text animation behavior, inspect the local clone of `end4-pC` (`~/.opensrc/repos/github.com/pctrade/end4-pC/main/modules/common/widgets/StyledText.qml` and `Appearance.qml`).
> 3. **The Ponytail Rule:** Keep diffs minimal, clean, and idiomatic. Do not add unrequested wrapper items or speculative properties.
> 4. **Zero Layout Jitter:** Never animate layout `x`/`y` properties directly inside `RowLayout`, `ColumnLayout`, or anchored items. `MatusText` uses `transform: Translate` for safe text transitions.
> 5. **Validation at Every Phase:** Run `make qml-fmt` followed by `make qml-lint` after every batch of changes. Ensure zero convention or formatting violations.

---

## 2. Component Architecture & Standards (`MatusText`)

`MatusText` lives in `quickshell/Components/Visual/MatusText.qml` (imported via `import qs.Components.Visual` or `qs.Components.Visual as Visual`).

### Public API & Defaults

| Property | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `weight` | `enum Weight` | `MatusText.Weight.Regular` | Semantic weight: `Light` (300), `Regular` (400), `Medium` (500), `DemiBold` (550), `Bold` (700). Maps to `font.variableAxes` for Google Sans Flex, or `font.weight` for fixed fonts. |
| `size` | `int` (alias) | `Theming.fontSizeSmall` | Direct alias to `font.pixelSize`. Scales automatically with `Theming.fontMultiplier`. |
| `color` | `color` | `Theming.surfaceOn` | Default on-surface text color. |
| `linkColor` | `color` | `Theming.primary` | Accent color for rich-text links. |
| `axes` | `var` | `null` | Custom OpenType variable axes override (`{ "wght": ..., "wdth": ... }`). |

### Property Mapping Cheat-Sheet

| Legacy / Bare `Text` Pattern | Modern `MatusText` Replacement |
| :--- | :--- |
| `Text { font.family: Theming.fontFamily; ... }` | `MatusText { ... }` (font family is automatic) |
| `font.variableAxes: Theming.fontAxesDemiBold` | `weight: MatusText.Weight.DemiBold` |
| `font.weight: Font.DemiBold` or `Theming.fontWeightDemiBold` | `weight: MatusText.Weight.DemiBold` |
| `font.pixelSize: Theming.fontSizeLarge` | `size: Theming.fontSizeLarge` (or `font.pixelSize: ...`) |
| `color: Theming.surfaceOn` | *Omit* (default is `Theming.surfaceOn`) |
| `color: Theming.surfaceVariantOn` | `color: Theming.surfaceVariantOn` |
| `renderType: Text.NativeRendering` | *Omit* (default is `Text.NativeRendering`) |
| `verticalAlignment: Text.AlignVCenter` | *Omit* (default is `Text.AlignVCenter`) |
| `MatusIcon { ... }` | **KEEP AS `MatusIcon`** (do not replace Material Symbols icons) |
| Special display text (e.g. `Titan One` clock digits) | Keep specialized `Text` or set `font.family: Theming.fontFamilyDisplay` |

---

## 3. Migration Roadmap (Phased Execution)

> **OUTCOME (completed):** ~250 call sites migrated across all phases; 15 intentional bare-`Text` survivors keep-marked (`// matus-text-keep:`) — Titan One display digits (bar Clock, PixelClock, CookieClock), `MatusIcon`, and a whole-group `font:` placeholder in `NoteEditor`. Size policy: call-site sizes map to the nearest `Theming.fontSize*` token within ~12%; display heroes beyond the ladder (36–76px) keep raw `× Theming.fontMultiplier` expressions. The Dashboard popout (`quickshell/Modules/Bar/Popout/Dashboard/`) was scoped into Phase 2 (missing from the original lists).

```
┌─────────────────────────────────────────────────────────────────────────────┐
│ Phase 0: Primitive Hardening (quickshell/Components/Visual/MatusText.qml)  [COMPLETED] │
└──────────────────────────────────────┬──────────────────────────────────────┘
                                       │
                                       ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│ Phase 1: Shared Components Catalog (Buttons, Rows, Inputs, Modals)          │
└──────────────────────────────────────┬──────────────────────────────────────┘
                                       │
                                       ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│ Phase 2: Bar Widgets & Popouts (Control Center, Media, Notifs, Tray)        │
└──────────────────────────────────────┬──────────────────────────────────────┘
                                       │
                                       ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│ Phase 3: Drawers & Launcher (Dock, Search, Calculator, Clipboard)           │
└──────────────────────────────────────┬──────────────────────────────────────┘
                                       │
                                       ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│ Phase 4: Settings Hub (Pages, Subpages, Navigation, Form Rows)              │
└──────────────────────────────────────┬──────────────────────────────────────┘
                                       │
                                       ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│ Phase 5: Overlays & Background Widgets (OSD, Polkit, Lock, Snip, Canvas)    │
└──────────────────────────────────────┬──────────────────────────────────────┘
                                       │
                                       ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│ Phase 6: Verification, Tree Linting & Documentation Update                  │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

### Phase 0: Primitive Hardening & Base Verification `[COMPLETED]`
- [x] Create `quickshell/Components/Visual/MatusText.qml` with variable axes presets, `Translate`-based safe transitions, auto-number detection, and `size` alias.
- [x] Format & lint check (`make qml-fmt && make qml-lint`).

---

### Phase 1: Shared Components Catalog Migration (`quickshell/Components/`)
*Target: Standardize shared UI building blocks so downstream modules inherit `MatusText` automatically.*

1. **`quickshell/Components/Buttons/`**:
   - `MatusButton.qml`: Replace label `Text` with `MatusText`, bind `weight: MatusText.Weight.Medium`, respect button states.
   - `MatusSplitButton.qml`: Migrate main label and flyout labels.
   - `MatusConnectedButton.qml`: Migrate segment text labels.
   - `MatusResetButton.qml`: Inspect any text hints.
2. **`quickshell/Components/Rows/`**:
   - `MatusRowLayout.qml`: Migrate title (`Weight.Medium` / `Weight.Regular`) and subtitle (`color: Theming.surfaceVariantOn`, `size: Theming.fontSizeSmaller`).
   - `MatusConnectedRow.qml`, `MatusToggleRow.qml`, `MatusStepperRow.qml`, `MatusSliderRow.qml`, `MatusTextInputRow.qml`.
3. **`quickshell/Components/Inputs/`**:
   - `StyledTextInput.qml`: Migrate placeholder text and any inline helper labels.
4. **`quickshell/Components/Overlays/`**:
   - `MatusConfirmPopup.qml`: Migrate dialog title (`Weight.DemiBold`, `fontSizeTitle`), message body, and action button labels.
   - `MatusFloatingWindow.qml`: Migrate header title and window subtitle.
   - `MatusCenteredModal.qml`: Migrate header/footer text.
5. **Validation**: Run `make qml-lint` to confirm zero regressions in `quickshell/Components/`.

---

### Phase 2: Bar & Popouts Migration (`quickshell/Modules/Bar/`)
*Target: Unify status bar widgets and complex Control Center popout panels.*

1. **`quickshell/Modules/Bar/Widgets/`**:
   - `Clock.qml`, `Date.qml`: Migrate time/date labels.
   - `Battery.qml`, `Volume.qml`, `Brightness.qml`, `Network.qml`, `Bluetooth.qml`, `Workspaces.qml`, `Weather.qml`, `Cpu.qml`, `Memory.qml`, `Media.qml`, `Tray.qml`.
2. **`quickshell/Modules/Bar/Popout/ControlCenter/`**:
   - `ControlCenterContent.qml`, `ControlRow.qml`, `ControlSliderRow.qml`.
   - Sub-details: `NetworkDetail.qml`, `BluetoothDetail.qml`, `AudioDetail.qml`, `DisplayDetail.qml`, `NightLightDetail.qml`, `BatteryDetail.qml`.
3. **`quickshell/Modules/Bar/Popout/MediaPlayer/`**:
   - Track title, artist, album, duration timestamps, and synced lyrics view (`LyricsView.qml`).
4. **`quickshell/Modules/Bar/Popout/Notifications/`**:
   - Notification toast headers, body text, app names, action buttons, panel history cards.
5. **`quickshell/Modules/Bar/Popout/SystemMonitor/` & `PowerProfile/` & `SystemTray/`**:
   - Ring metric labels, CPU/GPU card titles, process table text, governor items.
6. **`quickshell/Modules/Bar/Modal/PowerMenu.qml`**:
   - Power menu item titles, countdown prompt, confirm hold label.
7. **Validation**: Run `make qml-lint`.

---

### Phase 3: Drawers & Launcher Migration (`quickshell/Modules/Drawers/`)
*Target: Migrate application search, app pins, and launcher sub-views.*

1. **`quickshell/Modules/Drawers/Widgets/Dock/`**:
   - App tooltip labels, dock badges, window title preview chips.
2. **`quickshell/Modules/Drawers/Widgets/Launcher/`**:
   - `LauncherList.qml`: Result title, description, category chips.
   - Views: `AppView.qml`, `CalculatorView.qml` (expression + result texts), `ClipboardView.qml` (clip snippets, metadata), `EmojisView.qml`.
3. **Validation**: Run `make qml-lint`.

---

### Phase 4: Settings Hub Migration (`quickshell/Modules/Hub/`)
*Target: Standardize all configuration pages and navigation menus.*

1. **`quickshell/Modules/Hub/quickshell/Components/`**:
   - Hub sidebar navigation items, search bar, header breadcrumbs, category section titles.
2. **`quickshell/Modules/Hub/Pages/`**:
   - `Appearance/`: Scheme pickers, scale sliders, font toggles.
   - `Audio/`, `Bar/`, `Bluetooth/`, `Drawers/`, `Keybinds/`, `Network/`, `System/`, `Wallpaper/`, etc.
3. **Validation**: Run `make qml-lint`.

---

### Phase 5: Overlays & Background Widgets Migration
*Target: Complete remaining shell overlays and desktop canvas widgets.*

1. **`quickshell/Modules/Osd/`**:
   - `OsdText.qml`, `OsdProgress.qml` (level percentages, device names).
2. **`quickshell/Modules/Polkit/`**:
   - Authentication dialog title, password prompt label, error message.
3. **`quickshell/Modules/Lockscreen/`**:
   - Clock time/date, auth prompt, user name, battery status.
4. **`quickshell/Modules/AreaPicker/`**:
   - Screen Snipper & Screen Recorder mode chips, dimension overlays, thumbnail hints.
5. **`quickshell/Modules/Background/BackgroundWidgets/`**:
   - Clocks (analog/digital widgets), weather badges, system metric tiles.
6. **Validation**: Run `make qml-lint`.

---

### Phase 6: Verification, Convention Audit & Documentation Update

1. **Search for Orphaned `Text` Elements**:
   - Grep the codebase for remaining bare `Text {` declarations:
     ```bash
     rg "Text \{" quickshell/Modules/ quickshell/Components/
     ```
   - Verify every remaining bare `Text` is intentional (e.g. `Titan One` single-weight display fonts, distance-field scaling text with `Text.QtRendering`, or internal low-level items).
2. **Full Formatting & Convention Gate**:
   - Run `make qml-fmt` to format the entire tree.
   - Run `make qml-lint` and ensure all 310+ files pass with 0 errors.
3. **Documentation Sync**:
   - Update `.agents/docs/ui/components.md` to document `MatusText` as the standard text primitive alongside `MatusIcon`.
   - Update `.agents/docs/ui/font-rendering.md` with `MatusText` guidelines.

---

## 4. Troubleshooting & Agent FAQs

- **Q: What if a component uses a dynamic scale or rotate animation?**
  - **A:** Do NOT use `NativeRendering`. Set `renderType: Text.QtRendering` on `MatusText` so Qt's distance-field vector renderer handles the dynamic scale without rasterization blur. Never attach `layer.enabled` to scaling text.
- **Q: What if a component needs `TitanOne` or `Google Sans Code`?**
  - **A:** For `Google Sans Code` or `JetBrainsMono`, set `font.family: Theming.fontFamilyMono` (or `fontFamilyNerd`). `MatusText` will automatically switch from `fontAxes` to integer `Theming.fontWeight*` enums. For `Titan One`, set `font.family: Theming.fontFamilyDisplay`.
- **Q: What if `import qs.Components.Visual` creates a name clash?**
  - **A:** Use import aliases: `import qs.Components.Visual as Visual` and instantiate `Visual.MatusText { ... }`.

---

> **See Also**: For future weight softening (`DemiBold` over `Bold`) and sizing ladder alignment inspired by `nandoroid-shell`, see [`.agents/docs/plans/typography-refinement.md`](typography-refinement.md).

