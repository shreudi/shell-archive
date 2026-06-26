# Frame-Emerge Migration Plan

> **Status:** Planning
> **Predecessor:** [unified-shell.md](./unified-shell.md) (surface unification — done)
> **Reference:** [Axenide/Ambxst](https://github.com/Axenide/Ambxst) — `ScreenFrameContent.qml`, `DockContent.qml`, `BarBg.qml`
> **Created:** 2026-06-26
> **Tracking:** Update phase checkboxes as work progresses. Each phase is independently shippable.

---

## Problem Statement

The unified-shell migration ([unified-shell.md](./unified-shell.md)) succeeded at putting the frame ring, bar backgrounds, and dock background on **one Wayland surface** (`matushell:shell`) for seamless blur. But it stopped short of making the bar and dock **visually emerge from the frame ring** — the third and final leg of the Ambxst "unified shell" look.

Two visible defects remain:

1. **The frame ring never deforms.** `ScreenFrameContent.qml` computes a single *uniform* `effectiveThickness` and applies it to all four sides of the mask cut-out. The bar and dock are therefore separate shapes painted **on top of** the ring, not peninsulas/islands growing out of it. They read as overlays.

2. **The dock background is misaligned with its content.** Pre-migration, `Drawers.qml:65` set `WlrLayershell.margins.bottom: _frameInset`, so the dock's bottom edge rested on the frame's inner edge (`screen_bottom − frameThickness`) and its jelly-drop tails terminated there. After migration the background lives in `ScreenFrameContent.islandVisuals` with `anchors.bottomMargin: -100` + `height: islandHeight + 100`, pushing it `frameInset + 100` px too low — off-screen, past the frame ring. The dock **content** (`DrawersContent.bottomHoverZone.bottomMargin: _frameInset`) still rests at the frame's inner edge, so the app buttons float above their own background ("pushed up by the frame").

**Goal:** When the frame is enabled, the bar and dock must look like continuous extensions of the frame ring — merging into it, not overlaying it.

---

## Design Decisions (locked)

| Decision | Choice | Rationale |
|---|---|---|
| Bar modes that get the peninsula | **Waterdrop + Hugging** only | These modes are meant to connect to the screen edge. Flat mode is strictly floating. |
| Flat mode | Stays floating; **rename to "float"** in a follow-up | Signals intent; no geometry change. |
| Peninsula gate | `screenFrameContainBar && frameEnabled` | Reuses the existing containment flag (`MatusConfig.screenFrameContainBar`, default `true`). |
| Dock bottom | **Keep jelly-drop tails**, merge them *into* the frame ring | Preserve the signature dock silhouette; redirect the tails from "off-screen" to "into the frame". |
| Bar side | Top only | Matushell has no bottom-bar option. |

---

## How Ambxst Does It (verified from source)

### Bar — peninsula via mask deformation
`ScreenFrameContent.qml` (Ambxst) uses **per-side thickness**, not a uniform ring:

```qml
function calculateSideThickness(side) {
    let t = baseThickness;
    if (hasFullscreenWindow) { /* shrink toward 0, restore on hover */ }
    let expansion = (configContainBar && barPos === side) ? barExpansion : 0;
    if (sidebarPosition === side) expansion += sidebarExpansion;
    return Math.round(t) + expansion;
}

readonly property int barExpansion: (frameEnabled && configContainBar)
    ? Math.round((barSize + baseThickness) * _barAnimProgress) : 0
```

The mask's inner rectangle uses these per-side insets, so on the bar's side the hole drops by `barExpansion`. Because the fill is `maskInverted`, that dropped region becomes **filled** — the bar is now a peninsula of the ring, sharing its `innerRadius`. `_barAnimProgress` is a 0..1 property with a `Behavior on NumberAnimation` (duration `animDuration / 2`, `OutCubic`), driven by the bar's `reveal` bool — so the peninsula grows in lockstep with the bar sliding in.

The bar's own `BarBg` is then drawn flush on top (`outerMargin: 0`, rounded radius, no border/shadow when contained) purely for cosmetic styling. No shared SDF/blob — just the inverted mask + a flush background.

### Dock — separate island, flat bottom on the frame
Ambxst does **not** cut the dock into the mask. The dock is its own shape with its own `MultiEffect` mask, nudged flush against the frame's inner edge by `frameOffset`:

```qml
readonly property int frameOffset: Config.bar?.frameEnabled ? (Config.bar?.frameThickness ?? 6) : 0
// dockContainer.y (bottom dock): base - root.frameOffset   // lifted onto the frame
```

The dock's flat edge rests on the frame ring's inner edge; content sits flush inside its own background. The frame ring contributes **nothing** to the input mask.

### Input mask
`UnifiedShellPanel.qml` mask = union of bar/dock/sidebar hitboxes. `Region` ignores item `visible` and uses geometry via `mapToScene` (quickshell `region.cpp:156-167`), so each zone must be explicitly gated on its active state (already done in Matushell's unified panel — see [unified-shell.md](./unified-shell.md) Phase 3 fix).

---

## Current Matushell Geometry (the parts that change)

All in `Modules/UnifiedShell/ScreenFrameContent.qml` unless noted.

| Element | Location | Current | Problem |
|---|---|---|---|
| `effectiveThickness` | `:30-41` | single uniform value (base × fullscreen-hover-progress) | applied to all 4 sides; no bar expansion |
| `maskRect` | `:107-115` | `x/y = effectiveThickness`, `w/h = parent − 2*effectiveThickness` | uniform — can't deform for the bar |
| `huggingBarBg` | `:212-225` | `topMargin: _containBar ? 0 : barInset` | overlaps the frame's top strip when contained (no peninsula) |
| `waterdropBarBg` | `:156-167` | `topMargin: barInset` | sits below the frame strip; swoops bridge to bezel, not merged |
| `flatBarBg` | `:132-143` | floating capsule | **untouched** (stays floating) |
| `islandVisuals` (dock bg) | `:264-279` | `anchors.bottomMargin: -100`, `height: islandHeight + 100` | bottom at `screen_bottom + 100` — off-screen, past the frame |
| dock jelly tails | `:315-349` | `RoundCorner`/`Rectangle` at `bottomMargin: 100` | calibrated to trail off-screen, not merge into frame |
| dock content | `DrawersContent.qml:162-163` | `bottomHoverZone.bottomMargin: _frameInset` | correct — rests at frame inner edge (the reference the bg must match) |

---

## Phases

### Phase 1 — Per-side frame thickness + bar peninsula

**Goal:** Make the frame ring's top edge drop to wrap the bar (waterdrop + hugging) when contained.

- [ ] Add per-side thickness properties to `ScreenFrameContent.qml`:
  - `leftThickness`, `rightThickness`, `bottomThickness` — keep the current `effectiveThickness` logic (base + fullscreen-hover ramp).
  - `topThickness` — base + fullscreen-hover ramp **+ `barExpansion`**.
- [ ] Define the bar peninsula expansion:
  ```qml
  // Visible bar height on the top side (content + hugging bulge).
  readonly property real barExtent: barContentHeight + (isHugging ? barBulge : 0)

  // Peninsula: drop the top mask edge to wrap the bar.
  // Waterdrop + hugging only (flat is strictly floating). Containment + frame required.
  readonly property real barExpansion: (frameRingVisible
                                        && MatusConfig.screenFrameContainBar
                                        && (isHugging || isWaterdrop))
                                       ? Math.round((barExtent + _baseThickness) * barRevealProgress)
                                       : 0
  ```
  - `topThickness` (non-fullscreen) = `_baseThickness + barExpansion`.
  - `topThickness` (fullscreen) = `_baseThickness * hoverProgress + barExpansion` (peninsula still tracks bar reveal on fullscreen hover).
- [ ] Switch `maskRect` to per-side insets:
  ```qml
  Rectangle {
      x: root.leftThickness
      y: root.topThickness
      width: parent.width - (root.leftThickness + root.rightThickness)
      height: parent.height - (root.topThickness + root.bottomThickness)
      radius: root.innerRadius
      color: "white"
      visible: width > 0 && height > 0
  }
  ```
- [ ] No change needed to the bar backgrounds — they are already flush when `containBar` (`huggingBarBg.topMargin: _containBar ? 0 : barInset`). Once the mask drops, they sit *inside* the peninsula.
- [ ] Animation is free: `barRevealProgress` is already mirrored from `barWindow.revealProgress` (`:25`) and has a `Behavior` in `BarContent.qml`, so the mask drop syncs with the bar slide automatically.
- [ ] Verify: bar (hugging + waterdrop) reads as a continuous piece of the frame ring; auto-hide retracts the peninsula; fullscreen hover restores it.

**Waterdrop caveat to eyeball:** the peninsula is full-width, but the waterdrop pill is `barWidth`% (default 60) centered. Hugging blends seamlessly because its contained color is `surfaceContainer` (== frame fill). Waterdrop uses `surface`, so there may be a two-tone strip beside the pill.
- **Fallback if it looks wrong:** drop waterdrop from the peninsula condition (`isHugging` only) and let it keep its bridging-swoops-to-frame. Cheap to A/B — it's one term in `barExpansion`.

**Estimate:** Small-medium (~40 lines: per-side props + peninsula + maskRect edit).

---

### Phase 2 — Dock jelly-merge into the frame

**Goal:** Restore the dock's bottom to the frame's inner edge and redirect the jelly tails so they merge *into* the frame ring.

- [ ] Reposition `islandVisuals` so its bottom rests at the frame's inner edge (matching the content and the pre-migration `margins.bottom: _frameInset`):
  - `anchors.bottomMargin`: `-100` → `_frameInset` (bottom at `screen_bottom − _frameInset`).
  - `height`: `islandHeight + 100` → `islandHeight` (no longer trailing off-screen).
- [ ] Recalibrate the jelly-tail pieces (`:315-349`) so they terminate at the frame's inner edge and **overlap the frame ring** (`[screen_bottom − _frameInset, screen_bottom]`). Both the dock bg and frame fill are `surfaceContainer`, so the overlap blends into one continuous shape. The `bottomMargin: 100` references become `0` (or a small value tuned so the tail tips land inside the frame strip).
- [ ] Confirm content alignment: `DrawersContent.bottomHoverZone.bottomMargin: _frameInset` is already correct — buttons re-align to the bottom of their background once the bg is lifted. No change expected in `DrawersContent.qml`.
- [ ] Verify: dock buttons sit at the bottom of the dock background (no longer "pushed up"); jelly tails flow into the frame ring; reveal slide animation still works (bg and content share `dockTranslateY` / `_revealTranslateY`).

**This phase is inherently visual** — the tail-curve overlap into the frame must look right. Implement the geometry above, then iterate on the render (tail length, overlap depth, tip position).

**Estimate:** Small (~10 lines) + visual tuning.

---

### Phase 3 — Flat → Float rename (follow-up, optional)

**Goal:** Rename `barMode === "flat"` to `"float"` across config + docs to signal that it is strictly floating and never peninsular.

- [ ] Rename in `MatusConfig.qml` (default + migration of stored config values).
- [ ] Update `BarContent.qml` / `ScreenFrameContent.qml` mode checks (`_isFlat` → `_isFloat`).
- [ ] Update `docs/architecture/bar-panels.md` §1.1 and the config schema table.

**Estimate:** Small mechanical rename. Defer until Phase 1–2 are verified.

---

## Risk Areas

1. **Waterdrop two-tone strip** — full-width peninsula behind a 60%-width `surface` pill beside `surfaceContainer` frame fill. See Phase 1 fallback.
2. **Mask radius at the peninsula corners** — when the top mask edge drops, the inner-radius rounded corners of the work-area rectangle move down with it. Verify the bar's bottom corners meet these cleanly (hugging already uses matching radius logic; waterdrop pill radius is `height/2`).
3. **Jelly-tail seam** — if the dock tail overlap into the frame ring isn't deep enough, a hairline seam may show where `surfaceContainer`-on-`surfaceContainer` meets but anti-aliasing differs. The self-masking shadow group (`islandMask` `layer.effect`) may need its shadow disabled on the bottom edge in frame mode (cf. connected-overlay shadow clipping in `docs/ui/motion-and-shapes.md` §6.3).
4. **`baseTransparency` interaction** — the whole `shellBackground` Item has `opacity: MatusConfig.baseTransparency`. The peninsula and dock merge must still look correct under transparency (both shapes are inside the same opacity group, so this should be fine — verify).
5. **Fullscreen + auto-hide interplay** — `barExpansion` is gated on `barRevealProgress`, so an auto-hiding bar retracts the peninsula. Confirm the frame ring returns to uniform `baseThickness` when the bar is hidden, and that fullscreen hover still works on the top edge.

---

## File Impact Summary

| File | Action | Phase |
|---|---|---|
| `Modules/UnifiedShell/ScreenFrameContent.qml` | **MODIFY** — per-side thickness, peninsula, maskRect, dock bg reposition | 1, 2 |
| `Modules/UnifiedShell/DrawersContent.qml` | likely no change (verify content alignment) | 2 |
| `Core/MatusConfig.qml` | rename `flat` → `float` (optional) | 3 |
| `Modules/UnifiedShell/BarContent.qml` | `_isFlat` → `_isFloat` (optional) | 3 |
| `docs/architecture/bar-panels.md` | update §1.1 + config schema | 3 |

---

## Verification Checklist

- [ ] Frame ring deforms: top edge drops to wrap a hugging bar; bar reads as one piece with the frame.
- [ ] Waterdrop peninsula looks acceptable (or fallback applied).
- [ ] Flat mode unchanged (still a floating capsule).
- [ ] Auto-hide bar retracts the peninsula; frame returns to uniform thickness.
- [ ] Fullscreen: frame fades; hovering bar/dock restores the ring + peninsula.
- [ ] Dock buttons sit flush at the bottom of the dock background (no gap).
- [ ] Dock jelly tails merge into the frame ring (no off-screen trailing, no seam).
- [ ] Dock reveal slide animation intact (bg + content move together).
- [ ] `baseTransparency` blur still seamless across bar + frame + dock.
- [ ] `./scripts/check.sh` passes (no new convention violations).
