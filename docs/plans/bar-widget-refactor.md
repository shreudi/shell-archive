# Plan: Bar Widget Refactor — Reusable Components & Structured Containering

Status: approved for implementation, not started.
Scope: `Modules/Bar/Widgets/`, `Modules/Bar/Components/`, `Modules/Bar/BarContent.qml`, `Core/MatusConfig.qml`, Hub settings pages, related docs.
Owner decisions locked in research interview (see §4). No material-mode rendering — only the inert axis for it.

---

## 0. MANDATORY: Cross-reference protocol (read before ANY edit)

**Never implement this plan blindly.** Every phase starts with re-grounding in (a) the current code and (b) the end4 reference source. The plan below was written from verified source reads, but code drifts — verify at implementation time.

Before each phase:

1. **Re-read the current state** of every file the phase touches. If reality differs from this plan, STOP and reconcile with the user (or adapt the plan) — reality wins.
2. **Re-read the end4 reference** for the mechanism being ported (paths in §3). If a local clone is missing or stale:
   ```bash
   npx opensrc fetch https://github.com/pctrade/end4-pC
   # clone lands at ~/.opensrc/repos/github.com/pctrade/end4-pC/main
   ```
   Always refetch before relying on it. Note: opensrc clones have **no `.git` history** — do not attempt git-log archaeology.
3. **Read local docs first** (project rule): `docs/architecture/bar-panels.md`, `docs/ui/components.md` (§1 bar shells, §5.1 BarPopout), `docs/ui/design-tokens.md`, `docs/constraints/performance.md`, `docs/constraints/gotchas.md`, and skills `.pi/skills/code-structure/SKILL.md`, `.pi/skills/frontend-design/SKILL.md`, `.pi/skills/refactor-readability/SKILL.md`. Their rules are authoritative.
4. **After each phase**: `./scripts/dev/check.sh` must pass (run `./scripts/dev/fix.sh` first if formatting complains). **Never run `scripts/dev/test-shortcuts.sh` yourself — the user runs and tests manually.** Always use `MatusLogger`, never `console.*`.

---

## 1. Goal

Turn `Modules/Bar/Widgets/` from 20 bespoke one-off files into widgets built on a small set of **reusable components with a structured containering system**:

- one **chrome** component owning background/hover/press/ripple,
- one **group container** wrapping every widget slot with visual group modes (`pills / grouped / segmented / none`),
- a **per-widget style enum** (`auto / pill / none`) plus inert **default/material variant Component slots** so a future per-widget material mode can be added as a container concern instead of 40 widgets re-declaring an `isMaterial` property (the end4 mistake we deliberately improve on).

Default appearance after the refactor must be **pixel-identical to today** (group style `pills`).

## 2. Verified current state (matushell)

### 2.1 Widget inventory (`Modules/Bar/Widgets/`)

| Widget | LOC | Current shell | Notes |
|---|---|---|---|
| Clock.qml | 409 | MatusBarWidget | 3 forms via `MatusConfig.bar.clock.style`; popout → Dashboard |
| Workspaces.qml | 173 | bare Item | hosts MaterialWorkspaces; WorkspacesWheel.js helper |
| MaterialWorkspaces.qml | 273 | bare Item | ListView+ScriptModel, MaterialShape |
| SystemMonitor.qml | 354 | MatusBarWidget | rings; `bar.monitors.*` config; popout |
| Weather.qml | 127 | MatusBarWidget | custom asymmetric pill bg, hover-shape morph |
| AudioVisualiser.qml | 94 | MatusBarPillWidget (`chromeVisible:false` mode) | cava bars |
| MediaPlayer.qml | 71 | MatusBarPillWidget | popout |
| ControlCenterToggle.qml | 298 | **bare Item, hand-rolled two pills** with seam radii | popout |
| PowerProfileToggle.qml | 399 | **bare Item, hand-rolled two pills** with ChromeOS seam radii | popout |
| SystemTray.qml | 285 | bare Item, own icon row | imports `qs.Modules.Bar.Popout.SystemTray` directly |
| OsIcon.qml | 78 | MatusBarWidget | → Launcher drawer |
| ColorPicker.qml | 49 | MatusBarIconWidget | hyprpicker Process |
| NotificationToggle.qml | 48 | **raw MatusIconButton** (duplicates icon-widget preset values) | badge, popout |
| SettingsToggle.qml | 17 | **raw MatusIconButton** (same duplication) | → Hub |
| IdleToggle.qml | 9 | MatusBarIconWidget | |
| ThemeToggle.qml | 8 | MatusBarIconWidget | |
| PowerMenuToggle.qml | 8 | MatusBarIconWidget | |
| WallpaperToggle.qml | 8 | MatusBarIconWidget | |
| DotSpacer.qml | 12 | Rectangle | 6px dot separator |
| VerticalSpacer.qml | 9 | Rectangle | 1px line |

