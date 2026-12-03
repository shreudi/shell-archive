<!--
Agent Navigation Card:
- Domain: Replace MatusConcavedRect connected/waterdrop silhouettes with a pure-ShaderEffect SDF blob field (Caelestia/iRiS-style)
- Primary Code Locations: quickshell/Modules/UnifiedShell/ShellBackgrounds.qml, quickshell/Modules/Bar/Background/, quickshell/Modules/Bar/Popout/BarPopoutBackground.qml, quickshell/Modules/Bar/Sidebar/SidebarBackground.qml, quickshell/Modules/Bar/Island/, quickshell/Modules/Drawers/DrawerBackground.qml, quickshell/Shaders/
- Key Symbols: MatusConcavedRect, RoundCorner, frameFill/frameMask, BarGeometry, BarPopout geometry contract, MatusOverlays, Theming.connectedSurface/floatSurfaceOpacity
- Related Docs: ../architecture/unified-shell.md, ../architecture/bar-panels.md, ../architecture/bar-popouts.md, ../architecture/drawers.md, ../ui/advanced-masking.md, ../constraints/performance.md, ../constraints/gotchas.md, ../ui/motion-and-shapes.md
- Relevant Skills: code-structure, code-convention, frontend-design, code-review, docs-writer
-->

# Blob Silhouette Migration — Unified Shell Chrome

> **Status: Complete — full replacement live on `feat/revampBlobs`.** Phases 1–7 implemented (ab5c9723..7536ce1b), then the user pulled the full replace forward: flag flipped and every `!blobChrome` rollback tree deleted (no `MatusConfig.appearance.blobChrome`, `BarWaterdrop`/`BarConnectedIsolated`/mask frame/clip containers gone). This file is the as-built record now, not a pre-code proposal.
>
> **Current component scope:** `MatusConcavedRect` is retained only for static Hub chrome and illustrations. It now renders the rounded body and fillets through one `ShapePath`; both `WallpaperFloatingBar.qml` and `HubDockIllustrator.qml` use it, including under `HubBentoGrid` hover scaling. No animated shell background uses the component.
>
> As-built deviations from the original proposal:
> - GLSL header is `#version 450` (all existing `.frag` files are 450; the plan said 440 — code wins).
> - `BlobField` packs uniforms as 36 individual `vector4d` properties (shape0..11 / corners0..11 / link0..11), iRiS-style — Qt's `ShaderEffect` maps no uniform arrays; the central dirty-flush lives in `BlobField` (`onShapesChanged` → `Window.afterAnimating` → revision bump), feeders stay plain bindings.
> - The waterdrop pill shape id is `barMiddle` so popout joins (`["barMiddle", "frame"]`) resolve in every connected mode; joining a missing shape id is a safe no-op in the shader (`joinedAt` returns FAR).
> - The dock hover preview grows/retracts via an animated across-extent (`_reveal`, `MatusAnim.DefaultSpatial`) instead of the old opacity fade — the field has no per-shape alpha, and growing out of the dock reads better than fading in place.
> - `IslandBackground` notch converts to a plain `Rectangle` with uniform `radius` — Qt's `Rectangle` has no per-corner radii (the plan assumed otherwise). The z1 field silhouette covers the bezel junction in connected modes; in the standalone notch style the card reads as a half-capsule. The conditional `layer.enabled` shadow-bleed hack is kept pending visual verification.
> - The float-material path is live: connected-*styled* chrome on a float bar (popout/sidebar/preview own mode settings) emits `material: 1` and paints a new `floatTint` uniform (`Theming.surface` at `floatAlpha`), replacing the deleted trees' `chromeColor`/`chromeOpacity` switches.
> - Placement (user call): `BlobField` stays at `Modules/UnifiedShell/BlobField.qml` even though the island notch is a second consumer — §3's promotion clause is waived; `IslandBackground` imports it directly via `qs.Modules.UnifiedShell`, and feeders share `BlobFieldShapes.js` (common `edgeCorners` dock-edge corner table).
> - Notch/waterdrop dock-target independence: the island feeds its shape in every notch mode (float included) and, when no frame exists, island/drawer/sidebar feeders melt into synthetic off-screen edge strips so the flare look survives and hide flattens toward the screen edge. The transparent-island notch keeps the local `IslandBackground` card (the field cannot express per-shape alpha).
>
> Remaining steps: none — user approved the full replace in the same session (acceptance matrix §6 is the standing visual checklist).

