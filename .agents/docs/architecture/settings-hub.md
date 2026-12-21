# Settings Hub Architecture (`quickshell/Modules/Hub`)

<!--
Agent Navigation Card:
- Domain: Desktop Settings Hub, Navigation Stack, and Page Registry
- Primary Surface: Regular xdg toplevel window via `MatusFloatingWindow` (Title: `matushell:hub`)
- Primary Code Locations: `quickshell/Modules/Hub/`, `quickshell/Modules/Hub/Pages/`, `quickshell/Modules/Hub/Components/`
- Key Singletons & Types: `HubState`, `HubRegistry`, `HubPages`, `HubChapterView`
- Related Docs: .agents/docs/architecture/unified-shell.md, .agents/docs/architecture/hub-tones.md, .agents/docs/ui/components.md, .agents/docs/ui/design-tokens.md
- Relevant Skills: code-structure, design-standard
-->

## 1. Overview & Window Contract

The **Settings Hub** is Matushell's desktop configuration center. Unlike panels and popouts that live in the unified `matushell:shell` layer surface, the Hub is a standalone **xdg toplevel window** backed by `quickshell/Components/Overlays/MatusFloatingWindow.qml`.

```
┌─────────────────────────────────────────────────────────────────────────────┐
│ MatusFloatingWindow (matushell:hub)                                         │
│                                                                             │
│ [View 1: Home & Search]                                                     │
│ ┌─────────────────────────────────────────────────────────────────────────┐ │
│ │ HubHeader: Greeting, Settings title (click returns Home), Search box, PFP│ │
│ ├─────────────────────────────────────────────────────────────────────────┤ │
│ │ HubBentoGrid (Home view) OR HubSearchResultsView (Search view)          │ │
│ └─────────────────────────────────────────────────────────────────────────┘ │
│                                                                             │
│ [View 2: Chapter View]                                                      │
│ ┌─────────────────────────────────────────────────────────────────────────┐ │
│ │ HubChapterHeader: Back button, Chapter Title, Search, Return to Grid    │ │
│ ├───────────────────────┬─────────────────────────────────────────────────┤ │
│ │ HubChapterSidebar     │ HubChapterContent -> HubPages                   │ │
│ │ • Giant Chapter No.   │ • Chapter Overview (HubStackPage pages[0])       │ │
│ │ • M3 Shape Badge      │ • Active Subpage (HubStackPage pages[1..N])     │ │
│ │ • Description & Action│   - Sibling subpage transitions (horizontal)    │ │
│ │ • Subpage Pills Nav   │   - Overview return / push drilldowns           │ │
│ └───────────────────────┴─────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────────────────────┘
```

### Window Characteristics

| Property | Value | Purpose |
| :--- | :--- | :--- |
| **Window Class / Title** | `matushell:hub` | Matched by Hyprland window rules in `dots/hypr/shell/matus.lua`. |
| **Default Dimensions** | `1240 x 800` px (min: `960 x 640` px) | Room for two-column chapter sidebar + content card layouts. |
| **Floating Mode Tracking** | Hyprland `changefloatingmode` | Captures window address via `openwindow` event to synchronize the float/tile toggle button. |
| **Lifecycle** | Destroy-on-close `Loader` | Instantiated lazily on first open, destroyed (`active = false`) on `closeFinished` to free memory. |

---

## 2. Navigation Architecture (`HubState`, `HubRegistry`)

The Hub separates runtime navigation state (`HubState`) from the unified chapter/route/component/tone registry (`HubRegistry`):

### 2.1 Navigation State (`HubState.qml`)
Tracks the active view mode, chapter slug, and a LIFO stack of subpage route slugs:
- `viewMode`: `Home` (Bento Grid), `Chapter` (Two-Column Chapter View), `Search` (Live Interactive Search), `WallpaperPicker` (Dedicated Picker).
- `currentChapterSlug`: Active Garden Chapter slug (e.g. `"style"`, `"widgets"`, `"bar"`, `"about"`).
- `currentSubPageSlug`: Active subpage route slug inside the chapter (`""` is Overview).
- `routeParam`: Optional trailing parameter extracted from parameterized routes (e.g. `"widgets/category/<name>"`).
- `subPageStack`: Array of open subpage route slugs for deep navigation.
- `openHome()`: Clears search and navigation stack, returning to Bento Grid Home.
- `openRoute(route)`: Resolves and opens any route slug (`"home"`, `"<chapter>"`, `"<chapter>/<subpage>"`, `"widgets/category/<name>"`, or action routes like `"style/wallpaper-picker"`).
- `openSearch(query)`: Enters search mode with live query filtering.
- `openUserAccount()`: Opens `"about/account"`.
- `openSubPage(route)` / `closeSubPage()`: Pushes/pops subpage route slugs within the active chapter.

