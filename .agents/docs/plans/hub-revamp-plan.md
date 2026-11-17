<!--
Agent Navigation Card:
- Domain: Settings Hub Redesign — Garden Chapters, Bento Grid, 2-Column Hero Subpages & Interactive Search Engine
- Primary Code Locations: quickshell/Modules/Hub/, quickshell/Modules/Hub/Components/, quickshell/Modules/Hub/Pages/, quickshell/Core/MatusConfig.qml
- Key Symbols: Hub, HubState, HubChapters, HubSearchRegistry, HubHeader, HubBentoGrid, HubBentoTile, HubChapterView, HubChapterSidebar, HubChapterContent, HubSearchResultsView, HubRecentFooter
- Related Docs: ../architecture/settings-hub.md, ../constraints/performance.md, ../constraints/gotchas.md, ../ui/design-tokens.md, ../ui/components.md, ../ui/colours-hierarchy.md
- Relevant Skills: code-structure, frontend-design, refactor-readability, code-review
-->

# Settings Hub Redesign: Garden Chapters, Bento Grid & Search Engine Plan

> **Status: Ready for Implementation**  
> **Goal:** Transform Matushell's Settings Hub ([Hub.qml](../../quickshell/Modules/Hub/Hub.qml)) from a traditional 12-tab vertical sidebar window into a faithful, high-fidelity port of **KiiteShell's "Garden Chapters" Settings System** as documented in the visual reference screenshots. The redesign introduces a dynamic **Home Bento Grid** (4-column × 3-row asymmetric layout of 6 consolidated chapters with live status subtitles, theme palette dots, and wallpaper preview), a **Two-Column Chapter View** (hero sidebar with giant number, M3 shape badge, description, action button, and subpage pill navigation; right content area with connected setting rows), and an **Instant Interactive Search Engine** (live query filtering grouped by chapter with direct in-result control manipulation). Existing Matushell component primitives MUST be reused without modifying their internals.

---

## 0. Pre-Flight & Agent Instructions (Mandatory Before Any Phase)

> **STOP. Read this section before executing any phase. The codebase and reference assets are the single source of truth.**

1. **Mandatory Skills to Load:**
   * `.agents/skills/code-structure/SKILL.md`: Sits under `quickshell/Modules/Hub/`. Enforce domain boundaries and separation of concerns.
   * `.agents/skills/frontend-design/SKILL.md`: Enforce M3 Expressive tokens, surface color tiers, variable font weights, and multipliers (`Theming.paddingMultiplier`, `Theming.radiusMultiplier`, etc.).
   * `.agents/skills/refactor-readability/SKILL.md`: **Authoritative** style rules: NO `_` prefixes anywhere, explicit section headers (`// --- Public API ---`, `// --- Local State ---`, `// --- Child Objects ---`), no duplicated layout dimensions.
   * `.agents/skills/code-review/SKILL.md`: Verify 8ms budget, Qt Scene Graph rules, and FBO shadow trapping.
2. **Mandatory Constraint Docs:**
   * `.agents/docs/constraints/performance.md`: 8ms single-thread QML frame budget; never use `layer.enabled: true` on resizing items or static containers; use `Quickshell.Widgets.ClippingRectangle` or `MatusMaskedImage` for single-FBO rounded clipping instead of `MultiEffect` mask pairs.
   * `.agents/docs/constraints/gotchas.md`: §12 workspace focus preservation before unmap (handled by `MatusFloatingWindow`); §25 ClippingRectangle reallocations.
3. **Reference Sources (Examine Before Coding):**
   * **Visual Reference Screenshots** in `/home/marv/Downloads/settings-reference/`:
     * `1-home.jpg` (Home View: greeting, pill search, 4×3 asymmetric bento grid of 6 chapters, recent changes undo bar).
     * `2-openedpage.jpg` (Chapter View: Look & feel → Fonts; top nav `←`, left hero sidebar with number `01`, `Flower` shape badge, title, desc, action button, subpage pills; right content area with connected setting rows).
     * `3-anotheopenedpage.jpg` (Chapter View: Desktop → Overview; filter chips, segmented buttons `MatusConnectedButton`, switches, steppers `- 56 +`).
     * `4-searchresults.jpg` (Search View: live search query, results grouped by chapter with result counts, direct control interaction inside results).
   * **KiiteShell Source Reference** in `/home/marv/Projects/Personal/KiiteShell/crates/kiiteshell-app/src/surfaces/settings/`:
     * `chapters.rs` (Chapter models, tones, actions, subpages)
     * `pages.rs` (Declarative item tree, conditions, options)
     * `rows.rs` (Flattening, search haystack, connected row corner math: 22px outer, 5px inner, 3px gap)
     * `view.rs` (Bento grid 4×3 math, hero sidebar, search results view)