> **Original plan (pre-code) below — trusted for intent, superseded by the as-built notes above where they disagree.**
> **Decision locked (2026-11-28, user-approved): pure ShaderEffect SDF blob field — NO C++ QML plugin.** Both reference shells agree on the pixels (metaball smooth-union); iNiR proves the QML/ShaderEffect path scales to an entire shell family. If this plan and the code disagree, **trust the code**, then update this plan.

## 0. How to use this plan — mandatory pre-flight, every phase

> **STOP. Before executing any phase: understand the current code first. Line numbers, property names and file layouts below WILL have drifted. Re-measure, do not trust §2 counts.**

Every phase starts with this, in order:

1. **Verify branch & baseline:** `git status`, `git rev-parse --abbrev-ref HEAD`. Work on `feat/revampBlobs`. Commit after every completed phase.
2. **Re-read from disk** every file the phase touches, plus re-run the consumer inventory:
   `grep -rln "MatusConcavedRect" quickshell --include="*.qml" | sort`
3. **Load skills** (read their `SKILL.md`): `code-structure` (placement decisions), `code-convention` (authoritative style: `_` internal state, building-block comments, section ordering), `frontend-design` (tokens/multipliers/motion) when touching visuals.
4. **Read mandatory docs in full:** `.agents/docs/constraints/performance.md`, `.agents/docs/constraints/gotchas.md`, plus the phase's domain docs (listed per phase).
5. **REFERENCE CHECK — STRICT RULE (applies to every phase, no exceptions):**

   Before writing or changing any blob-field or silhouette code, you MUST open and study the corresponding implementation in **BOTH** reference shells. This is a hard rule from the user.

   **Always refetch first** (AGENTS.md rule — force a clean fetch):
   ```bash
   rm -rf ~/.opensrc/repos/github.com/caelestia-dots/shell && npx opensrc fetch https://github.com/caelestia-dots/shell
   rm -rf ~/.opensrc/repos/github.com/snowarch/inir-hub && npx opensrc fetch https://github.com/snowarch/inir-hub
   ```

   | Concern | Caelestia (`~/.opensrc/repos/github.com/caelestia-dots/shell/main/`) | iNiR iRiS (`~/.opensrc/repos/github.com/snowarch/inir-hub/main/families/iris/`) |
   |---|---|---|
   | SDF union engine | `plugin/src/Caelestia/Blobs/` (C++: `blobshape.hpp`, `blobgroup.cpp`, `blobrect.cpp`, `blobinvertedrect.hpp` + shaders) — study the *math*, not the plumbing | `field/IrisField.frag` — **primary template** (uniform layout, smooth-union, selective joins, AA, rim, shadow-in-pass) |
   | Field host / orchestration | `modules/drawers/ContentWindow.qml` (`BlobGroup` + `PanelBg` + `BlobInvertedRect`) | `field/IrisField.qml`, `field/IrisFieldRegion.qml`, shape-flush lifecycle in `bar/IrisIsland.qml` (`fieldShapes` + `flushShapes` + dirty-key pattern) |
   | Flatten/extend morph | sidebar corner-animation in `ContentWindow.qml` (`Math.min(1, offsetScale/0.3) * radius`) | island grow in `bar/IrisIsland.qml` (`extension` item: radius blends `originWidth/2 → targetRadius` with `presentation`) |
   | Border/frame as member | `BlobInvertedRect` (inverted-rect member) | frame as shape index −1 (`linkN.y == -1`, `field` uniform: band/inner radius) |
   | Performance notes | blob group dirty propagation | **read the IrisField.frag header comments in full** — hole-punching on close, wrong melt targets, one-pass-over-bbox (5× CPU of split passes), Intel register pressure, per-frame flush-once |

   When the two references disagree, **follow iRiS** for shader structure and join topology (it is the ShaderEffect-native approach we chose); use Caelestia for lifecycle/motion semantics (offsetScale-driven open/close, sidebar mutual-exclude morph).