De-facto tiers: icon-style, pill/info-style, complex/two-pill bespoke, spacers.

### 2.2 Shell components (`Modules/Bar/Components/`)

- `MatusBarWidget.qml` (31 L): MouseArea root, `default alias contentData` → plain Item slot, `padH`, implicit size from `childrenRect`. No signals beyond MouseArea's.
- `MatusBarPillWidget.qml` (82 L): **independent Item, not a real subclass** despite its docstring claiming the family — duplicates `padH`/hover logic. API: `contentData` → inner RowLayout, `chromeVisible`, `signal clicked`, `signal pressed(real mouseX, real mouseY)`. Owns bg rect (`radiusPill`, `surfaceContainer` × `MatusConfig.appearance.layerTransparency`), hover overlay (`MatusBarColorAnimation`), `MatusRipple`, internal MouseArea, `implicitHeight: Theming.barPillHeight`.
- `MatusBarIconWidget.qml` (17 L): `MatusIconButton` preset (cookie shape morph, primary-tinted bg/hover).
- `MatusBarSection.qml` (98 L): Repeater of `WidgetLoader`s; duck-typed `bar` contract (`isWidgetVisible(id)`, `getWidgetUrl(id)`); `pinCenterWidget: true` splits left/right halves around a `middleLoader` for center pinning.
- `MatusBarColorAnimation.qml` (9 L): shared ColorAnimation preset.

Known debt this refactor removes: Pill/Widget duplication, SettingsToggle/NotificationToggle preset duplication, CC/PowerProfile hand-rolled seam radii with zero shared code.

### 2.3 Hosting & config

- `BarContent.qml` (246 L): three `MatusBarSection`s (left / middle with `pinCenterWidget` / right). `getWidgetUrl(widgetId)` = `"Widgets/" + capitalize(id) + ".qml"` — **load-bearing filename contract**. `isWidgetVisible(id)` switch (powerProfileToggle, themeToggle, audioVisualiser hardware gates). Layout arrays: `Core/MatusConfig.qml` ~L140 — `bar.leftLayout/middleLayout/rightLayout` (ID strings). Per-widget options today are flat bespoke sub-objects: `bar.clock.*`, `bar.monitors.*`, `bar.tray*`, `visualiser.pillEnabled`.
- Backgrounds (`BarBackground.qml`, hosted in ShellBackgrounds z1): float / waterdrop / hugging — untouched by this plan.

### 2.4 Non-negotiable contracts (do NOT break — verify each still holds after every phase)

1. `MatusOverlays.toggleX(anchorWidget, …)` — the widget **Item itself** is the popout anchor payload; `BarPopout.computeTargetX` maps `anchorWidget` via `QsWindow.mapFromItem`. Group wrapping changes widget geometry — re-verify popout centering per widget after Phase 2/3.
2. `ShellMask.qml` consumes `BarContent.contentHitbox` / `hoverHitbox` / `bottomHoverHitbox` — hitboxes derive from real geometry; keep the aliases intact.
3. `getWidgetUrl` capitalized-filename contract + the `qs.Modules.Bar.Widgets as BarWidgets` scanner anchor import in BarContent.
4. `MatusBarSection` duck-typed `bar` contract and `pinCenterWidget` zero-width-section centering.
5. Sizing tokens: `Theming.barHeight/barPillHeight/barPadding/iconCircleSize/radiusPill` — hardcoded base × `Theming.*Multiplier` rule (design-tokens doc).

## 3. Verified end4-pC reference anatomy

Repo: `~/.opensrc/repos/github.com/pctrade/end4-pC/main`. Read these before porting anything:

- `modules/ii/bar/BarGroup.qml` — the group container. Key verified logic:
  - `fullRadius = height/2`; `midRadius = isSegmented ? 0 : <small rounding>`; inner edges of merged runs get `midRadius`, outer edges keep `fullRadius` (per-corner radius ternaries, quote in file).
  - Background color ternary chain: material opt-out → transparent mode → Islands/segmented variants → resolved group color.
  - `segmented` adds 1px border (`colLayer0Border`); `separated` forces full radius on all corners.
  - `padding` collapses to 0 for material non-pill widgets.
- `modules/ii/bar/BarContent.qml` — **one BarGroup per widget slot** (Repeater delegate); visual merging is purely **inter-group spacing**: `borderless === "transparent" ? -7 : "segmented" ? -1 : 2` — negative spacing + seam radii = merged pill illusion. Divisor is an ordinary widget participating in merging.
- `modules/common/widgets/BarWidgetSwitcher[Area].qml` — the variant-scaffold pattern: root holds four `property Component` slots (`colDefault / colMaterial / rowDefault / rowMaterial`), four Loaders resolve orientation × material.
- Per-widget material control (fork-only; upstream has none): global `bar.cornerStyle === 3`, per-widget **opt-out** via `shouldPaintMaterialPill` blacklist (BarContent.qml ~L55) + per-widget container-color map (`getMaterialPillColor`, ~L63: media→secondaryContainer, resources→tertiaryContainer…). Widgets self-branch on `isMaterial` and swap whole layouts via the switcher slots.

