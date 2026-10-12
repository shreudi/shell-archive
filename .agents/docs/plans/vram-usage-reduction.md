# Matushell VRAM Usage Reduction Plan

<!--
Agent Navigation Card:
- Domain: GPU/VRAM reduction — animated wallpaper decode path, background widgets (glass/blur/visualiser), blur/shadow stack
- Status: PLAN ONLY — written from a one-time investigation snapshot; every file/line reference must be re-verified against the live codebase before any change
- Measurement Context: NVIDIA GPU, 1080p @1x, single monitor, nvidia-smi/nvtop deltas reported by the user
- Primary References: .agents/docs/constraints/performance.md, .agents/docs/ui/advanced-masking.md, .agents/docs/architecture/unified-shell.md
- Related Code (approximate, verify first): quickshell/Services/MatusWallpaperService.qml, quickshell/Modules/Background/Wallpaper/*, quickshell/Modules/Background/BackgroundWidgets/*, quickshell/Components/Visual/MatusDitherBlur.qml, backend/internal/matugen/animated.go, backend/internal/matugen/playable.go
- Relevant Skills: prime, code-structure, frontend-design, refactor-readability, code-review, docs-writer
-->

## 0. READ THIS FIRST — Plan Validity Warning

> **THIS DOCUMENT IS A PLAN, NOT A DESCRIPTION OF THE CODEBASE.**
>
> It was produced from an investigation snapshot. Since then the code may have changed: files may have moved, mechanisms may have been refactored, optimizations below may already be implemented, and prior assumptions may have been outright wrong.
>
> **Mandatory for every implementing agent, before ANY change:**
> 1. Load the relevant skills and read `.agents/docs/constraints/performance.md` + `.agents/docs/constraints/gotchas.md` (mandatory per `AGENTS.md`), plus any doc whose domain you touch.
> 2. Re-read every file listed in the phase you are executing and **verify each "Current State" assertion yourself**. Line numbers in this plan are approximate and will have drifted.
> 3. If reality contradicts this plan (mechanism gone, already fixed, renamed), **stop and report the drift** — update this document or ask the user. Never force a stale plan onto evolved code.
> 4. One fix per commit, isolated and revertable. Run `make qml-lint` after QML changes, `make test` after Go changes. Use `MatusLogger`, never `console.log`.
> 5. **VRAM numbers are measured by the user, manually.** The agent never measures VRAM, never restarts the session, and NEVER runs `scripts/dev/test-shortcuts.sh`.

### Measured baseline (user-reported, NVIDIA, 1080p@1x)

| Configuration | VRAM |
| --- | --- |
| wallpaper + normal shell (bar/dock/drawer) | 278 MiB |
| + background blur + shadow | 288 MiB |
| all bg widgets removed | 243 MiB |
| all bg widgets added (blur & material styles) | 315 MiB |
| bg widgets glass style | 340 MiB |
| + animated wallpaper auto (1920@60 proxy) | 640 MiB |
| + animated wallpaper quality (original file, uncapped) | 910 MiB |
| + animated wallpaper performance (1280@30 proxy) | 512 MiB |

### Cost model (the unit of account)

Every scene-graph texture costs `width × height × 4` bytes (RGBA8) at **physical** pixels. At 1080p one full-screen buffer ≈ **7.9 MiB**; window swapchains are 2–4 buffers. `layer.enabled` FBOs, MultiEffect internal textures (mip chain + ping-pong), and `Image` textures all follow this formula. On NVIDIA, `nvidia-smi` per-process numbers include a driver/context floor (often 100–300 MiB) and can double-count dma-bufs — a large part of the 278 MiB baseline is likely **uncontrollable**; only measure and optimize *deltas*.

---

## 1. Investigation Findings (attribution snapshot — re-verify)

| Δ | Attribution | Code path (approx.) |
| --- | --- | --- |
| +10 MiB blur+shadow | Mostly the client-side MultiEffect **shadow pass FBO** on the shell background (screen-sized); Hyprland blur itself lands in the compositor's process on NVIDIA | `ShellBackgrounds.qml` (`shellBackground` layer + MultiEffect shadow) |
| +72 MiB bgwidgets | Full-screen bottom-layer window + swapchain, **full-screen visualiser ShaderEffect** (~7.9 MiB, repaints at cava rate), per-widget FBO stacks + per-widget cached wallpaper images | `BackgroundWidgets.qml`, `BackgroundVisualiser.qml`, `MatusDitherBlur.qml` |
| +25 MiB glass style | Live MultiEffect blur chain per widget kept **permanently dirty by an infinite ambient `RotationAnimation`** — nothing ever settles | `CookieClock.qml` (`ambientRotation`), same pattern likely in other glass widgets |
| quality 910 / auto 640 / perf 512 | QtMultimedia **FFmpeg backend** (no zero-copy): decoded frames become VRAM textures at *decode* resolution. `quality` = cap 0 → original file uncapped; `auto` = 1920@60; `performance` = 1280@30 | `MatusWallpaperService.qml` `animatedCaps()`, `backend/internal/matugen/animated.go` |

**Already optimal by design — do not touch:** the single-surface unified shell, the permanent `shellBackground` layer FBO stack (it *is* the blur/mask unit per `advanced-masking.md`), reservation windows (thin strips), adaptiveshadow (plain gradient, no FBO), visualiser idle-unload on silence, fullscreen/eco/locked wallpaper unload gates.

---

## 2. Fix Hierarchy

### Tier 1 — Do now (high value, low risk, small diffs)

| ID | Fix | Expected saving | Risk |
| --- | --- | --- | --- |
| **T1.1** | Clamp `quality` animated-wallpaper mode (cap 0 → screen physical resolution, keep original fps) | **−200…−300 MiB** on >1080p sources; ≈0 visual difference (output is the screen anyway) | Low |
| **T1.2** | Force 8-bit `yuv420p` in the daemon proxy transcode | −0…−200 MiB (10-bit sources double per-frame cost) | Low |
| **T1.3** | Pause the glass **ambient rotation** when idle (settle after N seconds of no interaction / when no popout open), don't remove it | −10…−25 MiB + stops continuous GPU churn | Low-Med (visual check needed) |
| **T1.4** | Clamp the visualiser ShaderEffect to its actual region instead of full screen height | −4…−8 MiB | Med (visual design intent must be confirmed) |

### Tier 2 — Optional improvements (do only if user approves after Tier 1 results)

| ID | Fix | Expected saving | Risk |
| --- | --- | --- | --- |
| **T2.1** | Deduplicate/share the cached wallpaper backdrop textures across glass/blur widgets (currently one half-screen image per widget, `cache: true`) | −2…−6 MiB per extra widget | Med (needs a shared texture provider or singleton image) |
| **T2.2** | Release the poster `Image` while video is actively playing (currently opacity 0 but texture retained) | −4…−8 MiB during playback | Low-Med (handoff flicker risk) |
| **T2.3** | Make the 1.07× parallax overscan decode-exact or configurable | −1…−2 MiB | Low (visual tradeoff) |
| **T2.4** | Document/config-only: Hyprland `blur { passes, size }` tuning guidance | −2…−10 MiB (compositor-side) | None |

### Tier 3 — Most likely skipped, stated for completeness

| ID | Fix | Why likely skipped |
| --- | --- | --- |
| **T3.1** | Replace in-shell QML video with an external mpv wallpaper client (`--vo=dmabuf-wayland --hwdec=auto`, mpvpaper-style) — zero-copy scanout, −300…−500 MiB at 4K | Architecture change; moves video out of the shell process; breaks the integrated wallpaper lifecycle (matugen, picker, transitions). Only revisit if 4K animated usage becomes primary |
| **T3.2** | Shrink the `shellBackground` screen-sized FBO stack via fixed-max bounding boxes | Conflicts with the documented seam-free masking contract (`advanced-masking.md`); bar morph animations would need rework; saving ≈ 15–30 MiB for high regression risk |
| **T3.3** | Consolidate reservation windows | Already thin strips; negligible MiB |
| **T3.4** | Wallpaper preview stack churn (superseded layers linger ≤6 s during carousel preview) | Transient, only during active previewing |

---

## 3. Phases (each phase is one delegatable unit of work)

### Phase 0 — Preflight: verify the codebase against this plan *(mandatory, every delegation)*

**Entry condition:** fresh agent session.
**Tasks:**
1. Load skills: `prime`, `code-structure`, `frontend-design`, `refactor-readability`. Read `.agents/docs/constraints/performance.md`, `.agents/docs/constraints/gotchas.md`, `.agents/docs/ui/advanced-masking.md`.
2. Verify each assertion (report PASS/DRIFT per item, do not fix yet):
   - `quickshell/Services/MatusWallpaperService.qml`: `animatedCaps()` exists; `quality` mode uses cap 0 (uncapped original); `auto` = {cap 1920, fps 60}; `performance` = {cap 1280, fps 30, eco}.
   - `quickshell/Modules/Background/Wallpaper/AnimatedWallpaperLayer.qml`: uses `MediaPlayer` + `VideoOutput`; poster `Image` stays loaded (opacity 0) while `mediaActive`.
   - `quickshell/Modules/Background/BackgroundWidgets/`: grep for `ambientRotation` / infinite `RotationAnimation` — list **every** widget that has it (known: CookieClock glass + blur styles).
   - `quickshell/Modules/Background/BackgroundWidgets/Visualiser/BackgroundVisualiser.qml`: ShaderEffect sized `fullscreenHeight` (full canvas width × full screen height).
   - `quickshell/Components/Visual/MatusDitherBlur.qml`: hidden wallpaper `Image` at half screen res with `cache: true`.
   - `backend/internal/matugen/animated.go` + `playable.go`: transcode scale caps long side; note current pixel-format handling (is 10-bit passed through?).
   - `quickshell/Modules/UnifiedShell/ShellBackgrounds.qml`: `shellBackground` `layer.enabled: true` is **permanent by design** (marker: do not touch).
**Exit criteria:** verification table reported to the user; plan updated where drift found; explicit user go-ahead for Phase 2.

### Phase 1 — Measurement baseline (user-manual, agent prepares only)

1. Agent writes a short measurement checklist into the phase report (fresh login before each measurement; same wallpaper file for all runs; record: config → MiB via `nvidia-smi`/`nvtop`).
2. Matrix to record: `quality` before/after T1.1 · a 10-bit source before/after T1.2 · glass idle 30 s before/after T1.3 · visualiser on before/after T1.4 · static baseline unchanged.
3. **The user runs all measurements.** Agent does nothing here beyond writing the checklist.

### Phase 2 — Tier 1 implementation (one commit per fix)

For each fix: re-read the target file first (Phase 0 assertions), implement the smallest diff, `make qml-lint` (QML) / `make test` + `make vet` (Go), then hand to the user for manual measurement before proceeding to the next fix.

- **T1.1 `quality` clamp** — in `animatedCaps()`: `quality: {cap: <screen physical long side>, fps: 0, eco: false, live: true}`. Verify `cap` semantics in the daemon (`animated.go` `scaleArg`: caps long side, never upscales) so a 1080p source is untouched. Keep `fps: 0` = no fps cap (that is what still distinguishes quality from auto's 60). Confirm the Hub/Wallpaper settings copy still describes the mode honestly ("matches screen resolution").
- **T1.2 8-bit proxy** — in the daemon transcode: force `-pix_fmt yuv420p` (or reject/pass-through-decision for already-8-bit files to avoid useless re-encodes). Table-driven test for the new arg construction. Respect the daemon rules: no cross-package reach-ins, log via `internal/logger`.
- **T1.3 ambient rotation idle settle** — stop (not remove) the rotation after a configurable settle period (e.g. 10–20 s) or when the shell is idle (`MatusIdleService` if it already exposes a suitable signal — check, don't invent). Restart on interaction/config change. Ensure per-frame FBO churn actually stops when settled (verify no other infinite animation in the same style stack — check `ResourcesWidget`, `WeatherPill`, and any other glass widget found in Phase 0).
- **T1.4 visualiser region clamp** — set the ShaderEffect's height to the actual visualiser band (bar-anchored region) instead of full screen height. **First confirm visual intent**: if the design is "bars rise from the bottom edge and fade upward", clamp to a fixed max band (e.g. `200 * Theming.paddingMultiplier`) with the shader's own vertical falloff handling the rest. Get user confirmation on the visual result.
- Update this plan file: mark each fix `[x]` with the commit hash after user-measured confirmation.

**Exit criteria:** all four fixes committed individually, lint/tests green, user-measured deltas recorded in the table below.

| Fix | Predicted | Measured | Kept? |
| --- | --- | --- | --- |
| T1.1 | −200…−300 MiB (4K source) | | |
| T1.2 | −0…−200 MiB (10-bit source) | | |
| T1.3 | −10…−25 MiB | | |
| T1.4 | −4…−8 MiB | | |

### Phase 3 — Regression review (agent)

Run the `code-review` skill over the Phase 2 commits. Specifically check: no `layer.enabled` removed from the shell background stack, no `_`-prefixed names introduced, config keys documented, no debug logging left, `MatusLogger.debug` still `false`. Report; fix findings; re-measure only if code changed.

### Phase 4 — Tier 2 (optional; only on explicit user approval with Phase 2 numbers on the table)

Execute T2.1 → T2.4 in that order, same discipline (one commit per fix, user measures between). Stop after any fix whose measured delta is < 2 MiB and report — diminishing returns likely.

### Phase 5 — Tier 3 decision gate (planning only, no implementation from this plan)

T3.1 (mpv daemon) and T3.2 (background FBO shrink) each require their own investigation + plan document before any work. Do **not** implement them from this document.

---

## 4. Rollback & Safety

- Every fix is an isolated commit → `git revert <hash>` restores instantly.
- T1.1/T1.2 are behavior changes to wallpaper playback: if the user reports quality loss or proxy churn, revert and re-plan (the daemon proxy cache may need invalidation — check `maxPlayableCacheBytes` handling when changing transcode args).
- T1.3 must be config-tunable if the settle behavior annoys the user; the rotation itself stays (aesthetic contract).
- Never leave temporary debug logging; never reset `MatusLogger.debug` to `true` in committed code.
