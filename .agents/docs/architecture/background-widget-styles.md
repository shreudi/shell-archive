# Background Widget Style State Machine (Glass / Material / Blur)

<!--
Agent Navigation Card:
- Domain: Multi-style desktop widget pattern — one shared content tree driven by a per-style token state machine
- Primary Code Locations: `quickshell/Modules/Background/BackgroundWidgets/Misc/TodoWidget.qml` (reference implementation)
- Key Symbols: `TodoWidget` style flags (`isGlass`/`isMaterial`/`isBlur`), style token block (`onSurface`, `cardBorderWidth`, `cardFill*`, `wash*`), backdrop components (`glassBackdrop`/`materialBackdrop`/`blurBackdrop`)
- Related Docs: .agents/docs/architecture/background-widgets.md, .agents/docs/ui/design-tokens.md, .agents/docs/ui/colours-hierarchy.md, .agents/docs/constraints/performance.md
- Relevant Skills: frontend-design, code-convention, code-review
-->

## 1. The Pattern

Every styleable background widget reads a user style from config:

```qml
property string style: MatusConfig.backgroundWidgets.<widget>.style || "material"
```

The naive implementation triplicates everything: one container + one content tree per style per size mode (3 styles × 4 sizes = 12 near-identical views, 3 copies of every chip/delegate/row), differing only in color literals and font weights. Every visual tweak must then be hand-synced across three copies, and copies silently drift (different alphas, different weights for the same role).

**The rule: never multiply content by styles.** A styleable widget is structured as:

```
┌────────────────────────────────────────────────┐
│ Item (widget root)                             │
│                                                │
│   Loader #1 — backdrop, picked by style        │
│     ├─ glassBackdrop   (wallpaper ambient blur)│
│     ├─ materialBackdrop (flat M3 surface)      │
│     └─ blurBackdrop    (live dither blur)      │
│                                                │
│   Loader #2 — shared content, ONE copy         │
│     └─ size view (1x1 / 1x2 / 2x2 / 2x3 …)     │
│          └─ shared parts read style TOKENS     │
└────────────────────────────────────────────────┘
```

1. **Style flags on root** — `isGlass` / `isMaterial` / `isBlur` as direct comparisons.
2. **One token block on root (`// --- Style State Machine ---`)** — the *only* place that branches on style. Every per-style visual difference resolves here into semantic tokens (`onSurface`, `cardFillIdle`, `washHover`, …).
3. **One shared content tree** — size views and inline parts read tokens only; they never reference `root.style` or the flags.
4. **Two sibling loaders** — a backdrop loader (3 tiny style components) under a content loader (size-picked). Sibling stacking replaces embedding the content inside each backdrop, so content exists exactly once.

Reference implementation: `TodoWidget.qml` (~4.4k lines of triplication reduced to ~1.6k with zero behavior change).

---

## 2. Style Flag Resolution

```qml
readonly property bool isMaterial: root.style === "material"
readonly property bool isBlur: root.style === "blur"
readonly property bool isGlass: root.style === "glass"
```

Direct string comparisons for all three — never derive one as the negation of the others, so an unknown config value fails visibly instead of silently aliasing a style.

---

## 3. Token Catalog (`TodoWidget.qml`)

Each token is semantic (role-based), not color-based. Views bind to the role; the block maps role → style value.

### 3.1 Content Ink