6. **Release discipline:** run `make qml-lint` (alias `make qml-check`) and `make qml-fmt` after every meaningful QML change; `make build` compiles shaders (`scripts/internal/compile-shaders.sh`, qsb at `/usr/lib/qt6/bin/qsb`). Never invoke dev scripts directly. **Do not restart the user's shell or run `make run` unasked** — implement, lint, then hand the phase to the user for visual verification (`qs -p quickshell/shell.qml` is theirs to run).
7. **Logging:** `MatusLogger` only (`qs.Core`), short uppercase tag `"Blob"`. Never `console.log/warn/error`. No temporary debug logging in committed code.
8. **Motion:** every animation resolves to `MatusMotion` tokens via `MatusAnim` presets or entrance presets (`qs.Components.Animations`). Never raw ms or `Easing.*`. The blob morph (flatten/extend) is spatial → `MatusAnim` spatial presets (`DefaultSpatial`/`FastSpatial` family), matching the existing island radius `Behavior`s in `IslandBackground.qml`.

## 1. Goal & non-goals

**Goal:** Replace every animated, frame-fused silhouette in the unified shell (bar connected/waterdrop/islands, dynamic-island notch, drawers, dock preview, bar popouts, sidebar, frame ring) with a single-pass GPU SDF **blob field**: rounded-rect bodies smooth-unioned with selective join topology, rendered by one `ShaderEffect` inside the existing `ShellBackgrounds` layer. No `layer.enabled` churn, no mask FBO, no concave-fillet Repeater, no connect-bleed pixels, no melt-clip containers.

**Non-goals (do not build):**
- No C++ QML plugin (locked decision).
- No glow/leak/streak field variants (iRiS has four `.qsb` variants; we need Plain only).
- Static Hub consumers were intentionally outside this migration: `WallpaperFloatingBar.qml` kept using `MatusConcavedRect`; `HubDockIllustrator.qml` was subsequently moved from direct primitives to the same single-path component. The component stays in the catalog for static use.
- No change to the two-part popout render contract (`BarPopout` exports `bgX/bgY/bgWidth/bgHeight/...`; the background half keeps consuming them — only how it is *drawn* changes).
- No new surfaces/windows: everything stays inside `matushell:shell` (single surface, single blur sample — already aligned with both references).

**Follow-up approval:** Content deformation was initially out of scope. It is now approved for the bar in hugging/waterdrop modes, popouts, launcher drawer, dock preview, island viewport, and sidebar in waterdrop/hugging modes, paired with their blob springs; `ShellMask` hitbox items remain transform-free. The connected launcher drawer and sidebar in waterdrop/hugging modes also contribute close slaps to the frame band. See [motion-and-shapes.md](../ui/motion-and-shapes.md) §7.

## 2. Pre-migration baseline (verified 2026-11-28 @ a4fe209e)

**The silhouette stack today** — every connected silhouette is assembled from multiple shapes fused in one FBO:

| Piece | Files | Mechanism |
|---|---|---|
| Shell composite layer | `Modules/UnifiedShell/ShellBackgrounds.qml` | one `layer.enabled: true` + shadow MultiEffect + single `opacity: Theming.connectedSurfaceOpacity` fade (masking doc Pattern 1) |
| Frame ring | `ShellBackgrounds.qml` (`frameFill` + `frameMask`) | fullscreen fill + fullscreen **inverted MultiEffect mask** FBO, hole cut by white rects; waterdrop/island notch **cutout rects** punch the frame |
| Waterdrop bar | `Modules/Bar/Background/BarWaterdrop.qml` | pinned `MatusConcavedRect` + fillets inside animated `clip` container ("melt") |
| Connected-isolated bar | `Modules/Bar/Background/BarConnectedIsolated.qml` | 3× (clip + `MatusConcavedRect` + fillets) with along/across projection math |
| Hugging / float bar | `BarHugging.qml`, `BarFloatIsolated.qml`, `BarFloatPill.qml` | plain fused Rectangle / rounded rects (already simple) |
| Dynamic island (fused) | `Modules/Bar/Island/IslandConnectedBackground.qml` | `MatusConcavedRect` + clip melt inside `ShellBackgrounds` (z1) |
| Dynamic island (own-layer) | `Modules/Bar/Island/IslandBackground.qml` | **pill** = plain Rectangle w/ animated `radius`; **notch** = `MatusConcavedRect` with 4 animated per-corner radius `Behavior`s + conditional `layer.enabled: opacity < 1.0` shadow-bleed hack + fixed-bbox `shadowHost` |
| Drawer | `Modules/Drawers/DrawerBackground.qml` | float capsule or connected `MatusConcavedRect` + fillets; curtain-clip vs rigid-slide split |
| Dock preview | `Modules/Drawers/Dock/DockPreviewBackground.qml` | float rect / connected concaved card |
| Bar popouts | `Modules/Bar/Popout/BarPopoutBackground.qml` | body + per-direction concave fillets + 4 hugging extra `RoundCorner`s (largest orientation/edge keying block in the codebase) |
| Sidebar | `Modules/Bar/Sidebar/SidebarBackground.qml` | float / hugging / waterdrop variants with fillets |
| Primitives | `Components/Visual/MatusConcavedRect.qml`, `Components/Visual/RoundCorner.qml` | body Rectangle (per-corner radii, connect bleeds 1–2px) + Repeater of quarter-circle concave fillets |

**Consumers that stay untouched:** `Modules/Hub/WallpaperPicker/WallpaperFloatingBar.qml` (static Hub chrome — user decision). `MatusConcavedRect` itself STAYS as a component for static use.

**Mode/config matrix to respect** (`BarGeometry.qml` + `MatusConfig.bar`): bar modes `connected` (frame ring; shapes `waterdrop` | `isolated` 3-section, `isConnectedIsolated`), `float`, `hugging`, `waterdrop`-without-frame, dynamic island (`isDynamicIslandActive`, `isDynamicIslandNotch`/`Pill`, `islandStyle`), dock `connected`/`float`, popout per-overlay `isConnected`/`effectiveMode`, transparent island (`MatusConfig.bar.island.transparent`). All four bar edges × both orientations must keep working (along/across projection in `BarGeometry.project`).

## 3. Target architecture (locked)

**One blob field inside `ShellBackgrounds` (z1), one fragment shader, zero extra FBOs.**

```
ShellBackgrounds.qml (inside shellBackground layer Item — unchanged layer + shadow MultiEffect + group fade)
├── frameFill + frameMask            → DELETED (replaced by field frame uniforms)
├── BlobField.qml                    → NEW: ShaderEffect host, sized to union bbox of active shapes
├── BarBackground (mode delegate)    → becomes field-shape feeders (emit rect/radius/join descriptors)
├── DrawerBackground                 → becomes field-shape feeder
├── BarPopoutBackground              → becomes field-shape feeder
├── SidebarBackground                → becomes field-shape feeder
├── IslandConnectedBackground        → becomes field-shape feeder
└── DockPreviewBackground            → becomes field-shape feeder
```

**Shader** — `quickshell/Shaders/frag/blobfield.frag` → `qsb/blobfield.frag.qsb` (existing pipeline). Modelled on `IrisField.frag` (read its header comments in full before writing):

- Uniforms (QML properties auto-sync by name; `ShaderEffect` maps vec4 arrays as `QVariantList` of `vector4d`):
  - `shape0..shapeN`: `vec4(center.x, center.y, halfW, halfH)` in field-local px
  - `corner0..cornerN`: `vec4(TL, TR, BR, BL)` radii
  - `link0..linkN`: `vec4(joinDepth, joinTarget, secondaryTarget, material)` — joinTarget: 0 none, −1 frame, n = shape n−1 (iRiS encoding; melts only into what it grew from — prevents wrong melt targets, their documented bug)
  - frame params: per-edge thicknesses + inner corner radius + active flag (Matushell's frame has 4 independent thicknesses; iRiS uses a band — keep Matushell's generality, implement as an inverted-rect SDF member evaluated in the same pass, cf. Caelestia `BlobInvertedRect`)
  - `tint` color, `smoothing` (fuse depth), AA via `fwidth` (see `snipdim.frag` precedent)
