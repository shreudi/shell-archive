# Imports, VFS Scanner & qmlls Resolution
`Keywords: imports, VFS, scanner, qmldir, qmlls, module not installed, scanner anchor, dynamic loading, Loader, Repeater, VSCode, linting, qmlformat`

This document explains how Quickshell resolves `qs.*` module imports, why certain patterns are required, and how to fix "module not installed" errors.

---

## 1. How Quickshell's Scanner Works

Quickshell uses a **virtual file system (VFS)** to make `qs.*` imports work without manual `qmldir` files or C++ plugins. The scanner (`src/core/scan.cpp`) builds this VFS at startup.

### 1.1 Import-driven, not walk-driven

The scanner does **not** walk the directory tree. It follows `import` statements:

1. Starts at `shell.qml` (the entry point).
2. Parses every `import qs.X.Y` statement.
3. Resolves the module name to a directory path (`qs.Components.Buttons` → `Components/Buttons/`).
4. Calls `scanDir()` on that directory — reads all `.qml` files, synthesizes a `qmldir`, and follows their imports recursively.

**Directories that no scanned file imports are invisible.** They get no `qmldir` in the VFS, causing "module not installed" at runtime and unresolved types in qmlls.

### 1.2 Two VFS layers

Both are populated from the same scanner pass:

| Layer | Purpose | Mechanism |
|-------|---------|-----------|
| **Runtime VFS** | Intercepts `qs://` file loads at QML-engine level | `QsInterceptNetworkAccessManager` (`qsintercept.cpp`) — checks `fileIntercepts` map |
| **qmlls VFS** | Lets VSCode's qmlls resolve `qs.*` imports | `toolsupport.cpp` writes synthesized qmldirs + symlinks real files into `vfs/<hash>/qs/` |

### 1.3 qmldir synthesis rules

For each scanned directory:

- **No real `qmldir` exists** → scanner synthesizes one listing all uppercase-starting `*.qml` files, inserts it into `fileIntercepts` → appears in both VFS layers.
- **Real `qmldir` exists** → scanner reads it but does NOT mirror it to `fileIntercepts` → the on-disk file is used directly at runtime, and symlinked for qmlls. **This is why we deleted all qmldir files** — a real qmldir that omits files or has stale entries shadows the complete auto-synthesized version.

---

## 2. Scanner Anchor Imports

### 2.1 The problem

Directories loaded dynamically — via `Loader { source: "Views/AppView.qml" }`, `Repeater` models, or `MatusBarSection.getWidgetUrl()` — are **not** followed by the scanner. The scanner only sees `import` statements, not string-based source URLs.

This caused runtime errors like:
```
WARN scene: @Modules/Drawers/Widgets/Launcher/Views/AppView.qml[7:1]:
  module "qs.Modules.Drawers.Widgets.Launcher.Components" is not installed
```

### 2.2 The fix

Add an explicit `import` to a file that IS already in the scan chain. The import doesn't need to reference any types — it just makes the scanner enter the directory and synthesize its qmldir.

**The `as` alias is mandatory.** Without it, types from the anchor module pollute the importing file's namespace. For example, `qs.Modules.Bar.Widgets` exports `MediaPlayer` (the bar widget), which would shadow `qs.Modules.Bar.Popout.MediaPlayer`'s `MediaPlayer` (the full media player panel with `bar` property).

### 2.3 Current anchor imports

| File | Anchor imports | Why needed |
|------|---------------|------------|
| `Modules/Bar/BarContent.qml` | `qs.Modules.Bar.Components`, `qs.Modules.Bar.Widgets as BarWidgets` | Bar widgets loaded via `MatusBarSection` Repeater with string URLs |
| `Modules/Bar/Popout/ControlCenter/ControlCenter.qml` | `qs.Modules.Bar.Popout.ControlCenter.Details as CCDetails` | Detail panels loaded dynamically via row `innerContent` (warm `MatusDetailHost`); the `Components` dir needs no anchor — `ConnectivitySection`/`MediaSection` statically import it for their `ControlRow`/`SliderRow` |

> The launcher previously needed anchors here (`Components as LauncherComp`, `Views as LauncherViews`) because its views were loaded via `Loader { source: "Views/…qml" }` string URLs. Since the command registry (`LauncherCommands.qml`) references views as static `Component` values, both anchors were removed — see `docs/architecture/drawers.md` §5.