| Token | Glass / Blur | Material | Purpose |
| :--- | :--- | :--- | :--- |
| `onSurface` | `Theming.surfaceOn` | `Theming.primaryContainerOn` | All normal text/icons on the widget surface |
| `dimOpacity` | `0.65` | `0.65` | Unified secondary text/icon strength (material's value) |

`onSurface` is the single highest-leverage token: material sits on `primaryContainer`, so its ink is `primaryContainerOn`; glass/blur sit on darkened wallpaper, so their ink is `surfaceOn`. One ternary deletes hundreds of color branches downstream.

### 3.2 Hairline Chrome (Glass-Only)

| Token | Value | Purpose |
| :--- | :--- | :--- |
| `cardBorderWidth` | `isGlass ? 1 : 0` | Binds straight into every card `Rectangle` |
| `cardBorderColor` | `withAlpha(onSurface, 0.12)` | Subtle hairline that reads on wallpaper |

**Border scope — cards only.** Rectangles that act as elevated surfaces (task cards, status cards, hero panels, filter chips, count badges) get the hairline. Rectangles that act as *lines or ephemeral feedback* never do: progress tracks, dividers, hover/press wash circles, transparent category rows, active primary-filled chips (a border on same-hue fill is invisible noise).

**The one sanctioned exception:** a drag-affordance ring (1.5px `Theming.primary` while `isDragging`) stays on for all styles — it is interaction feedback, not style chrome:

```qml
border.width: taskCard.isDragging ? 1.5 : root.cardBorderWidth
border.color: taskCard.isDragging ? Theming.primary : root.cardBorderColor
```

### 3.3 Card Fills Per Interaction State

| Token | Glass | Material | Blur |
| :--- | :--- | :--- | :--- |
| `cardFillIdle` | `surfaceContainerHigh` @ 0.60 | `onSurface` @ 0.08 | `#ffffff` @ 0.12 |
| `cardFillHover` | `surfaceContainerHigh` @ 0.85 | `onSurface` @ 0.12 | `#ffffff` @ 0.20 |
| `cardFillDone` | `surfaceContainer` @ 0.35 | `= cardFillIdle` | `#ffffff` @ 0.05 |
| `cardFillDragging` | `primaryContainer` @ 0.90 | `onSurface` @ 0.20 | `#ffffff` @ 0.28 |
| `dimDoneCard` | `false` | `true` | `false` |

`dimDoneCard` exists because material dims done tasks with `opacity: 0.55` on the same fill while glass/blur swap to a dimmer fill — both idioms live behind the token pair instead of forking the delegate.

### 3.4 Control Washes & Small Surfaces

| Token | Glass | Material | Blur | Used by |
| :--- | :--- | :--- | :--- | :--- |
| `washIdle` | `transparent` | `transparent` | `#ffffff` @ 0.10 | Action icon buttons |
| `washHover` | `onSurface` @ 0.12 | `onSurface` @ 0.08 | `#ffffff` @ 0.18 | Action buttons, drag grip |
| `washPress` | `onSurface` @ 0.20 | `onSurface` @ 0.16 | `#ffffff` @ 0.28 | Action icon buttons |
| `chipIdle` | `onSurface` @ 0.08 | `onSurface` @ 0.08 | `#ffffff` @ 0.10 | Filter chips |
| `chipHover` | `onSurface` @ 0.14 | `onSurface` @ 0.16 | `#ffffff` @ 0.20 | Filter chips |
| `catHover` | `onSurface` @ 0.12 | `onSurface` @ 0.12 | `#ffffff` @ 0.16 | Category rows |
| `dividerColor` | `onSurface` @ 0.08 | `onSurface` @ 0.15 | `#ffffff` @ 0.12 | 1x2 vertical divider |
| `trackColor` | `onSurface` @ 0.12 | `onSurface` @ 0.12 | `#ffffff` @ 0.15 | Progress tracks |
| `pillIdle` / `pillActive` / `pillActiveText` | see source | see source | see source | Count pills inside category rows |
| `gripPressFill`, `deleteHoverFill`, `deleteHoverIcon` | see source | see source | see source | Delegate action cluster (material delete uses `errorContainer` pair) |

When a value is nearly identical across styles (0.14 vs 0.16 hover alpha), unify it in the token — do not preserve per-style noise. When they genuinely differ (transparent vs filled idle wash), keep the ternary in the token.

---

## 4. Font Tokens — Material Mode Is Canonical

Font weight/size choices are **not** per-style. All styles share material's type ramp:

| Role | Token |
| :--- | :--- |
| Header titles | `Theming.fontSize*` + `MatusText.Weight.Medium` |
| Big % / metric numerals | `MatusText.Weight.DemiBold` |
| Body / subtitles | `MatusText.Weight.Regular` + `withAlpha(onSurface, dimOpacity)` |
| Chips & category rows | active `Medium` / inactive `Regular` |
| Pills & badges | `MatusText.Weight.Medium` |

Why material: it is the flattest, most legible ramp; glass/blur previously drifted bolder (Bold numerals, DemiBold titles) to fight wallpaper noise, which read as inconsistent typography rather than intention. Legibility on wallpaper comes from the backdrop tint and hairlines — not from inflating weights.

---

## 5. Widget File Structure

Ordering inside the widget file (top → bottom):

1. Public API (`sizeMode`, `style`, flags), canvas tracking, task/content state
2. `// --- Style State Machine ---` token block
3. Layout/dimension tokens, geometry, signals, functions, size behaviors
4. **Backdrop Loader** → `isMaterial ? materialBackdrop : (isBlur ? blurBackdrop : glassBackdrop)`
5. **Content Loader** → size-mode-picked shared view
6. Inline components at end of file: backdrops (3 tiny), size views, shared parts

Part conventions:

- Parts are file-local inline `component`s prefixed with the widget name (`TodoFilterChip`, `TodoCategoryItem`) — no per-style prefixes (`GlassChip`/`MaterialChip`/`BlurChip` are the anti-pattern).
- Reusable parts declare their public properties first, followed by internal `_` properties (no decorative banners).
- Extract anything a view uses twice: `TodoTaskList` (empty state + ListView + scroll reset) is shared by 2x2 and 2x3; `TodoProgressBar` is shared by 1x1/1x2/2x3; `TodoAddButton` is one component parameterized by `buttonDiameter`.
- The quick-add input binds `textColor: root.onSurface` instead of forking per style (`StyledTextInput` defaults to `Theming.surfaceOn`).
- `TodoHeaderBadge`/`TodoCountBadge`-style accents that genuinely differ per style keep a **single** ternary reading the flags — acceptable only because the component exists once. Anything instantiated in a view reads tokens instead.

---

## 6. Migration Checklist (per widget)

1. Inventory: count style-triplicated `component` declarations (`grep -cE 'component (Glass|Material|Blur)'`) and duplicated size views.
2. Add the flags + `// --- Style State Machine ---` token block; fill values from the existing per-style copies (see §3 catalog for the roles).
3. Merge the three backdrops into `glassBackdrop` / `materialBackdrop` / `blurBackdrop` components under one loader; hoist the shared content out of the backdrops into its own sibling loader.
4. Merge each part triple into one `Widget`-prefixed part binding to tokens. Diff the three copies first — where they diverge beyond color/weight, capture the divergence as a token (`dimDoneCard` pattern), don't average it away.
5. Merge size views per style into one view per size; reuse shared sub-parts.
6. Normalize fonts to the material ramp (§4).
7. Apply glass-only hairlines to card surfaces (§3.2 scope rules).
8. Run `make qml-lint`; manually eyeball all three styles × size modes.

Current status: `TodoWidget.qml` — migrated (reference). `CalendarWidget.qml` (6 triplicated parts), `TimersWidget.qml` (3) — pending. `NotesWidget`, `MediaWidget`, `UserCardWidget`, `ImageConverterWidget` use the style selector; audit for partial duplication before assuming they're clean.

---

## 7. Anti-Patterns

- **Style ternaries inside views or parts** — every branch belongs in the token block; a `root.isMaterial ?` inside a view is a missing token.
- **Per-style font weights/sizes** — one ramp for all styles (§4).
- **Borders on lines/bars/washes, or borders outside glass** — cards only, glass only, drag ring excepted (§3.2).
- **Embedding the content tree inside each backdrop** — backdrops are paint-only; content lives once in a sibling loader.
- **Deriving a style flag by negation** — compare all three explicitly, so unknown values fail visibly.