- **Capacity 12 shapes** (Matushell max concurrent ≈ 8: frame + 3 bar islands OR waterdrop OR island + popout/drawer/sidebar/preview; 12 leaves headroom — iRiS uses 20)
- One pass over the union bbox (NOT fullscreen — iRiS measured 5× CPU for split passes); only the frame-active state evaluates fullscreen
- **Field draws under bodies**; painting bodies stay opaque — never subtract interiors (iRiS hole-punch bug)
- Premultiplied alpha out; no `Theming.withAlpha` in the field (opaque-shapes rule, masking doc)
- GLSL 440 core profile header matching existing `.frag` files; compile via `make build`

**QML host** — `quickshell/Modules/UnifiedShell/BlobField.qml` (plain descriptive name, Modules placement per code-structure; only ShellBackgrounds consumes it initially; promote to `Components/Visual/MatusBlobField` only if a second surface ever needs it):

- API: shapes fed by feeder components through a registration pattern (each feeder declares its descriptors; BlobField flattens them once per frame — iRiS flush-once pattern: dirty flag + `flushShapes()` on `Window.afterAnimating`, NOT per-property uniform writes)
- Geometry: `x/y/width/height` = union bbox + smoothing reach margin; uniforms in field-local coords
- Motion: flatten/extend = animate corner-radius properties on feeders with `MatusAnim` spatial presets; the island capsule→radius blend pattern from `IslandBackground.qml` is the in-house precedent
- Opacity regimes preserved: connected members inherit the single group fade (`shellBackground.opacity`); float members self-fade (`Theming.floatSurfaceOpacity`) — implement as `material` code in `link.w` (0 = connected/steel, 1 = float/self-faded) so one field can carry both without a second group

**Fate of old code (end state):** `frameFill`/`frameMask`, all `MatusConcavedRect`+fillet usage and melt-clip containers in the 8 shell-chrome files, and the `BarWaterdrop`/`BarConnectedIsolated`/`IslandConnectedBackground` clip scaffolding get **deleted**. `RoundCorner.qml` and `MatusConcavedRect.qml` remain in `Components/Visual` (Hub static use).

## 4. Migration flag & rollback

- Add `MatusConfig.appearance.blobChrome: false` (bool). Every feeder keeps its old rendering behind `!blobChrome` until its phase's sign-off, then the old path is deleted in the same phase's cleanup step. At no point may both paths render simultaneously for the same surface (double-draw = wrong blend).
- Each phase is independently revertable: `git revert` the phase commit restores the old silhouette.
- The user verifies visuals per phase (`make qml-lint`, then user runs the shell). **Never launch the shell yourself.**

## 5. Phases

### Phase 1 — Blob field core (shader + host, no integration)

**Goal:** `blobfield.frag` + `BlobField.qml` exist and render a standalone union correctly.

1. Reference check (§0.5 mandatory): read `IrisField.frag` in full (header comments = requirements doc), `IrisField.qml` (uniform sync, bbox sizing, reach margin), Caelestia `blobshape.hpp`/`blobgroup.cpp` (union math + corner-fill semantics) and `blobinvertedrect.hpp` (frame member).
2. Write `blobfield.frag`: rounded-rect SDF per shape (per-corner radii), polynomial smooth-union at `smoothing` depth, selective join pairing via `linkN`, frame member via inverted-rect SDF, `fwidth` AA, premultiplied output. Follow `snipdim.frag` conventions (layout/binding style, uniform block).
3. Write `BlobField.qml` (§3 API): shapes model → flattened uniform arrays, bbox sizing + reach, flush-once-per-frame dirty pattern, `_`-prefixed internals per code-convention.
4. Add a **dev harness** for visual check: a temporary `pragma Singleton`-free test page or a `Loader`-gated preview item in an unused corner of `UnifiedShell` gated by `blobChrome` — coordinate with the user; simplest acceptable: temporarily instantiate `BlobField` in `ShellBackgrounds` drawing a test pill + frame with `blobChrome: true` while `MatusConfig` default stays false.
5. Acceptance: `make build` compiles the qsb; `make qml-lint` clean; with `blobChrome: true` a test blob renders (user-verified): fused pill+frame melts in/out by animating one corner radius + position; no seams at the union neck; AA clean over Hyprland blur.

