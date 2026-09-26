# Plan: Fragment-Shader Conversion — Only What's Worth Fragging

`Keywords: frag, ShaderEffect, SDF, FBO, layer.enabled, MultiEffect, maskSource, frameMask, MatusConcavedRect, SdfMaskEffect, snipdim, premultiplied, plan`

Status: in progress — Tier 1 & Tier 2 complete (`framering.frag.qsb`, `concavedrect.frag.qsb`).
Scope: `Shaders/frag/`, `Modules/UnifiedShell/ShellBackgrounds.qml`, `Components/Visual/MatusConcavedRect.qml`, `Components/Visual/RoundCorner.qml`, and (conditionally) warm popout mask pairs.
Origin: DankMaterialShell comparison audit + `docs/ui/advanced-masking.md`; precedent `Shaders/frag/snipdim.frag` (compiled by `scripts/internal/compile-shaders.sh`).

> **Don't implement this plan blindly.** Re-read every file it touches first; if the code has drifted, reality wins — reconcile or stop. The worth-it bar in §2 is the point of this document: if a proposed conversion fails it, the answer is *no*, not "add it to the list".

---

## 1. Why frag, and when

`layer.enabled: true` + `MultiEffect` masking allocates an offscreen FBO, renders the subtree into it, and samples it back. Three situations make a fragment shader strictly better:

1. **The FBO is large and/or permanent** (full-screen mask sources) — VRAM reclaimed, fewer render targets for the compositor to track.
2. **The geometry re-tessellates every frame during animation** (path-based shapes, mask textures recaptured per frame) — a shader turns this into uniform updates. This is the recorded rationale for `snipdim.frag`: *"their mask-source FBOs re-render every frame during high-frequency drags."*
3. **Multiple primitives fake one silhouette** with AA-overlap/bleed hacks — one SDF is seamless by construction.

If none of these apply, the FBO is small and static — the conversion is churn, not optimization. That filter is what keeps this plan out of over-engineering territory.

## 2. The not-worth-it list (read before proposing more)

These came up during the audit and are **deliberately excluded**:

| Site | Why not |
|---|---|
| `shellBackground` composite (`ShellBackgrounds.qml`) | Load-bearing: the flattened FBO *is* Hyprland's blur unit and the shadow silhouette (`advanced-masking.md` §1 — "mandatory, must stay true at all times"). A shader cannot replace a compositor-side blur sample. |
| `MatusFadeEffect` / edge-fade flickables | True alpha fades over transparent surfaces require the content as a texture; overlay quads can only fade toward a solid color. Content FBO is the theoretical floor. |
| `PixelClock` punch/face tiles (6 layers) | Mask-source pattern; re-captures only when a glyph changes (~1/min). Kilobytes of FBO. |
| Widget-scale mask pairs (battery body, bar clock notch, play/shape buttons) | Tiny static FBOs, no measurable per-frame cost. Convert opportunistically *only if* §4's shared shader already exists and the swap is mechanical — never as dedicated work. |
| Image-content FBOs (MediaPlayer album art, WallpaperPicker thumbs, LockscreenSurface) | Arbitrary content must be texturized before any shader can mask it; only their mask-source FBOs are reclaimable (see §5). |
| Audio visualisers | Already the sanctioned 1px-GPU-texture + `ShaderEffect` pipeline (`docs/architecture/zesis-optimizations.md`). |
| `OsIcon` TintEffect | Trivial, ephemeral, nothing to reclaim. |

## 3. Tier 1 — `frameMask` (the only site that matters on its own)

**Current** (`Modules/UnifiedShell/ShellBackgrounds.qml`, `frameFill` + `frameMask`): a screen-sized invisible mask FBO allocated **permanently on every monitor**, consumed by an inverted `MultiEffect` on a screen-sized layered fill. The waterdrop notch rect inside the mask animates its height with `barRevealProgress`, so the full-screen mask texture **re-captures every frame of every bar reveal** — the exact anti-pattern `snipdim.frag` exists to avoid.

**Target:** delete both items. One fullscreen `ShaderEffect` (no `layer.enabled` — it is its own material):

- Uniforms: frame color, per-edge thickness (vec4), inner corner radius, notch width/height/active, `hasBar`/mode gates.
- SDF: rounded-rect hole (per-corner radius) minus rounded notch rect; ring alpha = inside(outline), `smoothstep` + `fwidth` AA; inverted-mask semantics preserved.
- Notch animation becomes a scalar uniform per frame — zero texture recapture.

**Reclaims:** two full-screen RGBA8 FBOs per monitor (~28MB at 1440p, ~66MB at 4K, dual-monitor) plus per-frame recapture during reveals.

**Acceptance:**
- `ShellBackgrounds.qml` static `layer.enabled: true` count drops 3 → 1 (only `shellBackground` remains).
- Frame ring, waterdrop notch, and hugging modes visually identical at corners under Hyprland blur — check the gotchas: premultiplied alpha output (`blending: true`), no white fringing (`gotchas.md` §7), and never gate the shader's geometry inputs via `visible` — use zero-dimension/uniform 0 semantics like the current notch rect does.
- Bar reveal on waterdrop mode stays smooth at 1440p (uniform-only morph).

