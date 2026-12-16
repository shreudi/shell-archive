---
name: deps-sync
description: Keep install.sh, matus doctor (backend/cmd/matus/doctor.go), shader/font checks, and CLI docs in sync. Use whenever adding, removing, or renaming Arch/AUR packages, external binaries, fonts, themes, shaders, or system permissions, or when auditing for dependency drift.
---

# Dependency & Doctor Sync Skill (`deps-sync`)

This skill prevents drift between the Arch Linux installer (`install.sh`), the runtime health checker (`matus doctor` in `backend/cmd/matus/doctor.go`), and the shell's actual runtime prerequisites (external binaries, fonts, compiled shaders, and group permissions).

---

## 1. Sync Map (Files That Must Stay Aligned)

| Domain | Installer (`install.sh`) | Doctor (`backend/cmd/matus/doctor.go`) | Other Sources |
| :--- | :--- | :--- | :--- |
| **Core Arch packages** | `CORE_PACMAN_PACKAGES`, `CORE_AUR_PACKAGES` | `coreArchDeps` (`required: true` → `fail` when missing) | `README.md` Requirements |
| **Feature Arch packages** | `CORE_PACMAN_PACKAGES`, `CORE_AUR_PACKAGES` | `featureArchDeps` (`required: false` → `warn` when missing) | `backend/internal/*` (`exec.LookPath` / `exec.Command`), `quickshell/` (`Process` / `execDetached`) |
| **Fonts & Themes** | `install_user_font`, `CORE_PACMAN_PACKAGES`, `CORE_AUR_PACKAGES` | `checkFont(...)` + `themeArchDeps` | `quickshell/assets/fonts/` |
| **Compiled Shaders** | `compile_shaders` → `scripts/internal/compile-shaders.sh` | `checkCompiledShaders(...)` (`frag/*.frag` vs `qsb/*.frag.qsb`) | `quickshell/Shaders/frag/`, `Makefile` (`build`) |
| **Permissions & Groups** | `setup_input_permissions` (`input` group) | `isInGroup("input")` | `backend/internal/keyboard/` |
| **CLI Docs** | — | `doctorHelp` in `backend/cmd/matus/main.go` | `.agents/docs/backend/cli-reference.md`, `README.md` |

---

## 2. Classification Rules

When adding a new dependency to `install.sh` and `backend/cmd/matus/doctor.go`:

1. **Core (`coreArchDeps`, `required: true` → `fail`):**
   - Required for Matushell to boot, render M3 shapes/UI, talk to Hyprland/PipeWire/NetworkManager, or run Matugen theming.
   - Missing a core dep makes `matus doctor` exit `1`.
2. **Feature (`featureArchDeps`, `required: false` → `warn`):**
   - Powers an optional subsystem that degrades gracefully when absent (e.g., `skwd-deck-bin`, `cava`, `cliphist`, `gpu-screen-recorder`, `hyprsunset`, `ddcutil`, `yad`, `libqalculate`).
   - Always include a concise `purpose` string so the user knows which feature is affected.
3. **Fonts & Themes (`themeArchDeps` + `checkFont`):**
   - User-installed fonts from `quickshell/assets/fonts/` (`Google Sans Flex`, `Titan One`) must be checked via `fc-list` (`checkFont`) since they are not pacman packages.
   - Packaged fonts/themes (`ttf-material-symbols-variable`, `ttf-jetbrains-mono-nerd`, `noto-fonts-emoji`, icon/cursor themes) go in `themeArchDeps` (mark `required: true` only for fonts essential to UI glyphs, like `ttf-material-symbols-variable`).
4. **Build-only or Dotfile-only packages (intentionally NOT in `matus doctor`):**
   - `go` / `python` (build/setup scripts), `foot` / `thunar` (default binds/apps), and optional dotfile groups (`DOT_WANT[MATUGEN|KITTY|YAZI|TERM_SHELL|FASTFETCH|FONTCONFIG]`) live in `install.sh` only unless the shell itself invokes them at runtime.
5. **Arch `-git` / `-bin` Aliases & Binary Checks:**
   - Add common Arch/AUR variants to `aliases` (e.g. `quickshell-git`, `hyprland-git`, `matugen-bin`, `matugen-git`) so users running `-git` or `-bin` builds do not get false failures.
   - Set `bin` whenever the package provides a CLI executable invoked by `matus` or QML so `doctor` verifies `$PATH` resolution too.

---

## 3. Drift Audit Checklist

Run this audit whenever adding a new backend subsystem, QML `Process`/`execDetached` call, shader, font, or `install.sh` package:

1. **Compare package lists:**
   - Review `CORE_PACMAN_PACKAGES` and `CORE_AUR_PACKAGES` in `install.sh` against `coreArchDeps`, `featureArchDeps`, and `themeArchDeps` in `backend/cmd/matus/doctor.go`.
   - Every runtime shell/daemon package in `install.sh` should appear in `doctor.go` (or be intentionally excluded per §2.4).
   - Every package in `doctor.go` must exist in `install.sh` with the exact same canonical Arch/AUR package name and `aur: true/false` flag.
2. **Scan for new external binaries:**
   - Check `backend/internal/` for new `exec.LookPath` / `exec.Command` calls and `quickshell/` for new external commands in `Process` / `Quickshell.execDetached`.
   - If a new external binary is required at runtime, add its Arch package to both `install.sh` and `doctor.go`.
3. **Check fonts:**
   - Compare `quickshell/assets/fonts/*.ttf` against `install_user_font` calls in `install.sh` and `checkFont` calls in `doctor.go`.
4. **Check shaders & build pipeline:**
   - Confirm `scripts/internal/compile-shaders.sh` and `checkCompiledShaders` in `doctor.go` still agree on source (`quickshell/Shaders/frag/*.frag`) and output (`quickshell/Shaders/qsb/*.frag.qsb`) paths.
5. **Check system permissions / environment:**
   - Confirm any new group/udev/sudoers setup added to `install.sh` has a corresponding check or hint in `doctor.go` (Section 1: `System & Environment`).
6. **Update tests & docs:**
   - Update/add table-driven tests in `backend/cmd/matus/doctor_test.go` for any new parsing or check logic.
   - Update `.agents/docs/backend/cli-reference.md` if `matus doctor` flags or sections changed.

---

## 4. Verification

```bash
make lint && make test && make build
./backend/bin/matus doctor
./backend/bin/matus doctor --json >/dev/null
```
