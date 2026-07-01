# Plan 003: Docs accuracy pass — namespace table, signal list, doc index, collector name

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md`.
>
> **Drift check (run first)**: `git diff --stat 12c742f..HEAD -- AGENTS.md docs/ui/components.md docs/README.md docs/architecture/system-services.md`
> If any in-scope file changed since this plan was written, compare the
> "Current state" excerpts against the live code before proceeding; on a
> mismatch, treat it as a STOP condition.

## Status

- **Priority**: P2
- **Effort**: S
- **Risk**: LOW
- **Depends on**: none
- **Category**: docs
- **Planned at**: commit `12c742f`, 2026-07-01

## Why this matters

Four doc/code drifts that each cause a future contributor to write wrong code: a
namespace table that lists a namespace no panel uses and omits three that exist;
a signal-hub inventory missing `toggleLauncher()` (and an undocumented bar widget
that fires it); a docs index that orphans the canonical scanner/qmldir
reference; and an architecture page that names a Quickshell collector type the
codebase doesn't use.

## Current state

### Finding 1: Namespace table (`AGENTS.md:213-226`)

Cross-checked against `grep -rn "WlrLayershell.namespace" --include="*.qml"` plus
namespaces set via `MatusAnchoredOverlay.windowNamespace`:

- **Missing from table**: `matushell:mediaplayer` (`Modules/MediaPlayer/MediaPlayer.qml`,
  via `MatusAnchoredOverlay`), `matushell:powerprofile`
  (`Modules/PowerProfile/PowerProfile.qml:85`), and the auto-generated `:bg`
  scrim variants for both (`MatusAnchoredOverlay.qml:185` synthesizes
  `<namespace>:bg`).
- **Fictitious in table**: `matushell:lockscreen` —
  `Modules/Lockscreen/LockscreenSurface.qml` is a `WlSessionLockSurface`, not a
  `PanelWindow`. The session-lock protocol has no layer-shell namespace. No code
  sets this string anywhere.

Current table (lines 213-226):

```
| Panel | Namespace |
|-------|-----------|
| Unified Shell (bar + dock + frame ring) | `matushell:shell` |
| Space reservation (bar top + dock bottom) | `matushell:reservation` |
| Control Center (background) | `matushell:cc:bg` |
| Control Center (content) | `matushell:cc` |
| Notifications (popups) | `matushell:notifpopup` |
| Notifications (panel bg) | `matushell:notifpanel:bg` |
| Notifications (panel) | `matushell:notifpanel` |
| OSD | `matushell:osd` |
| Lockscreen | `matushell:lockscreen` |
| Screen Corners | `matushell:screencorners` |
| Settings | `matushell:settings` |
| Tray Menu | `matushell:traymenu` |
```

### Finding 2: Signal list + OsIcon widget (`docs/ui/components.md`)

Line 270 — signal list omits the 9th signal:

```
**Signals:** `toggleControlCenter()`, `toggleSettings()`, `togglePowerMenu()`, `toggleNotifications()`, `toggleMediaPlayer()`, `togglePowerProfile()`, `pickColor()`, `showTextOsd(...)`.
```

Actual `Core/MatusOverlays.qml:10-18` has 9 signals — `toggleLauncher()` (`:16`)
is missing. The widget that fires it, `Modules/Bar/Widgets/OsIcon.qml` (added in
PR #90, 123 LOC), is absent from `components.md` §1 (Bar) and from the keyword
line (`:2`).

### Finding 3: Doc index orphans (`docs/README.md`)

The directory map links 8 docs but omits two that exist (confirmed by `ls`):
- `docs/architecture/imports-and-vfs.md` — the canonical reference for the
  scanner-anchor-imports rule and no-qmldir rule, both AGENTS.md directives point
  readers here.
- `docs/ui/advanced-masking.md` — the ShaderEffectSource self-masking
  architecture doc.

### Finding 4: Collector name (`docs/architecture/system-services.md:85`)

Decision table row:

```
| Monitor Power Profile | **Process (Stream)** | `Process { command: ["gdbus", "monitor", ...]; stdout: SplitParser }` |
```

`grep -rc "StdioCollector" Services/` → 28 hits across 7 services.
`grep -rln "SplitParser" Services/` → only `MatusPowerProfileService.qml`.
The codebase standard is `StdioCollector`, not `SplitParser`.

## Repo conventions

- Docs use the format: `* [name.md](path)`, followed by `*Keywords:*` and
  `*Focus:*` lines (see existing entries in `docs/README.md`).
- The namespace table in AGENTS.md uses a Markdown table with columns
  `| Panel | Namespace |`.
- The signal list in components.md uses backtick-wrapped signal names separated
  by commas.

## Commands you will need

| Purpose | Command          | Expected on success          |
|---------|------------------|------------------------------|
| Lint    | `./scripts/check.sh` | exit 0 (sanity — docs aren't QML) |

## Scope

**In scope** (the only files you should modify):
- `AGENTS.md` (namespace table, lines ~213-226)
- `docs/ui/components.md` (signal list at `:270`; new OsIcon subsection in §1)
- `docs/README.md` (two new directory-map entries)
- `docs/architecture/system-services.md` (decision-table row at `:85`)

**Out of scope** (do NOT touch):
- Any QML/Lua/code file.
- Any other doc file.
- The `docs/ui/design-tokens.md`, `docs/ui/motion-and-shapes.md`,
  `docs/constraints/*` — all accurate.

## Git workflow

- Branch: `advisor/003-docs-accuracy`
- One commit; message: `docs: fix namespace table, signal list, doc index, collector name drift`.
- Do NOT push or open a PR unless instructed.

## Steps

### Step 1: Fix the namespace table (`AGENTS.md`)

In the Wayland namespaces table (~lines 213-226):

1. Add a row for Media Player (content + bg), modeled on the CC pairing:
   ```
   | Media Player (background) | `matushell:mediaplayer:bg` |
   | Media Player (content) | `matushell:mediaplayer` |
   ```
2. Add a row for Power Profile (content + bg):
   ```
   | Power Profile (background) | `matushell:powerprofile:bg` |
   | Power Profile (content) | `matushell:powerprofile` |
   ```
3. Replace the Lockscreen row. Change:
   ```
   | Lockscreen | `matushell:lockscreen` |
   ```
   to:
   ```
   | Lockscreen | `n/a — WlSessionLockSurface, not PanelWindow` |
   ```
   (Keeps the row findable for someone searching the table for "lockscreen" while
   accurately reflecting that it has no layer-shell namespace.)

**Verify**:
- `grep -n "matushell:mediaplayer" AGENTS.md` → ≥1 match
- `grep -n "matushell:powerprofile" AGENTS.md` → ≥1 match
- `grep -n 'WlSessionLockSurface' AGENTS.md` → 1 match (the corrected lockscreen row)

### Step 2: Add toggleLauncher() + document OsIcon (`docs/ui/components.md`)

1. On line 270, add `toggleLauncher()` to the signal list. Insert it after
   `togglePowerProfile()` and before `pickColor()`, matching the declaration
   order in `Core/MatusOverlays.qml:10-18`:
   ```
   **Signals:** `toggleControlCenter()`, `toggleSettings()`, `togglePowerMenu()`, `toggleNotifications()`, `toggleMediaPlayer()`, `togglePowerProfile()`, `toggleLauncher()`, `pickColor()`, `showTextOsd(string icon, string text)`.
   ```

2. Add a new subsection under §1 (Bar) after `MatusBarSection` (after the
   current `### 1.4 MatusBarSection` block). Read
   `Modules/Bar/Widgets/OsIcon.qml` first to confirm the details, then write:
   ```
   ### 1.5 `OsIcon`
   Bar widget that displays the OS/distro logo. Extends `MatusBarWidget`.
   *   **Modes:** Driven by `MatusConfig.osIconMode`:
       *   `"auto"` — resolves a system icon from `/etc/os-release` (`LOGO`/`ID` fields)
           via `Quickshell.iconPath()`, then tints it with `Theming.primary` using a
           `MultiEffect` alpha mask.
       *   `"custom"` — renders a full-color image from `MatusConfig.osIconPath`.
       *   Fallback — Material Symbol `dvr` glyph if no icon resolves.
   *   **Config:** `MatusConfig.osIconMode` (`"auto"` | `"custom"`),
       `MatusConfig.osIconPath` (path for custom mode; `~` expanded).
   *   **Action:** Fires `MatusOverlays.toggleLauncher()` on click.
   ```

3. Optionally add `OsIcon` to the keyword line at `:2`.

**Verify**:
- `grep -n "toggleLauncher" docs/ui/components.md` → ≥1 match
- `grep -n "OsIcon" docs/ui/components.md` → ≥1 match

### Step 3: Link the two orphaned docs (`docs/README.md`)

1. Read `docs/architecture/imports-and-vfs.md` and `docs/ui/advanced-masking.md`
   first to get their actual focus/keywords — do not guess from filenames.

2. Under **1. Architecture**, after the `drawers.md` row, add:
   ```
   *   **[imports-and-vfs.md](architecture/imports-and-vfs.md)**
       *   *Keywords:* imports, VFS, scanner, qmldir, qmlls, module not installed, anchor imports.
       *   *Focus:* How Quickshell's import-driven scanner resolves `qs.*` modules from directory paths; the anchor-import rule for dynamically-loaded modules.
   ```
   (Adjust keywords/focus if the actual content differs.)

3. Under **2. User Interface (UI)**, after `motion-and-shapes.md`, add:
   ```
   *   **[advanced-masking.md](ui/advanced-masking.md)**
       *   *Keywords:* masking, MultiEffect, ShaderEffectSource, self-masking, layer.enabled, anti-aliasing, transparent panels.
       *   *Focus:* The ShaderEffectSource self-masking architecture used by panels that must stay transparent while animating.
   ```
   (Adjust keywords/focus if the actual content differs.)

**Verify**:
- `grep -c "imports-and-vfs.md" docs/README.md` → 1
- `grep -c "advanced-masking.md" docs/README.md` → 1

### Step 4: Fix the collector name (`docs/architecture/system-services.md`)

On line 85, change the `Monitor Power Profile` row's pattern cell from
`stdout: SplitParser` to `stdout: StdioCollector`. Change:
```
| Monitor Power Profile | **Process (Stream)** | `Process { command: ["gdbus", "monitor", ...]; stdout: SplitParser }` |
```
to:
```
| Monitor Power Profile | **Process (Stream)** | `Process { command: ["gdbus", "monitor", ...]; stdout: StdioCollector { onStreamFinished: ... } }` |
```

Optionally add a parenthetical or footnote distinguishing
`StdioCollector` (buffered, fires `onStreamFinished(text)` once) from
`SplitParser` (true line-by-line streaming, fires `onRead(line)` per line).

**Verify**: `grep -n "stdout: SplitParser" docs/architecture/system-services.md`
→ no match (unless you intentionally kept a footnote mentioning it).

## Test plan

No automated tests. Verification is the grep commands in each step plus reading
the changed sections to confirm they read naturally.

## Done criteria

Machine-checkable. ALL must hold:

- [ ] `grep -n "matushell:mediaplayer\|matushell:powerprofile" AGENTS.md` → matches in the namespace table
- [ ] `grep -n 'WlSessionLockSurface' AGENTS.md` → 1 match (corrected lockscreen row)
- [ ] `grep -n "toggleLauncher" docs/ui/components.md` → ≥1 match
- [ ] `grep -n "OsIcon" docs/ui/components.md` → ≥1 match in a new subsection
- [ ] `grep -c "imports-and-vfs.md" docs/README.md` → 1
- [ ] `grep -c "advanced-masking.md" docs/README.md` → 1
- [ ] `grep -n "stdout: SplitParser" docs/architecture/system-services.md` → no match
- [ ] `git diff --stat` touches only the four doc files
- [ ] `plans/README.md` status row updated

## STOP conditions

Stop and report back (do not improvise) if:

- `Core/MatusOverlays.qml:10-18` doesn't list `toggleLauncher()` (signal was
  renamed or removed — re-check before documenting it).
- `Modules/Bar/Widgets/OsIcon.qml` doesn't exist (widget was renamed/removed).
- `docs/architecture/imports-and-vfs.md` or `docs/ui/advanced-masking.md` don't
  exist (already deleted).
- The actual content of `imports-and-vfs.md` or `advanced-masking.md` doesn't
  match the keywords/focus you wrote — read them first and adjust.
- The `MatusPowerProfileService.qml` actually uses `SplitParser` (not
  `StdioCollector`) — in that case the doc is right and the codebase is split;
  report both rather than "fixing" the doc.

## Maintenance notes

- The namespace table will drift again whenever a new `MatusAnchoredOverlay`
  user is added (since its namespace is set via a property, not greppable as a
  string literal). Consider adding a one-line reminder under the table:
  "Namespaces set via `MatusAnchoredOverlay.windowNamespace` are not greppable —
  cross-check the overlay's callers when adding layer rules."
- If `OsIcon` grows new config properties (e.g. an icon-size override), update
  the §1.5 subsection.
