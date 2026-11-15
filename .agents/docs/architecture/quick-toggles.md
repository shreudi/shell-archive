<!--
Agent Navigation Card:
- Domain: Control Center Quick Toggles Architecture & Presentation Deepening
- Primary Code Locations: quickshell/Modules/Bar/Sidebar/Views/ControlCenter/QuickToggles/
- Key Symbols: QuickToggleButton, QuickTogglePresentation, QuickToggleStateAdapter, AdaptiveFace, MetricFace, BannerFace, ChipFace, SpineFace, PosterFace
- Related Docs: .agents/docs/architecture/bar-popouts.md, .agents/docs/constraints/performance.md, .agents/docs/constraints/gotchas.md, quickshell/Modules/Bar/Sidebar/Views/ControlCenter/QuickToggles/Faces/README.md
-->

# Quick Toggles Architecture & Deep Module Taxonomy

This document outlines the architectural structure, design decisions, and deep module boundaries of the Control Center Quick Toggles grid in Matushell.

---

## 1. Architectural Problem & Motivation

The previous quick toggle presentation suffered from significant architectural shallowness and ambiguous naming:
1. **Ambiguous Legacy Terminology**:
   - `MorphContent`: Reusable reflow for standard $1\times 1$, $1\times 2$, $2\times 1$ footprints was named after an internal transition mechanism rather than its domain role.
   - `EndpointFace`: Telemetry tiles for tall hardware endpoints were named "endpoints" (a networking/telecom term) and contained embedded service lookups.
   - `ExpressiveFace`: A monolithic 750-line file that multiplexed four completely distinct layout paradigms (typographic banner, horizontal chip, vertical spine, multi-line poster) based on arbitrary footprint switches.
2. **System Service Leakage**: Presentation faces queried backend platform services (`MatusNetworkService`, `MatusBluetoothService`, `MatusAudioService`) directly inside view delegates, violating presentation purity and complicating unit verification.
3. **Nested Loader Anti-Pattern**: Resolving a face required nested, multi-hop `Loader` instantiations across delegate chooser, button chrome, and inner variant selectors, creating redundant scene graph items and transient frame stutter during swipe transitions.

---

## 2. Deep Module Architecture

The system is restructured into two deep seams that maximize **caller leverage** and **maintainer locality**:

```mermaid
flowchart TD
    subgraph Upstream ["Upstream Ingestion"]
        Chooser["QuickToggleDelegateChooser<br/><i>(Grid packer, drag/drop, resize)</i>"]
        Adapter["QuickToggleStateAdapter<br/><i>(Deep Service Adapter)</i>"]
        Chooser -->|Queries state| Adapter
    end

    subgraph Chrome ["Button Container & Chrome"]
        Button["QuickToggleButton<br/><i>(Surface elevation, M3 state matrix, click sink)</i>"]
        Chooser -->|Injects normalized TileState| Button
    end

    subgraph DeepPresentation ["Deep Presentation Seam"]
        Presentation["QuickTogglePresentation<br/><i>(Single Flat Loader Host)</i>"]
        Button --> Presentation

        AdaptiveFace["AdaptiveFace<br/><i>(1x1, 1x2, 2x1, 2x2 continuous morph)</i>"]
        MetricFace["MetricFace<br/><i>(Tall hardware telemetry + MaterialShape)</i>"]
        BannerFace["BannerFace<br/><i>(2x1 variable weight + scalloped level fill)</i>"]
        ChipFace["ChipFace<br/><i>(3+x1 badge, title, status chip)</i>"]
        SpineFace["SpineFace<br/><i>(1x3+ vertical column with rotated type)</i>"]
        PosterFace["PosterFace<br/><i>(2x3+ card with cascading headlines)</i>"]

        Presentation -->|Resolved Component| AdaptiveFace
        Presentation -->|Resolved Component| MetricFace
        Presentation -->|Resolved Component| BannerFace
        Presentation -->|Resolved Component| ChipFace
        Presentation -->|Resolved Component| SpineFace
        Presentation -->|Resolved Component| PosterFace
    end
```

### Seam 1: `QuickToggleStateAdapter`
- **Interface**: Takes `toggleType` string and optional device context; outputs a single, immutable, normalized `TileState` contract.
- **Depth**: Encapsulates all platform D-Bus, rfkill, audio, and notification service quirks. Callers (`QuickToggleDelegateChooser`) simply bind `tileState: toggleStateAdapter.state`, eliminating over 130 lines of scattered switch statements.

### Seam 2: `QuickTogglePresentation`
- **Interface**: Accepts `tileState`, `gridSpan`, `settledSize`, `resizeDirection`, and theme colors; emits high-level semantic actions (`toggled`, `menuRequested`, `iconClicked`).
- **Depth**: Hides footprint discrimination, face component selection, and animation coordinate geometry behind a single flat `Loader`. Sub-delegates are completely isolated from button chrome and system services.