4. **Tool & Build Discipline:**
   * Run `make qml-lint` after every phase.
   * Run `make qml-fmt` to format code (never invoke system `qmlformat` directly).

---

## 1. Locked Architectural Decisions

### 1.1 Consolidation into 6 Garden Chapters
Matushell's current 12 tabs in `PageRegistry.qml` are consolidated into **6 Garden Chapters**, exactly mirroring KiiteShell's taxonomy:

| Chapter | Matushell Domains & Existing Subpages | Shape Badge | Tonal Palette | Primary Action |
| :--- | :--- | :--- | :--- | :--- |
| **01 Look & feel** | Style, Theming, Wallpapers, Colors, Fonts, Display, Night Light | `MaterialShape.Shape.Flower` | Primary Tone (Terracotta / Coral) | "Change wallpaper" (opens WallpaperPicker) |
| **02 Desktop** | Background Widgets, Canvas Layout, Visualiser, Desktop Icons | `MaterialShape.Shape.Cookie12Sided` | Tertiary Tone (Olive / Mustard) | "Open edit mode" (toggles desktop edit) |
| **03 Bar & dock** | Status Bar, Dynamic Island, Dock, Launcher, Workspaces, Tray, Sidebars | `MaterialShape.Shape.Clover4Leaf` | Secondary Tone (Dusty Mauve) | "Configure bar" (opens bar settings) |
| **04 Services** | Weather, AI, Network, Discord RPC, Webhooks, Translation | `MaterialShape.Shape.Sunny` | Fixed Hue (Blue / Purple) | "System services" (opens ServicesHome) |
| **05 Sound** | Audio Sinks, Volume Safety, Media Players, System Sounds, OSD | `MaterialShape.Shape.SoftBurst` | Fixed Hue (Forest Green) | "Open mixer" (executes pavucontrol) |
| **06 System** | Lockscreen, Time, Battery, Power, Notifications, Idle, About, User | `MaterialShape.Shape.Cookie6Sided` | Neutral Tone (Charcoal / Slate) | "About Matushell" (opens User/About view) |

### 1.2 Zero Component Modification Rule
All existing primitives in `quickshell/Components/` MUST be reused as-is:
* `MaterialShapeIcon.qml`: Chapter badges (`Flower`, `Cookie12Sided`, `Clover4Leaf`, `Sunny`, `SoftBurst`, `Cookie6Sided`) and row icons (`Cookie9Sided`).
* `MatusConnectedButton.qml`: Segmented options (`Cookie / Digital / Pixel`, `Freeform / Tiles`).
* `MatusConnectedRow.qml`, `MatusToggleRow.qml`, `MatusStepperRow.qml`, `MatusSliderRow.qml`, `MatusTextInputRow.qml`, `HubNavRow.qml`: Setting rows.
* `MatusFloatingWindow.qml`: Standalone xdg toplevel window backing the Hub (`title: "matushell:hub"`).
* `MatusWallVisual.qml`: Live wallpaper preview thumbnail for Chapter 01 tile.
* `MatusText.qml` & `MatusIcon.qml`: Standard typography and icon rendering.

### 1.3 Three-State Navigation Model
The Hub operates across three exclusive view modes managed by `HubState.qml`:
1. `ViewMode.Home`: Header + 4×3 Bento Grid + Recently Changed Footer.
2. `ViewMode.Chapter`: Top Nav Bar (`←`, search, home) + Two-Column Layout (Left Chapter Hero Sidebar + Right Content Area).
3. `ViewMode.Search`: Header + Instant Grouped Search Results with live interactive controls.

---

## 2. Phase-by-Phase Execution Plan

```mermaid
flowchart TD
    P0["Phase 0: Shared Data Model & State Machine"] --> P1["Phase 1: Search Engine Registry"]
    P0 --> P2["Phase 2: Header & Footer Chrome"]
    P0 --> P3["Phase 3: Bento Grid & Tiles"]
    P0 --> P4["Phase 4: Two-Column Chapter View"]
    P1 --> P5["Phase 5: Search Results View"]
    P2 --> P6["Phase 6: Integration in Hub.qml"]
    P3 --> P6
    P4 --> P6
    P5 --> P6
    P6 --> P7["Phase 7: Deep Linking & Validation"]
```