**Translation table end4 → matushell** (this plan renames deliberately):

| end4 (`borderless`) | matushell `bar.groupStyle` | Meaning |
|---|---|---|
| `separated` | `pills` (**default**, today's look) | each widget its own full-radius floating pill |
| `pills` (connected segments) | `grouped` | adjacent widgets merge into one pill via seam radii + near-zero/negative spacing |
| `segmented` | `segmented` | connected boxed segments, 0 seam radius, 1px border |
| `transparent` | `none` | no chrome, hover-only feedback, tight spacing |

## 4. Locked design decisions (user-approved — do not relitigate)

1. **Container**: end4-style group container wrapping every widget slot, 4 modes per table above. Bespoke two-pill widgets migrate onto it.
2. **Style axis (inert)**: per-widget `style` enum (`auto / pill / none` — `auto` follows `bar.groupStyle`) + optional default/material variant Component slots (BarWidgetSwitcher pattern). No material rendering; axis exists and is inert.
3. **Config**: keep `leftLayout/middleLayout/rightLayout` arrays; introduce structured `bar.widgets.<id>` sub-object map replacing bespoke keys, with migration for existing user configs.
4. **Shells**: one chrome container + thin presets, module-local in `Modules/Bar/Components/`.

## 5. Target architecture

All new components in `Modules/Bar/Components/` (module-local per code-structure skill — bar shells are module-scoped by design; they read `MatusConfig`, which global Components must not).

### 5.1 `MatusBarChrome` (new) — the one chrome owner

Owns exactly what `MatusBarPillWidget` owns today (bg rect, hover/press overlay + `MatusBarColorAnimation`, `MatusRipple`, `MatusConfig.appearance.layerTransparency` read), but **parameterized** so both per-widget pills and group containers reuse it:

- `// --- Public API ---`: `chromeVisible: bool`, `radius: real` (per-corner if needed via four radius properties — group seams require asymmetric corners), `bgColor`, `hoverable: bool`, `pressed()`/`released()` hooks or the MouseArea stays outside — pick the composition that keeps chrome dumb (visuals only) and lets Pill and Group own their own MouseAreas. Follow the simplest split that avoids duplicated hover math; reference `MatusBarPillWidget.qml` current internals and end4's separation of BarGroup (visuals) from widget MouseAreas (input).

### 5.2 `MatusBarGroup` (new) — the container

Wraps **every** widget slot. Adapted from end4 `BarGroup.qml` (§3 paths — read it first), matushell-idiomatized per refactor-readability skill:

- `// --- Public API ---`:
  - `widgetStyle: string` — resolved per-widget enum: `"auto" | "pill" | "none"` (threaded from widget/config; `auto` → follow `MatusConfig.bar.groupStyle`).
  - `positionIndex: int`, `positionCount: int` — for seam-radius computation (end4's `currentIndex/totalCount`).
  - `default property alias content` — the widget Item.
  - signals forwarded from the widget's own MouseArea stay **inside the widget** — the group is not a MouseArea (end4 uses `BarWidgetSwitcherArea` per widget for clickable ones; matushell widgets already own their input).
- Behavior: per-corner radii via end4's full/mid algorithm (`pills` → all full; `grouped` → inner seams mid-radius; `segmented` → 0 seam + 1px border; `none` → transparent, no bg). Background via `MatusBarChrome`. Inter-group spacing set by the section layout from `bar.groupStyle` (end4 numbers §3 — but **verify visually**: matushell's spacing scale differs; adapt, don't copy blind).
- Default (`pills`) must render exactly today's look.

### 5.3 Thin presets (existing names, real roles)

- `MatusBarPillWidget` → becomes `MatusBarChrome` + inner RowLayout + MouseArea + `clicked`/`pressed` signals + `chromeVisible`. Kills the duplication with `MatusBarWidget`.
- `MatusBarWidget` → **absorbed**: migrate its consumers (Clock, SystemMonitor, Weather, OsIcon) onto `MatusBarPillWidget` (`chromeVisible` where they drew custom bg) or bare Item + own chrome usage; then delete `MatusBarWidget`.
- `MatusBarIconWidget` stays an `MatusIconButton` preset; migrate SettingsToggle + NotificationToggle onto it (they currently re-declare the same preset values; if they need `MatusIconButton` extras like `active`/`leapOnActiveHover`/badge, extend the preset's API instead of duplicating values).
- `MatusBarSection`, `MatusBarColorAnimation` unchanged (except Phase 2 delegate changes).

### 5.4 Widget contract (new, documented)

Every widget declares its styling intent as data instead of hand-rolled visuals:

- `style: "auto" | "pill" | "none"` (read by its `MatusBarGroup`; `chromeVisible` cases like AudioVisualiser become `style: "none"`).
- Optional variant slots for the future material mode: a small `MatusBarWidgetSwitcher` helper (Item root, `property Component defaultVariant / materialVariant`, Loader-resolved — port of end4 `BarWidgetSwitcher`, minus vertical/column axes; matushell bar is horizontal-only, **do not port the vertical axis**). Inert until material mode lands; widgets migrate onto it only where a variant would plausibly differ (start with none — just make it available and documented).

### 5.5 `BarContent` / `MatusBarSection` changes

- Section delegate chain becomes: layout ID → `MatusBarGroup` (position-aware) → widget file. `MatusBarSection` gains the inter-group spacing logic keyed off `bar.groupStyle`.
- Everything else (three sections, center pinning, visibility gates, `getWidgetUrl`) unchanged.

### 5.6 Config schema & migration

- Add `MatusConfig.bar.groupStyle: "pills"` (new key, default = today's look).
- Add `bar.widgets.<id>` JsonObject map. Initial residents: `clock` (from `bar.clock.*`), `monitors` (from `bar.monitors.*`), `tray` (from `bar.tray*`), `visualiser` (from `visualiser.pillEnabled` — decide whether it stays global or moves under `bar.widgets.audioVisualiser`; prefer moving for consistency). Later: `style` per widget.
- Migration: read-through fallback (legacy key if new key absent, one `MatusLogger.warn` deprecation line), write-through on change. Check `docs/constraints/gotchas.md` for config-file handling rules and how Hub pages write config before implementing.
- Hub settings pages reading/writing these keys must be updated in the same phase so no UI writes dead keys.

## 6. Phased order (each phase ends: compiles, `check.sh` green, default look unchanged)

- **Phase 0 — Cross-reference** (§0 protocol). Deliverable: nothing; a short note in the session confirming current state matches §2 (list any drift).
- **Phase 1 — Chrome consolidation**: introduce `MatusBarChrome`; refactor `MatusBarPillWidget` onto it; absorb `MatusBarWidget` (migrate its 4 consumers); migrate SettingsToggle/NotificationToggle onto `MatusBarIconWidget` preset. No container yet.
- **Phase 2 — Group container**: add `MatusBarGroup` + `bar.groupStyle` config; wrap all widget slots in sections; port seam-radius/spacing logic (§3 reference). Verify all four modes render sanely; `pills` default is pixel-identical; re-verify popout anchoring (contract 1) and ShellMask hitboxes (contract 2) per widget.
- **Phase 3 — Bespoke widget migration**: ControlCenterToggle and PowerProfileToggle each become **one group of two sub-widgets with a seam** (deletes their hand-rolled radii); SystemTray moves onto shared chrome; AudioVisualiser's bare mode becomes `style: "none"`.
- **Phase 4 — Config map**: `bar.widgets.<id>` + read-through migration of legacy keys + Hub settings page updates.
- **Phase 5 — Cleanup & docs**: delete dead code (`MatusBarWidget`, duplicated preset values, leftover helpers); update `docs/architecture/bar-panels.md` (§2 layout engine, §8 config schema), `docs/ui/components.md` §1 (new shell family), `docs/ui/design-tokens.md` if new tokens were added. Hand the user a manual test list (bar modes, every popout, auto-hide, waterdrop/float/hugging backgrounds).

Suggested per-phase commit boundary; do not batch phases.

## 7. Out of scope (explicitly)

- Material-mode rendering, matugen container-color mapping, any `materialVariant` content.
- Vertical bar, multi-bar/multi-screen configs.
- `Workspaces`/`MaterialWorkspaces` internals, Clock's three forms (untouched beyond shell migration), new widgets, popout system changes.

## 8. Verification checklist (final)

- [ ] `./scripts/dev/check.sh` clean repo-wide.
- [ ] Default boot visually identical to pre-refactor (user confirms; do not self-test shortcuts).
- [ ] All four `bar.groupStyle` modes render and switch live without reload artifacts.
- [ ] Every popout (CC, media, tray, notif, power profile, system monitor, dashboard, launcher, hub) opens centered on its widget in all group modes.
- [ ] Auto-hide + waterdrop/float/hugging backgrounds unaffected.
- [ ] Legacy config keys still honored after migration (read-through), Hub writes new keys.
- [ ] `grep -rn "MatusBarWidget\b"` returns nothing (component deleted) and no `console.log` added.