### 2.2 Unified Registry (`HubRegistry.qml`)
Single source of truth defining the 9 Garden Chapters, their subpages, lazy `Component` factories, route resolution (`resolveRoute`, `componentForRoute`), and tonal palette derivation (`toneFor`, `cardTone`, `deriveTone`):
- `"style"` (**Style & Theming**): Wallpaper Picker (`"style/wallpaper-picker"`), Wallpaper Settings (`"style/wallpaper"`), Colors and Theme (`"style/theme"`), Appearance (`"style/appearance"`).
- `"widgets"` (**Background Widgets**): 20 styleable desktop widgets (`"widgets/<widget>"`) plus parameterized category view (`"widgets/category/<name>"`).
- `"bar"` (**Status Bar**): Bar Look, Widget Grouping, Island, Workspaces, Tray, Clock, Weather, Monitors, etc. (`"bar/<subpage>"`).
- `"dock"` (**Dock & Launcher**): Application Dock, pins, and launcher (`"dock/launcher"`).
- `"lockscreen"` (**Lockscreen**): Background blur, tint, vignette, parallax, and lockscreen widgets.
- `"services"` (**Services**): Night Light, Idle & Sleep, Game Mode, Screen Recording, Notifications, Sound Effects (`"services/<subpage>"`).
- `"devices"` (**System & Devices**): Display & monitors, Network & Wi-Fi, Connected devices, Audio & sound (`"devices/<subpage>"`).
- `"plugins"` (**Plugins**): Shell extensions, custom modules, community plugins (`"plugins/manager"`).
- `"about"` (**About & Updates**): System updates (`"about/updates"`) and User account (`"about/account"`).

**Optional sidebar categories**: A subpage entry may carry a `group: "<name>"` tag (see chapter 03/Status Bar). When any subpage in a chapter is tagged, `HubChapterSidebar` buckets the pills into collapsible category headers (label + `keyboard_arrow_down` chevron rotating 0→-90, height collapse with clip, pills stay instantiated, navigation into a group auto-expands it, collapsed ids reset per chapter switch). Chapters with no tags render one implicit flat group exactly as before — all-or-nothing per chapter.

Subpages are loaded lazily via `HubRegistry.componentForRoute(route)` and only instantiated when navigated into. Switching chapters destroys the previous `HubStackPage` and incubates a new one asynchronously.

---

## 3. Deep Linking API

Other shell components trigger the Hub to open directly into specific subpages via `MatusOverlays.requestOverlay`:

```qml
// Deep link into any Hub route from bar widget, drawer, or shortcut
MatusOverlays.requestOverlay("hub", "openRoute", ["style/wallpaper"])

// Deep link into Wallpaper Picker from bar widget, menu, or shortcut
MatusOverlays.requestOverlay("hub", "toggleWallpaperPicker")

// Deep link into Background Widget Config from canvas settings handle
MatusOverlays.requestOverlay("hub", "toggleWidgetSettings", ["widgets/cookie-clock"])
```

---

## 4. Settings Row Components Integration

Hub pages compose reusable connected settings rows from `quickshell/Components/Rows/`:

| Component | Visual Pattern | Usage |
| :--- | :--- | :--- |
| `MatusToggleRow` | Clickable card with animated switch | Boolean preferences (e.g. Auto-hide bar, blur effects) |
| `MatusSliderRow` | Inline title + M3 slider + reset button | Continuous numeric values (e.g. UI scaling, volume, radii) |
| `MatusStepperRow` | Stepper buttons (`-` / `+`) with label | Discrete integer counts (e.g. CAVA bars, icon sizes) |
| `MatusTextInputRow`| Text input field with reset-to-default | String config (e.g. custom date formats, command lines) |
| `MatusConnectedRow`| Connected button group styling | Grouped segmented option cards |

### 4.1 Search registry contract (`Pages/*/SearchMeta.qml`)

The search index lives in **chapter-colocated singletons** next to the pages they describe (`StyleSearchMeta`, `WidgetsSearchMeta`, `BarSearchMeta`, `DockSearchMeta`, `LockSearchMeta`, `ServicesSearchMeta`, `AboutSearchMeta`), each exposing `entries` — one entry per settings row plus one `nav` entry per page. `HubSearchResultsView` concatenates the chapter singletons and runs the query match itself; there is no central registry file. `scripts/dev/check-search-meta.py` (run by `make qml-lint`) validates the seam: required fields, explicit `iconName` on actuable entries, well-formed `configKey` rooted at a known MatusConfig domain, and no duplicates. Exact `title`/`subtitle`/`iconName`/section headers and the same config paths the pages bind (rows were extracted page-by-page, so a search hit is the same control the page renders). `controlType` maps to the row rendered by `HubSearchResultsView`:

- `toggle` / `stepper` / `slider` — live-bound via the entry's dot `configKey` (path relative to `MatusConfig`).
- `option` — cycles a page picker's values on click (`options` array, or `optionsFrom: "singleRoles"/"pairRoles"` to resolve `Theming` role lists exactly like the pages' `ColorPaletteGrid` models).
- `nav` — deep-link to the page via `route` (e.g. `"style/wallpaper"`, `"about/account"`).

Rows whose page handler does more than a plain config write (service toggles like Game Mode/DND, text inputs, preset appliers, dynamic per-instance editors) must stay `nav` — a search-side write alone would be inert. Never point a `configKey` at a service object; the resolver walks `MatusConfig` only.

---

## 5. Tonal Theming & Chapter Tone Architecture

The Hub employs an expressive, per-chapter tonal identity derived by `HubRegistry.cardTone(slug)` or `HubRegistry.deriveTone(hueType, variant)`. Controls dynamically tint their accents, containers, and indicators to match the active chapter.

### 5.1 Decoupled Architecture & Explicit Cascading

To keep reusable primitives pure and decoupled from the Hub window while cleanly supporting both single-chapter views and multi-chapter views (such as search results or bento grids):

1. **Primitive Controls (`quickshell/Components/Buttons`, `Inputs`, `Sliders`)**:
   - Declare an optional `property var tone: null`.
   - Never query `QsWindow` or any global ambient singleton.
   - When `tone` is null, resolve directly to canonical `Theming` tokens (`Theming.primary`, `Theming.primaryOn`, etc.).
   - **Tonal Resting States**: `MatusSlider`, `MatusStepper`, `MatusConnectedButton`, and `MatusTabStrip` intentionally tint their resting/inactive tracks and buttons with `effTone.bg` / `effTone.on` to carry the chapter's subtle tonal identity, while unfocused text input outlines and unchecked toggle switches remain neutral (`Theming.outline`, `Theming.outlineVariant`, `Theming.surfaceOn`).

2. **Row & Container Primitives (`quickshell/Components/Rows/`)**:
   - `MatusConnectedRect`, `MatusConnectedRow`, `MatusRowLayout`, and `MatusDetailConnectedRow` resolve tone via:
     ```qml
     readonly property var effTone: root.tone ?? QsWindow.window?.currentTone ?? null
     ```
   - Compound rows automatically cascade `tone: root.effTone` down to their embedded controls (`MatusToggleSwitch`, `MatusSlider`, `MatusStepper`, `StyledTextInput`).

3. **Multi-Chapter Views**:
   - Views showing multiple chapters simultaneously (such as `HubSearchResultsView`) pass explicit `tone: HubRegistry.toneFor(chapterSlug)` to their row or card delegates, cleanly overriding the window's ambient `currentTone`.

### 5.2 Hub Surface Elevation Hierarchy

The Hub strictly adheres to a 4-tier positive surface elevation model:
- **`surface` (Tone 6)**: The window background canvas (`Hub.qml` / `MatusFloatingWindow`), scaled by `MatusConfig.appearance.baseTransparency`.
- **`surfaceContainerLow` (Tone 10)**: Lowest containers resting directly on the window/page (`HubPageBase.qml` container frames, mapping to `effTone.frame`).
- **`surfaceContainer` (Tone 12)**: Normal containers, settings rows, and inactive chapter sidebar pills (`MatusConnectedRect`, `MatusConnectedRow`, `HubNavRow`, `HubChapterSidebar.qml` inactive `ChapterNavPill`s, `StyleHome` container cards), mapping to `effTone.row`.
- **`surfaceContainerHigh` (Tone 17)**: Elements nested inside normal containers (`GridTile` swatches, search fields, button backgrounds, illustrators), mapping to `effTone.well`.
- **`surfaceContainerHighest` (Tone 22)**: Elevated chips, draggable items, and floating badges, mapping to `effTone.pill`.
- **`surfaceContainerLowest` (Tone 4)**: **NOT USED**. Eliminated to prevent inverted dark cut-out holes.

### 5.3 Layer Transparency & Tinting Contract

All tinted surface tokens in `HubRegistry.deriveTone()` (`row`, `well`, `frame`) wrap their derived background colors in:
```qml
Theming.withAlpha(surfaceContColor, MatusConfig.appearance.layerTransparency)
```
This ensures user-configured transparency settings apply uniformly across tinted cards and rows without producing opaque tint blowouts.