### Phase 2 — Frame ring → field member (kill the mask FBO)

**Goal:** `frameFill` + `frameMask` deleted; frame drawn by the field's inverted-rect member; notch cutouts become unions.

1. References: Caelestia `blobinvertedrect.hpp` + `ContentWindow.qml` frame borders; iRiS frame-as-body encoding (`field` uniform, `linkN.y = -1`) and `IrisFrame` band handling. Note iRiS margin trick: slightly thicker border absorbs the closed-drawer bulge (`anchors.margins: -50`).
2. Feed frame thicknesses/inner-radius into BlobField; port `topThickness/bottomThickness/leftThickness/rightThickness` + `innerRadius` + hugging-bar blend logic from `ShellBackgrounds.qml` unchanged (they are already single-source in `root`).
3. Delete `frameFill`/`frameMask` trees; waterdrop notch + island cutout rects die — the pill/island union replaces them (their feeders arrive in Phase 3/6; until then keep old notch behavior by gating the field frame only when `blobChrome`).
4. Acceptance: connected mode shows the ring with correct inner radius on all 4 edges/orientations; fullscreen fade behavior (`hoverProgress`) unchanged; no seam where ring meets future shapes; `qsb` compiles; lint clean.

### Phase 3 — Bar backgrounds (waterdrop, connected-isolated, hugging)

**Goal:** bar silhouettes become field feeders; melt-clip containers deleted.

1. References: iRiS island `fieldShapes` construction (pods/island/edge descriptors with `corners`, `fuse`, `joins`) in `IrisIsland.qml` — the closest analog to our 3-section isolated bar; Caelestia waterdrop-free approach (they have no waterdrop — this is a Matushell look: the melt is the union neck, `fuseEdge`-style depth keys the generous vs crisp join).
2. `BarBackground.qml` stays the mode delegate. For each mode under `blobChrome`: emit descriptors (rect via existing `BarGeometry.project` along/across math — REUSE it, do not rewrite), corner radii per geometry flags, join targets (islands join the frame; waterdrop joins the frame with deep fuse).
3. Flatten/extend: replace the animated `clip` containers with animated corner radii + the union (bezel-side corners → 0 while attached). Motion: `MatusAnim` spatial presets driven by the same `revealProgress` sources (`BarState`).
4. Delete per-mode: `BarWaterdrop.qml` clip container + pinned card; `BarConnectedIsolated.qml` `IslandClip` components; `BarHugging` stays a plain Rectangle (already trivial — consider feeding it as a shape only for unions with popouts; if it never unions, leave it).
5. Acceptance (user-verified, all edges × orientations × bar modes): reveal/hide melt looks like the old waterdrop but union-necked; auto-hide + slide offset (`offsetDelta`) still tracks; no flicker during morph; GPU frame time no worse than old (compare a Hyprland `hyprctl layers` + perf feel; the field removes the fullscreen mask FBO — expect better).

### Phase 4 — Bar popouts

**Goal:** `BarPopoutBackground` connected mode becomes one field shape; fillet matrix deleted.