### 2.4 When to add a new anchor

If you create a new directory with `.qml` files that is loaded dynamically (not via `import`), add a scanner anchor import to the parent file that loads it. Symptoms:

- Runtime: `WARN scene: module "qs.Modules.X.Y" is not installed`
- qmlls/VSCode: `Failed to import qs.Modules.X.Y. Are your import paths set up properly?`

---

## 3. Import Conventions

### 3.1 Absolute dotted paths only

All QML imports use absolute `qs.*` paths derived from directory structure:

```qml
import qs.Core                              // Core/
import qs.Services                          // Services/
import qs.Components.Buttons                // Components/Buttons/
import qs.Modules.Bar.Popout.ControlCenter  // Modules/Bar/Popout/ControlCenter/
```

Relative imports (`import "../Components"`) are only for `.js` files:
```qml
import "../../assets/emojis.js" as EmojiDB
```

### 3.2 Import ordering (convention linter)

Group order (enforced by `scripts/dev/qml-lint-conventions.py`):

1. `QtQuick` / `QtQuick.*`
2. Other `Qt*`
3. `Quickshell` / `Quickshell.*`
4. `qs.Core`
5. `qs.Services`
6. `qs.Components.*`
7. `qs.Modules.*`
8. Other `qs.*`
9. Relative imports (`.js` files only, `None` group)

**Within each group:** less-nested modules come first. `qs.Modules.Bar` (depth 3) before `qs.Modules.Bar.Components` (depth 4).

### 3.3 No qmldir files

Never create `qmldir` files. They disable scanner synthesis and break qmlls VFS resolution. Quickshell auto-synthesizes complete qmldirs for every imported directory.

---

## 4. VSCode / qmlls Setup

### 4.1 Required extension

- **`theqtcompany.qt-qml`** — Official Qt QML extension. Provides qmlls language server, qmlformat, and qmllint.

### 4.2 `.vscode/settings.json`

```json
{
    "qt-core.qtInstallationRoot": "/usr/lib/qt6",
    "editor.defaultFormatter": "theqtcompany.qt-qml",
    "editor.formatOnSave": true
}
```

`qtInstallationRoot` must point to the directory containing `bin/` (where `qmlls`, `qmlformat`, `qmllint` live). On Arch Linux: `/usr/lib/qt6`.

### 4.3 `.qmlls.ini`

Auto-generated by Quickshell on startup. Gitignored. Configures qmlls with:
- Build directory pointing to the VFS mirror (`/run/user/<uid>/quickshell/vfs/<hash>/`)
- Import paths so qmlls can resolve `qs.*` modules

If qmlls can't resolve imports after changes:
1. Restart Quickshell (rebuilds the VFS)
2. Reload VSCode window (`Ctrl+Shift+P` → "Reload Window")
3. Check that `/run/user/<uid>/quickshell/vfs/<hash>/qs/` contains the expected `qmldir` files

### 4.4 qmlls VFS location

The qmlls VFS mirror lives at:
```
/run/user/<uid>/quickshell/vfs/<hash>/qs/
```

Each subdirectory has a synthesized `qmldir` and symlinked `.qml` files. The `<hash>` changes when the source tree structure changes significantly.

---

## 5. Linting Pipeline

### 5.1 Two-stage check (`scripts/dev/check.sh`)

1. **`qmlformat`** — Qt's official formatter. Checks whitespace/indentation. Treated as non-failing hints in `check.sh`.
2. **`qml-lint-conventions.py`** — Custom convention checker. Has final authority. Causes failure on violations.

### 5.2 Convention rules

- **file-structure:** Blank line between imports and content. Comments between imports are treated as content (trigger blank-line violation).
- **import-order:** Group order + less-nested-first within group.
- **section-order:** Qt QML coding conventions (id → properties → signals → functions → bindings → children → component defs).
- **missing-section-separator:** Blank line required between sections.
- **brace-spacing:** Space before `{`.

### 5.3 NEVER run `scripts/dev/fix.sh`

`fix.sh` runs `qmlformat --inplace` which reformats but can violate convention rules (e.g. collapsing blank lines between sections). Only use when explicitly asked, and always run `check.sh` after.