---

### Phase 0: Shared Data Model, State Machine & Tonal Palette
**Goal:** Establish the central chapter definitions, tonal color derivation, and navigation state machine.

* **File to Create:** `quickshell/Modules/Hub/HubChapters.qml` (Singleton)
  * Define `chapters` list containing 6 objects:
    * `number` (`"01"`..`"06"`), `name`, `desc`, `iconName`, `shape`, `hueType` (`"primary"`, `"secondary"`, `"tertiary"`, `"fixedBlue"`, `"fixedGreen"`, `"neutral"`), `action` (`{ icon, text, target }`), `subpages` (`[{ title, iconName, pageCompId }]`).
  * `function toneFor(hueType)`:
    * Computes `{ cont, on, acc, accOn, row, well }` using `Theming.*` tokens and alpha blends:
      * `primary`: `cont: Theming.primaryContainer`, `on: Theming.primaryContainerOn`, `acc: Theming.primary`, `accOn: Theming.primaryOn`, `row: Theming.withAlpha(Theming.primaryContainer, 0.45)`, `well: Theming.withAlpha(Theming.primaryContainer, 0.25)`.
      * `secondary`: `cont: Theming.secondaryContainer`, `on: Theming.secondaryContainerOn`, `acc: Theming.secondary`, `accOn: Theming.secondaryOn`, `row: Theming.withAlpha(Theming.secondaryContainer, 0.45)`, `well: Theming.withAlpha(Theming.secondaryContainer, 0.25)`.
      * `tertiary`: `cont: Theming.tertiaryContainer`, `on: Theming.tertiaryContainerOn`, `acc: Theming.tertiary`, `accOn: Theming.tertiaryOn`, `row: Theming.withAlpha(Theming.tertiaryContainer, 0.45)`, `well: Theming.withAlpha(Theming.tertiaryContainer, 0.25)`.
      * `fixedBlue` & `fixedGreen`: Custom tonal calculations matching M3 tones (tone 30 for dark container, tone 80 for dark accent, tone 90 for dark on-container).
      * `neutral`: `cont: Theming.surfaceContainerHigh`, `on: Theming.surfaceOn`, `acc: Theming.secondary`, `accOn: Theming.secondaryOn`, `row: Theming.surfaceContainer`, `well: Theming.surfaceContainerLowest`.
  * `function statusText(chapterIdx)`:
    * Returns dynamic status summaries based on live shell state (e.g. `Dark · Auto palette · from wallpaper`, `10 widgets · no visualizer`, `Volume protection off · limit 99%`).

* **File to Refactor:** `quickshell/Modules/Hub/HubState.qml`
  * Add `enum ViewMode { Home, Chapter, Search }`.
  * Properties:
    * `property int viewMode: HubState.ViewMode.Home`
    * `property int currentChapterIdx: 0`
    * `property int currentSubPageIdx: -1` (`-1` = Chapter Overview)
    * `property string searchQuery: ""`
    * `property var recentChanges: []` (stores `{ id, label, key, previousValue }` for undo)
  * Functions:
    * `openHome()`: Sets `viewMode = Home`, clears `searchQuery`.
    * `openChapter(chapterIdx, subPageIdx = -1)`: Sets `currentChapterIdx`, `currentSubPageIdx`, sets `viewMode = Chapter`.
    * `openSearch(query = "")`: Sets `viewMode = Search`, updates `searchQuery`.
    * `recordChange(key, label, previousValue)`: Appends an undoable change entry.
    * `undoChange(changeId)`: Reverts config key and removes entry from `recentChanges`.
    * Backward-compatible deep-linking functions: `openSubPage()`, `closeSubPage()`, `queueSubPage()`, `resetSubPages()`.

---

### Phase 1: Search Engine Registry & Indexing
**Goal:** Provide full in-memory search capability matching KiiteShell's `rows::haystack()` and instant search results.