---

## 3. Normalized TileState Contract

The read-only data structure passed through the presentation hierarchy:

| Field | Type | Description |
| :--- | :--- | :--- |
| `id` | `string` | Unique identifier (e.g. `"network"`, `"bluetooth"`, `"nightLight"`). |
| `name` | `string` | Primary human-readable title. |
| `statusText` | `string` | Secondary descriptive state (e.g. `"Connected"`, `"Muted"`, `"50%"`). |
| `icon` | `string` | Material Symbols icon name. |
| `toggled` | `bool` | Whether the toggle is currently active. |
| `available` | `bool` | Whether the underlying hardware/subsystem is operational. |
| `hasMenu` | `bool` | Whether a secondary configuration dialog exists. |
| `centerExpandedIcon` | `bool` | Whether expanded footprints center the icon glyph. |
| `endpointType` | `string` | Hardware telemetry type for tall tiles (`"network"`, `"bluetooth"`, `"audio"`, `"mic"`). |
| `heroValue` | `string` | Primary numeric reading or code (e.g. `"84"`, `"LAN"`). |
| `heroUnit` | `string` | Unit suffix (e.g. `"%"`, `""`). |
| `heroLevel` | `real` | Normalized progress ratio ($0.0 - 1.0$), or $-1$ if disabled. |
| `shapeString` | `string` | `MaterialShape` silhouette name (e.g. `"Cookie9Sided"`, `"SoftBurst"`). |
| `accentColor` | `color` | Primary accent color family for indicators. |

---

## 4. Visual Presentation Taxonomy

Every face maintains **100% visual and interactive parity** with the Material 3 Expressive design tokens:

1. **`AdaptiveFace`** (`quickshell/Modules/Bar/Sidebar/Views/ControlCenter/QuickToggles/Faces/AdaptiveFace.qml`):
   - Standard reflow layout for general footprints ($1\times 1$, $1\times 2$, $2\times 1$, $2\times 2$).
   - Uses `MorphLayer` directional dissolve to smoothly crossfade between square icon centering and wide two-column label reflow during live grid resizing gestures.
2. **`MetricFace`** (`quickshell/Modules/Bar/Sidebar/Views/ControlCenter/QuickToggles/Faces/MetricFace.qml`):
   - Tall hardware telemetry layout ($H > 1$).
   - Features interactive `MaterialShape` power spots with shape-morph settle animations, calibrated large digits (`Theming.fontSizes.displayMedium`), unit descriptors, and bottom connection badges.
3. **`BannerFace`** (`quickshell/Modules/Bar/Sidebar/Views/ControlCenter/QuickToggles/Faces/BannerFace.qml`):
   - Typographic $2\times 1$ card.
   - Features animated variable-font weight transitions (`wght 400` $\to$ `wght 700`) and a scalloped level fill bar for quantitative hero levels.
4. **`ChipFace`** (`quickshell/Modules/Bar/Sidebar/Views/ControlCenter/QuickToggles/Faces/ChipFace.qml`):
   - Wide $3+\times 1$ horizontal card.
   - Displays an icon spot, headline text column, and an encapsulated right-aligned status chip with a checkmark badge.
5. **`SpineFace`** (`quickshell/Modules/Bar/Sidebar/Views/ControlCenter/QuickToggles/Faces/SpineFace.qml`):
   - Vertical column layout ($1\times 3+$).
   - Features a top icon circle, rotated vertical title running along the card spine in condensed typography, and a bottom circular trigger spot.
6. **`PosterFace`** (`quickshell/Modules/Bar/Sidebar/Views/ControlCenter/QuickToggles/Faces/PosterFace.qml`):
   - Large card layout ($2\times 3+$).
   - Staggers headline typography across three cascading lines with animated opacity and translate reveal triggers on state toggles.

---

## 5. Performance & Gotchas Compliance

- **Single Flat Loader**: All faces are loaded via a single top-level `Loader` in `QuickTogglePresentation.qml`. This avoids nested loader creation cycles that degrade swipe performance.
- **Purity of Presentation Faces**: Face files contain zero system service imports (`import qs.Services` is strictly absent from all `Faces/*.qml` files). All telemetry is supplied immutably through `tileState`, guaranteeing zero spurious bindings or background IPC queries.
- **Layer & FBO Rules**: Avoids `layer.enabled` inside repeatedly instantiated delegates. Clip bounds use native `ClippingRectangle` silhouettes to prevent FBO thrashing (see [performance.md](../constraints/performance.md)).
- **Input Sinking**: The base mouse area is declared prior to face interactive hotspots (`PowerSpot`, `DialogArrow`), preserving precise hit-testing with zero click interception bugs (see [gotchas.md](../constraints/gotchas.md)).
