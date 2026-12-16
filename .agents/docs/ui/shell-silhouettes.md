# Shell Silhouettes — Blob Field vs Static Concaved Rect

<!--
Agent Navigation Card:
- Domain: The two silhouette systems — animated `BlobField` SDF union (shell chrome) vs static one-path `MatusConcavedRect` (Hub chrome)
- Primary Code Locations: `quickshell/Modules/UnifiedShell/BlobField.qml`, `quickshell/Modules/UnifiedShell/BlobFieldShapes.js`, `quickshell/Modules/UnifiedShell/ShellBackgrounds.qml`, `quickshell/Components/Visual/MatusConcavedRect.qml`, `quickshell/Shaders/frag/blobfield.frag`
- Key Symbols: `BlobField`, `BlobFieldShapes.edgeCorners`/`edgeShape`, `BarFieldShapes`, `MatusConcavedRect`, `BarGeometry`, `Theming.shellSurface`/`shellSurfaceOpacity`
- Related Docs: ../ui/advanced-masking.md (Pattern 0 perf contract), ../architecture/unified-shell.md, ../architecture/bar-panels.md, ../ui/components.md, ../ui/motion-and-shapes.md
- Relevant Skills: design-standard, code-structure, code-convention
-->

Two silhouette engines split the shell's rounded chrome by one criterion: **does the silhouette animate or fuse with neighbors?** Animated chrome needs seams-free unions under morphs; static chrome needs a scalable single-fill card. Picking the wrong one reintroduces the seam/bleed family of bugs documented in [advanced-masking.md](advanced-masking.md).

## Decision rules

| Situation | System |
| :--- | :--- |
| Animated shell chrome — frame ring, bar, drawers, dock preview, popouts, sidebar, island notch | Blob field (Pattern 0) |
| Static Hub illustration/card whose fillets must survive hover scaling (`HubBentoGrid`) | `MatusConcavedRect` |
| Group of opaque shapes sharing one shadow, no fusing | Pattern 1 shadow-flatten |
| Solid fill with a transparent hole | Pattern 2 hole-cut mask |

Never rebuild animated-chrome joins from `RoundCorner` fillet primitives, clip-melt containers, or mask trees — those were the pre-field engines and are deleted. The flare look at bezel junctions is the smooth-union fuse depth, not painted primitives.

## Blob field (animated shell chrome)

**Host:** `Modules/UnifiedShell/BlobField.qml` — a pre-allocated pool (`_poolSize: 24`) of disjoint, non-overlapping `ShaderEffect` quads running `blobfield.frag`: per-corner rounded-box shapes, polynomial smooth-union through selective `joins`, an inverted-rect frame member (4 independent thicknesses + inner radius; rigid by design — junction wobble comes from the shapes' own springs, see motion-and-shapes §7), analytical in-shader Gaussian CDF (`0.5 * erfc(...)`) drop shadow, `fwidth` AA, and premultiplied output. Uniforms pack imperatively once per frame via the `Window.afterAnimating` dirty-flush, and `_computeQuads` partitions active frame strips, dents, and per-shape bounding boxes (padded by `fuse`, `shadowMargin`, and `shapeDent`) via 2D Y-band interval merging so empty screen interior is never shaded. Capacity is 12 shapes — extras are silently dropped, so keep the concatenated feeder list well under the cap.

**Feeders** expose a `fieldFeed` containing shape descriptors, optional frame/body dents, and keyed deformation matrices; `ShellBackgrounds` concatenates the shapes into one `BlobField.shapes` array and unions the other outputs:

- `BarFloatPill` — the float-free capsule as one rigid pill shape; the bar section at the popout anchor deforms independently
- `BarFieldShapes` — waterdrop pill + connected-isolated section islands (from `BarGeometry.project()` along/across math)
- `BarPopoutBackground`, `DrawerBackground` — body rects growing across from their dock edge with reveal progress; waterdrop and fullscreen hugging `SidebarBackground` use the same side-docked silhouette
- `SidebarBackground` connected-hugging feeds nothing — the sidebar IS the frame band, swollen by the ShellBackgrounds thickness bindings (same blend as the hugging bar edge); a plain strip feeds only when the ring is dropped in fullscreen
- `IslandConnectedBackground` — the connected notch, growing across from the bezel

Grow-across extents go through `BlobJelly.jellyExtent` (bar, drawer, popout, island; the dock preview grows plain-linear) — front-loaded landing, opens clean, rects through `BlobJelly.rectFor` (squash/stretch), and the bar, drawer, dock-preview, and island feeders host a `MatusJelly` close-biased velocity spring; the popout's springs live on `BarPopout` and the sidebar's on `Sidebar` — the background halves only read their stretch outputs. Selected blob/content pairs also share its `matrixFor()` deformation (bar content in float-free, hugging, and waterdrop modes; sidebar content in waterdrop/hugging); the popout's local body dent also reaches the float-free pill and waterdrop body at the anchored join. Springs shared with frame-band dents retain their slap tuning, and the hugging sidebar's frame-fill band never jellies. Island feeders flatten their free corners into the frame with reveal progress (`min(1, progress / 0.3)`) — see [motion-and-shapes.md](motion-and-shapes.md) §7.

The transparent-island notch is the one independent instance: `IslandBackground` hosts its own small `BlobField` under its bounded shadow host because the field has no per-shape alpha — the notch must bypass the shell group's global fade to honor `bar.island.transparent`.

**Placement:** the field stays at `Modules/UnifiedShell` even though the island makes it a two-consumer component (user decision, waiving the migration plan §3 promote-on-second-consumer clause). Modules consumers import it via `qs.Modules.UnifiedShell` and share the `.js` helper directly.

**Descriptors** are built through the shared `BlobFieldShapes.js` helpers so the dock-edge geometry vocabulary exists exactly once:

- `edgeCorners(orientation, atStart, radius)` — the one dock-edge corner table (bezel-side corners `0`, free corners `radius`); `zeroCorners()` is the shared flat-corner table; `bodyShape(id, rect, corners, props)` the one body-descriptor builder (`props.joins`/`props.fuse`/`props.material`). `Horizontal`/`Vertical` constants mirror `BarGeometry.Orientation`; popouts add their hugging zeroing on top of the shared table.
- `edgeShape(id, rect, material)` — synthetic off-screen edge strip. Shapes docked to a screen edge melt into the frame ring when it exists; without one, the feeder places a strip beyond the screen edge so the flare look survives and hide flattens toward the edge. Keep its AA edge outside the viewport.

**Materials:** `material: 0` connected chrome, `material: 1` float-styled chrome — both at local opacity/alpha `1`; the single `shellBackground` group fade (`Theming.shellSurfaceOpacity`) applies once. Never bake alpha into shape uniforms.

## `MatusConcavedRect` (static chrome only)

One `Shape`/`ShapePath` paints the rounded body and concave fillets as a **single silhouette** — no overlap pixels between primitives, so a parent can scale the whole path (Hub hover feedback in `HubBentoGrid`) without opening seams. Consumers: `WallpaperFloatingBar.qml` and `HubDockIllustrator.qml` only.

Never use it for animated shell backgrounds: it has no union semantics, so fusing it with neighbors would reintroduce clip trees and fillet repeaters. Full API: [components.md](components.md) §6.11. The rendering-pattern contracts (shadow-flatten, hole-cutting, the field's perf budget) live in [advanced-masking.md](advanced-masking.md).