* **File to Create:** `quickshell/Modules/Hub/HubSearchRegistry.qml` (Singleton)
  * Declarative catalog of all settings across the 6 chapters:
    ```js
    readonly property list<var> catalog: [
        {
            chapterIdx: 1, // Desktop
            subPageIdx: 0, // Overview
            section: "PARALLAX",
            title: "Vertical parallax",
            subtitle: "Scroll wallpaper vertically on workspace switch",
            keywords: "parallax desktop wallpaper movement vertical",
            controlType: "toggle", // "toggle", "stepper", "slider", "nav", "select"
            configKey: "wallpaper.parallax.vertical"
        },
        {
            chapterIdx: 1,
            subPageIdx: 0,
            section: "PARALLAX",
            title: "Preferred wallpaper zoom (%)",
            subtitle: "Zoom factor for parallax effect",
            keywords: "parallax zoom percentage wallpaper",
            controlType: "stepper",
            configKey: "wallpaper.parallax.zoom",
            from: 100, to: 200, step: 1
        },
        // ... Complete catalog covering all 6 chapters
    ]
    ```
  * Search functions:
    * `function search(query)`: Lowercases and splits search terms; filters items where `title`, `subtitle`, `keywords`, `section`, or `configKey` contains the term.
    * `function matchCount(chapterIdx, query)`: Returns number of matching rows in `chapterIdx`.
    * Exposes total searchable count: `readonly property int totalSettingsCount: catalog.length`.

---

### Phase 2: Header & Footer Chrome Components
**Goal:** Build the top header and bottom undo footer matching `1-home.jpg`.

* **File to Create:** `quickshell/Modules/Hub/Components/HubHeader.qml`
  * Layout: RowLayout, height `80 * Theming.spacingMultiplier`, spacing `24 * Theming.spacingMultiplier`.
  * **Left Title Group**:
    * Greeting text: "Good morning" (5..11), "Good afternoon" (12..17), "Good evening" (18..4). Font size 15px, `Theming.surfaceVariantOn`.
    * Display title: "Settings" using `MatusText`, font size 48px, bold, `Theming.surfaceOn`.
  * **Center Search Pill**:
    * Full pill container: `height: 56`, `radius: 28`, color `Theming.surfaceContainerHigh`.
    * Leading `MatusIcon` "search" in `Theming.surfaceVariantOn`.
    * TextInput field with placeholder `Search ${HubSearchRegistry.totalSettingsCount} settings`.
    * Trailing clear button `✕` (`MatusIconButton` "close") visible when text is not empty.
    * Text edits bind directly to `HubState.searchQuery` and switch `HubState.viewMode = Search`.
  * **Right Avatar Badge**:
    * 56×56 container.
    * Background `MaterialShape` (`Cookie9Sided`, color `Theming.surfaceContainerHigh`).
    * User profile picture or monogram initial (`MatusText`).
    * Clickable: opens Chapter 06 (System) → User Account.

* **File to Create:** `quickshell/Modules/Hub/Components/HubRecentFooter.qml`
  * Strip at the bottom of the Home view (`height: 36`).
  * Left: Label "Recently changed" in `Theming.surfaceVariantOn`.
  * When empty: "Nothing yet, what you change shows up here to undo" (`opacity: 0.6`).
  * When populated: Repeater of recent changes (up to 3 items) as pill buttons with undo icon and setting label. Clicking calls `HubState.undoChange()`.

---

### Phase 3: Bento Grid & Chapter Tiles
**Goal:** Implement the 4-column × 3-row asymmetric bento grid from `1-home.jpg`.

* **File to Create:** `quickshell/Modules/Hub/Components/HubBentoTile.qml`
  * Properties:
    * `required property int chapterIdx`
    * `property bool isBig: false` (true for Chapter 01)
    * `property real colSpan: 1`
    * `property real rowSpan: 1`
  * Visuals:
    * Background: Chapter container `tone.cont`.
    * Rounded corners with hover morphing: resting `32 * Theming.radiusMultiplier`, hovering morphs to `48 * Theming.radiusMultiplier` with `MatusAnim.FastSpatial`.
    * Top row:
      * Left: `MaterialShapeIcon` with chapter shape and symbol (`iconName`), colored with `tone.acc` and `tone.accOn`.
      * Right: Chapter number string (`"01"`, `"02"`, etc.) in `tone.on` with 0.7 opacity.
    * Middle decor (for Big tile / Chapter 01):
      * 4 theme color circles (`Primary`, `Tertiary`, `Secondary`, `Accent`) overlapping with 3px container border.
      * Live wallpaper preview thumbnail in bottom-right corner using `MatusWallVisual` with rounded corners.
    * Bottom content:
      * Chapter name in `tone.on` (size: big ? 28px : 20px, semi-bold).
      * Status subtitle string (`HubChapters.statusText(chapterIdx)`) truncated, opacity 0.8.
  * Interaction:
    * Clicking calls `HubState.openChapter(chapterIdx)`.

