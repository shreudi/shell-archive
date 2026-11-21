<!--
Agent Navigation Card:
- Domain: Code Readability & Style Migration (Caelestia-Aligned Best Practices)
- Primary Code Locations: `quickshell/Components/`, `quickshell/Modules/`, `quickshell/Core/`, `quickshell/Services/`
- Key Rules: No file-header essays, no decorative banners (`// --- Public API ---`), `_` prefix for internal state, greppable building-block comments (`// Clear button`)
- Related Docs: .agents/docs/constraints/gotchas.md, .agents/docs/constraints/performance.md
- Relevant Skills: code-convention, check-review, frontend-design, code-structure
-->

# Code Readability Migration Plan (Caelestia-Aligned Standards)

## 1. Overview & Motivation

Earlier AI-driven refactors introduced verbose, noisy conventions across Matushell:
1. Multi-line AI-generated architecture essay blocks at the top of files.
2. Rigid decorative comment banners (`// --- Public API ---`, `// --- Local State ---`, `// --- Layout & Geometry ---`, `// --- Functions ---`).
3. An artificial ban on `_` prefixes that forced boilerplate comments to differentiate public and private properties.
4. Wordy property-by-property comments instead of human, greppable labels on key UI building blocks.

This migration plan outlines the forward checklist for cleaning up existing files to match the clean, readable, human-oriented conventions of the reference shell **Caelestia** (`caelestia-dots/shell`).

---

## 2. Target Rules & Conventions

When migrating any file or directory, apply these four core transformations:

### 2.1 Strip File-Header Essays
- **Rule**: Eliminate multi-line summary paragraphs or architectural treatises at the top of `.qml` files.
- **Standard**:
  - Reusable/shared components: At most **one concise single line** describing purpose and context (e.g. `// General-purpose action button with sizing presets`).
  - Single-use and self-explanatory files: **Zero** top-of-file comments (start directly with `pragma ComponentBehavior: Bound` and `import` statements).

### 2.2 Remove Decorative Section Banners
- **Rule**: Delete all decorative banner comments:
  - Remove `// --- Public API ---`
  - Remove `// --- Local State ---`
  - Remove `// --- Layout & Geometry ---`
  - Remove `// --- Functions ---`
  - Remove `// --- Signals ---`
  - Remove `// --- Child Objects ---`
- **Standard**: Rely on standard Qt declaration ordering and whitespace separators.

### 2.3 Convert Internal State to Underscore (`_`) Prefix
- **Rule**: Distinguish private/internal properties and helper bindings with a leading `_` (e.g. `property bool _updatingFromUser`, `property var _xkbMap`, `readonly property var _: { ... }`).
- **Standard**: Public API stays clean and unprefixed (e.g. `property string text`, `property bool active`). Internal state is instantly recognizable without comment headers.

### 2.4 Add Simple, Greppable Building-Block Comments
- **Rule**: Use simple, short single-line labels placed directly above major UI containers or actionable controls.
- **Examples**:
  ```qml
  // Left column for clock visualiser
  ColumnLayout { ... }

  // Clear button
  MatusIconButton { ... }

  // Search input
  StyledTextInput { ... }
  ```
- **Standard**: No redundant comments describing obvious properties or bindings. Comments exist purely to make scanning and grepping fast.

### 2.5 Ensure Qt Section Ordering
- **Order within each QML object**:
  1. `id`
  2. `property` declarations (public first, then internal `_` properties, then animations)
  3. `signal` declarations
  4. JavaScript `functions`
  5. Object properties (bindings)
  6. Child objects
  7. Inline `component` declarations (at the end)
- Inside `Connections`: signal handler functions (`function onX()`) must precede properties (`target`, `enabled`).

---

## 3. Phased Migration Checklist

Migrate the codebase systematically in isolated, verification-safe batches.

