<!--
Agent Navigation Card:
- Domain: Typography Refinement, Font Weights, Sizing Hierarchy, and Variable Axes Alignment
- Primary Code Locations: `quickshell/Core/Theming.qml`, `quickshell/Components/Visual/MatusText.qml`, `.agents/docs/ui/font-rendering.md`, `.agents/docs/ui/design-tokens.md`
- Key Symbols: `Theming.fontAxes*`, `Theming.fontSize*`, `MatusText.Weight`, `Google Sans Flex`
- Related Docs: .agents/docs/ui/font-rendering.md, .agents/docs/ui/design-tokens.md, .agents/docs/ui/components.md, .agents/docs/plans/styled-text-migration.md
- Relevant Skills: frontend-design, code-structure
-->

# Typography Refinement & Hierarchy Plan

## 1. Overview & Motivation

Following the codebase-wide migration to the unified `MatusText` primitive, this plan defines the next phase of typography refinements for Matushell. It addresses visual balance issues identified during adversarial review and aligns Matushell's weight and sizing hierarchy with best practices from Material 3 Expressive and reference analysis of **`nandoroid-shell`** (`https://github.com/na-ive/nandoroid-shell`).

---

## 2. Key Findings & Problem Statement

### 2.1 Over-Emphasis of Full Bold (`wght: 700`)
- **Issue**: Google Sans Flex variable font axes apply true mathematical weight curves. At small UI sizes (10px–15px: badges, battery readouts, tab headers, alarm cards, note titles), **`wght: 700`** produces thick, heavy glyph stems that feel crowded and visually overpowering.
- **Reference Insight**: `nandoroid-shell` explicitly transitioned away from heavy bolding:
  > *"Globally refine typography by transitioning from `Font.Bold` to `Font.DemiBold` for a cleaner look across all scales."*
- **Solution**: Shift UI titles, card headings, tabs, and component labels to **`DemiBold` (`wght: 550` / `600`)** or **`Medium` (`wght: 500`)**, reserving **`Bold` (`wght: 700`)** strictly for isolated hero metrics.

### 2.2 Baseline Body Weight (`wght: 400` vs `450`)
- **Issue**: An initial default of `wght: 450` ("Book" weight) on all unstyled `MatusText` labels caused standard body copy, descriptions, and list text to render noticeably heavier than intended.
- **Solution**: Standardized `Theming.fontAxesRegular` and `MatusText`'s default to **`wght: 400`**, restoring a crisp, clean baseline for passive text.

### 2.3 Size Hierarchy & Dominance
- **Issue**: Matushell historically had loose size token mapping with `fontSizeSmall` at 15px and `fontSizeNormal` at 16px.
- **Reference Insight**: In `nandoroid-shell`, **`small` (14px base)** is the dominant baseline size across ~45% of all UI labels (buttons, list items, settings rows, calendar days), paired with **`smaller` (12px)** for secondary hints/metadata and **`normal` (16px)** for primary card titles and text inputs.
- **Solution**: Establish clear guidelines on token dominance so single-line UI elements remain compact and hierarchy is visually obvious.

---

## 3. Standardized Weight Ladder

| Semantic Weight | Enum / Token | `wght` Axis | Primary Use Cases |
| :--- | :--- | :--- | :--- |
| **Light** | `MatusText.Weight.Light` / `fontAxesLight` | **300** | De-emphasized numbers, specialized clock faces |
| **Regular** | `MatusText.Weight.Regular` / `fontAxesRegular` | **400** | **Universal Default**: Body descriptions, captions, hints |
| **Medium** | `MatusText.Weight.Medium` / `fontAxesMedium` | **500** | **Interactive Elements**: Settings row labels, button text, subheads, calendar cells, drawer items |
| **DemiBold** | `MatusText.Weight.DemiBold` / `fontAxesDemiBold` | **550** (or 600) | **Titles & Cards**: Card titles, modal headers, active tab indicators, section headers, clock time |
| **Bold** | `MatusText.Weight.Bold` / `fontAxesBold` | **700** | **Hero Metrics**: Isolated large statistics, key performance badges |

---

## 4. Size Token Hierarchy

| Token | Base Size | Multiplier | Role in Layouts |
| :--- | :--- | :--- | :--- |
| `fontSizeSmallest` | `10px` | `× Theming.fontMultiplier` | Badges, counter tags, micro indicators |
| `fontSizeSmaller` | `12px` | `× Theming.fontMultiplier` | Metadata, timestamps, secondary hints, subtitles |
| `fontSizeSmallie` | `13px` | `× Theming.fontMultiplier` | Compact row descriptions |
| `fontSizeSmall` | `14–15px` | `× Theming.fontMultiplier` | **Dominant Base**: Button labels, list items, settings values |
| `fontSizeNormal` | `16px` | `× Theming.fontMultiplier` | Card titles, text input contents, prominent list items |
| `fontSizeLarge` | `17–18px` | `× Theming.fontMultiplier` | Section headers, panel subheadings |
| `fontSizeLarger` | `19–20px` | `× Theming.fontMultiplier` | Sub-hero headers |
| `fontSizeHuge` | `22–24px` | `× Theming.fontMultiplier` | Dialog titles, page headers |
| `fontSizeTitle` | `26px` | `× Theming.fontMultiplier` | OSD indicators, Lockscreen clock |
| `fontSizeDisplay` | `30px+` | `× Theming.fontMultiplier` | Hero statistics, large clock numerals |

---

## 5. Migration & Execution Roadmap

### Phase 1: Audit and Transition `Weight.Bold` Call Sites
- Audit all ~30 occurrences of `weight: MatusText.Weight.Bold` across `quickshell/Modules/`:
  - **quickshell/Modules/Bar/Popout/Dashboard/**: Transition `NoteCard.qml`, `WeatherHero*.qml`, `ClockProgress.qml`, and `AlarmTab.qml` from `Weight.Bold` to `Weight.DemiBold` (titles) or `Weight.Medium` (subheads).
  - **quickshell/Modules/Bar/Widgets/**: Transition `NotificationToggle.qml` badge, `PowerProfileToggle.qml` percentage, and `ClockTools.qml` readout to `Weight.DemiBold`.
  - **quickshell/Modules/Drawers/**: Transition `LauncherContent.qml` shortcut keys to `Weight.DemiBold`.
- Verify that only true hero values retain `Weight.Bold` or explicit hero axes.

### Phase 2: Size Dominance Harmonization
- Standardize all row/button/card body labels onto `Theming.fontSizeSmall` / `Theming.fontSizeSmaller`.
- Ensure headers consistently use `Theming.fontSizeNormal` or `Theming.fontSizeLarge` with `Weight.DemiBold`.

### Phase 3: Verification & Formatting
- Run `make qml-fmt` and `make qml-lint`.
- Visually verify contrast and weight clarity across light and dark themes on high-DPI and standard-DPI screens.