* **File to Create:** `quickshell/Modules/Hub/Components/HubBentoGrid.qml`
  * Grid coordinate math for 4 columns × 3 rows with 12px gap:
    * Col width = `(availableWidth - 3 * gap) / 4`
    * Row height = `(availableHeight - 2 * gap) / 3`
  * Tile arrangement:
    * Top Row:
      * Tile 01 (Look & feel): `w = 2 * col + gap`, `h = 2 * row + gap`
      * Tile 02 (Desktop): `w = col`, `h = 2 * row + gap`
      * Column of Tile 03 (Bar & dock, `h = row`) and Tile 04 (Services, `h = row`)
    * Bottom Row:
      * Tile 05 (Sound): `w = 2 * col + gap`, `h = row`
      * Tile 06 (System): `w = 2 * col + gap`, `h = row`
  * Smooth entrance fade/slide animations.

---

### Phase 4: Two-Column Chapter View (Hero + Subpages & Content Host)
**Goal:** Implement the opened chapter layout seen in `2-openedpage.jpg` and `3-anotheopenedpage.jpg`.

* **File to Create:** `quickshell/Modules/Hub/Components/HubChapterHeader.qml`
  * Height 88px, titlebar drag area.
  * Left: Circular back button `←` (`MatusIconButton` with `arrow_back`, size 56×56, `radius: 28`) calling `HubState.openHome()`.
  * Spacer.
  * Right action buttons:
    * Search button (`search`, size 56×56, `radius: 18`) calling `HubState.openSearch()`.
    * Grid button (`grid_view`, size 56×56, `radius: 18`) calling `HubState.openHome()`.

* **File to Create:** `quickshell/Modules/Hub/Components/HubChapterSidebar.qml`
  * Width 300px (compact 250px on smaller screens).
  * Top: Giant chapter number (`124px` font size, extra bold, in `tone.acc`) paired with large `MaterialShapeIcon` badge (`44px` icon, `30px` padding).
  * Title: Chapter name in `tone.on`, font size 36px, bold.
  * Description: Multi-line chapter description in `tone.on`, opacity 0.85.
  * Action button: Pill button `MatusButton` in `tone.acc` with `tone.accOn` text (e.g. "Change wallpaper", "Open edit mode").
  * Spacer.
  * "In this chapter" section label.
  * Subpages list (Flickable column):
    * "Overview" pill button (`subPageIdx = -1`).
    * Repeater of subpages in chapter (`HubChapters.chapters[chapterIdx].subpages`).
    * Pill styling: `height: 42`, `radius: 21`. When active: background `tone.acc`, text/icon `tone.accOn`. When inactive: background `tone.row`, text/icon `tone.on`.

* **File to Create:** `quickshell/Modules/Hub/Components/HubChapterContent.qml`
  * Right-hand scrollable area with `MatusScrollBar`.
  * Title of active subpage (or Overview title).
  * Content resolution:
    * When `currentSubPageIdx == -1` (Overview): renders chapter's top settings sections with section headers and connected card groups (`MatusConnectedRow`, `MatusToggleRow`, `MatusStepperRow`, `MatusSliderRow`, `MatusConnectedButton`).
    * When inside a dedicated subpage (e.g. Wallpaper Picker, At A Glance, Clock settings, etc.): loads the corresponding existing subpage component from `PageCompRegistry` or page directory.

---

### Phase 5: Search Results View
**Goal:** Implement the instant, grouped search results view from `4-searchresults.jpg`.