## 4. Tier 2 — `MatusConcavedRect` internals → one SDF quad

**Current** (`Components/Visual/MatusConcavedRect.qml`): `ClippingRectangle` body + `Repeater` of `RoundCorner` (`Shape { CurveRenderer }` path arcs), with **1px horizontal bleed "for fillet AA overlap" and 2px vertical bleed for frame connection** — seam workarounds for a multi-primitive silhouette. All four consumers (`BarBackground`, `DrawerBackground`, `DockPreviewBackground`, `BarPopoutBackground`) sit inside the `shellBackground` composite and their geometry animates during bar morphs and popout curtain opens — i.e. path re-tessellation per morph frame today.

**Target:** keep the file and its public API exactly (`color`, per-corner radii, `bodyX/Y/W/H`, `fillets` array, `connect*` flags); replace internals with a single `ShaderEffect`:

- SDF: rounded box (per-corner radii) unioned with each fillet's scoop region (quarter-plate at the corner minus quarter-disc — standard construction, `fwidth` AA).
- The AA-overlap bleed hack dies (single silhouette); the frame-connection bleed becomes an explicit sub-pixel expansion uniform only if edge-adjacency testing against the bar body shows a seam.
- Fillet spec maps to packed uniform arrays (position + size + corner enum), capped at a small N (consumers use ≤4 today).

**Reclaims:** per-morph-frame path tessellation and clip-geometry regen across the four background modules; ~6 nodes per instance → 1; simpler code (the bleed conventions are deleted, not hidden).

**Acceptance:** `check.sh` green; all four background modules pixel-stable during CC popout open/close, bar reveal, and hugging/waterdrop morphs; `MatusConcavedRect` API unchanged (existing call sites compile untouched); `RoundCorner` remains for any standalone fillet use outside this component.

## 5. Tier 3 (conditional) — shared `SdfMaskEffect` for the big warm-popout masks

Only after §3/§4 exist (they amortize the shader core): a small reusable `layer.effect: ShaderEffect` — uniform rect + per-corner radii + invert + AA — replacing `MultiEffect { maskEnabled, maskSource }` **and deleting the invisible mask-source item** for the larger warm panels (MediaPlayer / HomeClock artwork masks, popout-scale). MultiEffect's `maskThresholdMin`/`maskSpreadAtMin` semantics replicate exactly with `smoothstep`.

**Deliberately out of Tier 3:** every widget-scale mask pair (§2). Revisit a broad rollout only if a profiler ever shows texture-sample cost from them — that is a YAGNI trigger, not an invitation.

## 6. Shared infrastructure (exists — do not rebuild)

- Pipeline: `Shaders/frag/*.frag` → `scripts/internal/compile-shaders.sh` → `.frag.qsb`, consumed via `ShaderEffect { fragmentShader: Qt.resolvedUrl(...) }` — same as `snipdim.frag`, `MatusRipple`, `MatusWaveSlider`.
- Premultiplied-alpha output + `blending: true` rules; `fwidth` analytic AA; opaque-colors-only inside the composite — all documented in `advanced-masking.md` / `gotchas.md` §7. Follow them; the white-fringe artifact is one wrong alpha mode away.
- One SDF core (rounded box + quarter-circle ops) is shared by §3/§4/§5 — implement once in GLSL, copy into each `.frag` (QSB has no includes; keep the core comment-tagged so copies stay in sync).

## 7. Verification protocol

1. Before each tier: re-read the touched files; run `./scripts/dev/check.sh` (and `fix.sh` first if it complains).
2. Visual regression is the primary gate — these sites exist to look seamless under Hyprland blur. Manually verify: frame ring corners, waterdrop reveal, hugging dock morph, popout curtain open/close, lock screen, wallpaper picker thumbs (Tier 3).
3. Optional deep check: renderdoc frame capture — `layer.enabled` render targets in the `matushell:shell` surface should drop from ~4 to 2 after Tier 1 (composite + fade effects), with no new full-screen FBOs.
4. `MatusLogger` for any new logging; never `console.*`. Never run `test-shortcuts.sh` — user tests manually.

## 8. Effort & risk summary

| Tier | Diff size | Risk | Payoff |
|---|---|---|---|
| 1. frameMask | ~60-line frag + ~40-line QML swap | Low (semantics well-understood, precedent exists) | Two full-screen FBOs per monitor + reveal recapture — the only standalone win |
| 2. ConcavedRect | ~80-line frag + internals swap, API preserved | Low-medium (corner AA vs. Shape parity needs visual iteration) | Morph-frame CPU, deleted bleed hacks, simpler component |
| 3. SdfMaskEffect | ~50-line shared wrapper + N call-site swaps | Low | Popout-scale mask FBOs; strictly conditional on 1–2 landing first |

Skipped by design: everything in §2. If a future change makes one of them hot (large, animated, or seam-prone), it re-enters via the §1 filter — not by momentum.