1. References: iRiS page-extension shapes (`extension` item + `joins: welded.concat(["island"])`, per-corner `corners` tables for pods) — direct analog of our popout flares; Caelestia `PanelBg` (blob bound to panel geometry follows automatically).
2. Keep consuming the `BarPopout` geometry contract (`bgX/bgY/bgWidth/bgHeight`, `roundedCornerRadius`, `isLeft/isRight/isDockedTop/isDockedBottom`, `doubleRoundedCorners`, `isSideOpen`, `bottomCornerSize`, `contentSpatialProgress` — re-verify names in `BarPopout.qml` first).
3. Map: docked edge corners → 0 (join target = frame or bar shape), open corners → `Theming.radiusLg`; hugging extra `RoundCorner`s become part of the same shape's corner table; the orientation/edge keying block shrinks to a corner-radii computation.
4. Delete: the whole `MatusConcavedRect` + 4 extra `RoundCorner` tree in connected mode; float `Rectangle` mode stays (self-fading, non-unioned).
5. Acceptance: every popout (CC, Dashboard, Media, PowerProfile, SystemMonitor, Tray, Notifications) opens/closes with union melt from bar/frame on all bar modes; content and background stay frame-synchronized (two-part contract intact); warm CC reopen unaffected.

### Phase 5 — Drawers + dock preview

**Goal:** dock/launcher drawer and hover preview become field shapes; curtain-clip split deleted.

1. References: Caelestia launcher/dock lifecycle (offsetScale slide, blob follows panel geometry) — drawers are the cleanest Caelestia-native pattern; iRiS dock (`families/iris/dock/IrisDock.qml`) for edge-flush corner handling.
2. Port `DrawerBackground` geometry (panelWidth/panelHeight/revealProgress, dockAtTop, frameInset, `roundedCornerRadius`) into a feeder; curtain (clip) replaced by corner-flatten + union; float mode unchanged.
3. `DockPreviewBackground`: preview card becomes a transient field shape joining the dock body (deep fuse — it grows out of the dock), replacing the concaved-card branch.
4. Delete: curtain clip container, connected `MatusConcavedRect` + fillets.
5. Acceptance: dock + launcher reveal/hide correct bottom & top dock, float & connected; hover preview grows out of dock and retracts; launcher morph unaffected (it is content-side).

### Phase 6 — Sidebar + dynamic island collapse

**Goal:** sidebar variants → field; island dual-renderer collapse; transparency handled.

1. References: Caelestia sidebar+utilities mutual morph (animate shared corner to 0 proportional to neighbor `offsetScale`, mutual `exclude`) — the pattern for sidebar↔frame joins; iRiS `islandheart` swell (`joins: "island"`, `radius: width/2`) for the dynamic-island notch/heart.
2. Sidebar: hugging/waterdrop variants → field shapes (edge-attached, bezel-side corners 0); float stays Rectangle.
3. Island:
   - `IslandConnectedBackground` (z1, fused) → field shape (notch union with frame; `islandheart`-style swell for expansion).
   - `IslandBackground.qml` (inside `DynamicIsland`, above content — CANNOT move to z1): pill mode already a plain Rectangle (keep); notch mode's `MatusConcavedRect` → plain `Rectangle` with per-corner radii (Qt supports them; the fillets exist only for the flare look which the field replaces; the standalone notch-style keeps 0-radius bezel corners). Keep its `shadowHost` fixed-bbox pattern. Remove the conditional `layer.enabled` hack only if the shadow-bleed it fixed is actually gone — verify first, otherwise leave with comment.
   - Transparent island (`MatusConfig.bar.island.transparent`): verify the two opacity regimes still render correctly with the field (`material` code in `link.w`); if the standalone notch keeps its own layer, its fade logic stays local.
4. Delete: `IslandConnectedBackground` scaffolding (clip container), notch `MatusConcavedRect` in `IslandBackground`.
5. Acceptance: island pill/notch/expansion morphs; vertical bar island (vertical orientation path) works; transparent mode clean (no shadow bleed regression); notifications-triggered island states unaffected.

### Phase 7 — Cleanup, flag flip, docs

**Goal:** single path, dead code gone, docs truth.