### Phase 1: Shared UI Primitives (`quickshell/Components/`)
- [ ] `quickshell/Components/Buttons/` (`MatusButton.qml`, `MatusIconButton.qml`, `MatusSplitButton.qml`, etc.)
- [ ] `quickshell/Components/Visual/` (`MatusText.qml`, `MatusIcon.qml`, `MatusCircularProgress.qml`, etc.)
- [ ] `quickshell/Components/Rows/` (`MatusRowLayout.qml`, `MatusConnectedRow.qml`, etc.)
- [ ] `quickshell/Components/Sliders/` (`MatusSlider.qml`, `MatusWaveSlider.qml`)
- [ ] `quickshell/Components/Inputs/` (`StyledTextInput.qml`)
- [ ] `quickshell/Components/Overlays/` (`MatusConfirmPopup.qml`, `MatusDetailHost.qml`, etc.)

### Phase 2: Bar & Popouts (`quickshell/Modules/Bar/`)
- [ ] `quickshell/Modules/Bar/BarContent.qml`, `BarGeometry.qml`, `BarState.qml`
- [ ] `quickshell/Modules/Bar/Components/` (`MatusBarChrome.qml`, `MatusBarGroup.qml`, etc.)
- [ ] `quickshell/Modules/Bar/Popout/` host files (`BarPopout.qml`, `BarPopoutBackground.qml`)
- [ ] Popout views:
  - [ ] `Dashboard/` (`Dashboard.qml`, `DashboardContent.qml`, and sub-views: `Home/`, `Clock/`, `Music/`, `Weather/`, `Notes/`, `Notifications/`, `Battery/`)
  - [ ] `ControlCenter/` (`ControlCenter.qml`, `ControlCenterContent.qml`, row details)
  - [ ] `MediaPlayer/` (`MediaPlayer.qml`, `MediaPlayerContent.qml`)
  - [ ] `SystemTray/`, `SystemMonitor/`, `PowerProfile/`, `ActiveWindow/`
- [ ] `quickshell/Modules/Bar/Widgets/` (all bar widget items)

### Phase 3: Drawers (`quickshell/Modules/Drawers/`)
- [ ] `quickshell/Modules/Drawers/DrawersContent.qml`, `DrawerBackground.qml`
- [ ] `quickshell/Modules/Drawers/Dock/` (`Dock.qml`, `DockItem.qml`, etc.)
- [ ] `quickshell/Modules/Drawers/Launcher/` (`Launcher.qml`, `LauncherContent.qml`, `Views/`)

### Phase 4: Desktop Canvas & Wallpaper (`quickshell/Modules/Background/`)
- [ ] `quickshell/Modules/Background/Wallpaper/` (`Wallpaper.qml`, `WallpaperContent.qml`)
- [ ] `quickshell/Modules/Background/BackgroundWidgets/`
  - [ ] Widget hosts & wrappers (`BackgroundWidgetWrapper.qml`)
  - [ ] Clocks (`CookieClock.qml`, `PixelClock.qml`, `SmoothClock.qml`, `StackedClock.qml`)
  - [ ] Misc widgets (`TodoWidget.qml`, `CalendarWidget.qml`, `MediaWidget.qml`, `NotesWidget.qml`, `TimersWidget.qml`, etc.)
  - [ ] `Visualiser/BackgroundVisualiser.qml`

### Phase 5: Overlays & Modals (`quickshell/Modules/`)
- [ ] `quickshell/Modules/Notifications/`
- [ ] `quickshell/Modules/Hub/` (Settings Hub pages and subpages)
- [ ] `quickshell/Modules/AreaPicker/` (ScreenSnip, ScreenRecorder, ColorPicker)
- [ ] `quickshell/Modules/Osd/`
- [ ] `quickshell/Modules/Polkit/`, `Lockscreen/`, `ScreenCorners/`

### Phase 6: Core & Services (`quickshell/Core/` & `quickshell/Services/`)
- [ ] `quickshell/Core/` singletons (`Theming.qml`, `MatusConfig.qml`, `MatusMotion.qml`, `MatusOverlays.qml`, etc.)
- [ ] `quickshell/Services/` singletons (`MatusAudioService.qml`, `MatusNetworkService.qml`, `MatusStartService.qml`, etc.)

---

## 4. Verification & QA per Phase

After each migrated directory batch, verify:
```bash
# 1. Formatting and Qt conventions
make qml-fmt
make qml-lint

# 2. Grep for remaining decorative banners (must return 0 matches in migrated files)
grep -rn "// --- " quickshell/<migrated-path>/

# 3. Check git diff to ensure no logic regressions occurred
git diff quickshell/<migrated-path>/
```