* **File to Create:** `quickshell/Modules/Hub/Components/HubSearchResultsView.qml`
  * Scrollable view populated by `HubSearchRegistry.search(HubState.searchQuery)`.
  * For each matching chapter:
    * Container card styled with chapter's `tone.cont`, rounded 32px, 18px padding.
    * **Chapter Card Header**:
      * Shape icon badge (`MaterialShapeIcon` in `tone.acc` / `tone.accOn`).
      * Chapter title in `tone.on`, font size 20px, semi-bold.
      * Result count label: e.g. `6 results →`.
      * Clicking header calls `HubState.openChapter(chapterIdx)`.
    * **Matching Sections & Rows**:
      * Section headers in uppercase accent text (e.g. `PARALLAX`).
      * Connected row list (`corners(i, n)` applied: first item 22px top / 5px bottom, middle 5px, last 5px top / 22px bottom).
      * Controls based on `controlType`:
        * `"toggle"`: `MatusToggleRow` bound directly to config.
        * `"stepper"`: `MatusStepperRow` with `- val +` bound to config.
        * `"slider"`: `MatusSliderRow` bound to config.
        * `"nav"`: `HubNavRow` with chevron that navigates to the setting's subpage.
  * **Empty State**:
    * If no results match: "Nothing matches '[query]'." centered with subtle styling.

---

### Phase 6: Root Window Integration in `Hub.qml`
**Goal:** Integrate the entire redesign into `Hub.qml` while preserving window rules, Hyprland float sync, and deep linking contracts.

* **File to Refactor:** `quickshell/Modules/Hub/Hub.qml`
  * Backed by `MatusFloatingWindow` (`title: "matushell:hub"`, `implicitWidth: 1240`, `implicitHeight: 800`).
  * Instantiates `HubState` and `HubChapters`.
  * Retains Hyprland `changefloatingmode` connection.
  * Retains deep link entry points:
    * `toggleWallpaperPicker()`: switches to Chapter 01 (Look & feel), subpage 3 (Wallpaper picker).
    * `toggleWidgetSettings(subPageIdx)`: switches to Chapter 02 (Desktop), subpage.
  * View switcher container with smooth fade transition between:
    * `HubState.ViewMode.Home`: `HubHeader` + `HubBentoGrid` + `HubRecentFooter`.
    * `HubState.ViewMode.Chapter`: `HubChapterHeader` + 2-column layout (`HubChapterSidebar` + `HubChapterContent`).
    * `HubState.ViewMode.Search`: `HubHeader` + `HubSearchResultsView`.

---

### Phase 7: Validation, Performance Audit & Polish
**Goal:** Verify strict adherence to Matushell performance and UI guidelines.

1. **Performance & Scene Graph Rules**:
   * Verify no `layer.enabled` on resizing items or solid backgrounds.
   * Single-FBO clipping using `Quickshell.Widgets.ClippingRectangle` or `MatusMaskedImage`.
   * Verify frame times stay strictly under the **8ms budget** during search typing and view transitions.
2. **Visual Fidelity Verification**:
   * Side-by-side comparison with `1-home.jpg`, `2-openedpage.jpg`, `3-anotheopenedpage.jpg`, and `4-searchresults.jpg`.
   * Confirm token multipliers (`Theming.paddingMultiplier`, `Theming.radiusMultiplier`, etc.) are applied correctly.
   * Confirm all text uses `MatusText` and icons use `MatusIcon`.
3. **Functionality Testing**:
   * Test navigation: Home → Chapter → Subpage → Back → Search → Direct Control edit → Home.
   * Test deep links: verify wallpaper picker and widget settings open properly from bar widgets and desktop canvas.
   * Test search: search by key name, keyword, section, title; verify live controls persist changes to `config.json`.
   * Test undo strip in footer.
   * Run `make qml-lint` to ensure 0 lint errors.

---

## 3. Testing & Verification Matrix

| Check / Test | Command / Method | Acceptance Criteria |
| :--- | :--- | :--- |
| **QML Syntax & Scoping** | `make qml-lint` | 0 errors, 0 warnings. |
| **Formatting** | `make qml-fmt` | Clean git diff formatting. |
| **Frame Budget (8ms)** | `matus metrics` | Frame times remain < 8ms during bento hover morphing and search typing. |
| **Home Bento Sizing** | Visual inspection | 4×3 grid fills window smoothly with 12px gap, 32px/48px corner morph. |
| **Chapter Navigation** | Interactive test | Click chapter → opens 2-column view; click `←` → returns Home. |
| **Search Engine** | Interactive test | Typing immediately shows matching chapter cards; toggle switches flip config live. |
| **Deep Linking** | `MatusOverlays.toggleWallpaperPicker()` | Hub opens directly to Chapter 01 WallpaperPicker subpage. |
| **Float/Tile Tracking** | Hyprland keybind | Window float/tile toggle updates state without desync. |