1. Flip `MatusConfig.appearance.blobChrome` default to `true` only after user sign-off on all phases; after one week-equivalent of use (user's call), delete the flag and all `!blobChrome` remnants.
2. Delete dead files: `BarWaterdrop.qml`, `BarConnectedIsolated.qml`, `IslandConnectedBackground.qml` (if fully absorbed), any feeder leftovers. Update `ShellBackgrounds.qml` child comments (numbered sections).
3. `grep -rln "MatusConcavedRect" quickshell --include="*.qml"` must find the component and its static Hub consumers, `WallpaperFloatingBar.qml` and `HubDockIllustrator.qml`. Any animated shell-background consumer means the migration is incomplete.
4. Docs (use `docs-writer` skill):
   - Rewrite `.agents/docs/ui/advanced-masking.md`: Pattern 1 (shadow-flatten) still applies to the shell layer; document the blob field as the new silhouette engine; retire the seam/bleed rules that no longer apply; keep the mask gotchas that still apply elsewhere (snipper, lockscreen).
   - Update `.agents/docs/architecture/unified-shell.md` §2 `ShellBackgrounds` row + §5 contract note (background half now field-fed).
   - Update `.agents/docs/architecture/bar-panels.md`, `bar-popouts.md`, `drawers.md`, `island-and-dashboard.md` silhouette sections.
   - Add a plan-as-built record: rename/copy this file to an as-built status header (see `vertical-bar.md` precedent).
5. `AGENTS.md` component table: annotate `MatusConcavedRect` as "static chrome only (Hub); animated shell silhouettes use BlobField".
6. Final: `make qml-lint`, `make fmt`, `make vet`, `make test`, `make build`. Full visual matrix pass by the user (§6).

## 6. Acceptance matrix (final, user-verified)

Bar modes: `connected+waterdrop`, `connected+isolated`, `float`, `hugging`, vertical bar, all 4 edges · Island: pill/notch/expansion/transparent, vertical+horizontal · Popouts: each overlay × (connected, hugging, float) · Drawer: dock+launcher × (top, bottom) × (connected, float) · Dock preview · Sidebar: hugging, waterdrop, float · Fullscreen hover-fade · Hyprland blur seam check over every junction · Shadows on every surface · baseTransparency values sweep.

## 7. Traps (known before starting — both references hit these)

1. **Hole-punching on close** (iRiS, fixed): never subtract a body's interior from the union; field under bodies, bodies opaque.
2. **Wrong melt targets** (iRiS, fixed): global union melts a panel into unrelated neighbors — use selective `joins` (melt only into what it grew from).
3. **Split passes are 5× slower** (iRiS, measured): one pass over the union bbox; fullscreen only when the frame is active.
4. **Register pressure on Intel** (iRiS, measured): no per-pixel body array; bounded walk + 2-comparison far-body rejection; keep one shader variant (Plain) until a feature forces another.
5. **Uniform array sync**: `ShaderEffect` needs `QVariantList` of `vector4d` sized to capacity (pad to fixed length — changing array length recompiles uniforms); flush once per frame, not per property.
6. **FBO/mask gotchas** (masking doc) still apply to anything that keeps a layer (island `shadowHost`, Hub statics): no `visible: false` on geometry-bearing layer children; dimensions→0 not visibility.
7. **Don't animate the ShaderEffect quad's own size per-frame if avoidable** — it reallocates the layer FBO (performance doc §1 exception still stands for the shell layer; the bbox quad changing size during a morph is acceptable — it replaces today's fullscreen mask FBO re-render, still a net win — but feeders should quantize bbox growth to the reach margin to avoid churn).
8. **Qt Quick `ShaderEffect` + `layer.enabled` parent**: the field renders into the existing `shellBackground` FBO correctly (same as `snipdim`-style effects); verify no double AA at the layer boundary over blur.
9. **Two opacity regimes** (masking doc Pattern 1 rule): connected members at local opacity 1, group fade once; float members self-fade — encode in `material`, never bake alpha into shape uniforms.
10. **Scanner/VFS**: `BlobField.qml` is a direct import (no Loader source-string) — no anchor import needed; follow imports-and-vfs if it ever becomes dynamic.

## 8. Out-of-scope backpressure

If during implementation a phase uncovers scope beyond this plan and the follow-up approval above (glass field variants, a new field consumer, or additional content surfaces), **stop and ask the user** — do not expand the plan silently. The ponytail rule holds: shortest working diff that completes the phase wins.
