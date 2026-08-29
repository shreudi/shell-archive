# Matushell

A custom desktop shell for [Hyprland](https://hyprland.org/), built with [Quickshell](https://quickshell.outfoxxed.me/) and QML. Material Design 3 Expressive theming with automatic wallpaper-based color generation via [Matugen](https://github.com/InioX/matugen).

## Requirements

- [Quickshell](https://quickshell.outfoxxed.me/) (QML shell framework)
- [Hyprland](https://hyprland.org/) (Wayland compositor)
- [Matugen](https://github.com/InioX/matugen) (Material You color generator)
- `qt6-m3shapes-git` (AUR; M3 shape rendering plugin — **hard dependency since the m3shapes migration: the shell fails to start without it**. Existing installs must install it before pulling)
- `google-sans` font (or change `Theming.fontFamily`)
- `material-symbols-rounded` font (or change `Theming.fontFamilyIcon`)

Install all dependencies (Arch Linux): `./scripts/install.sh -d`

## Setup

Clone, then run the full installer (deps + symlinks + shaders + emojis):

```bash
git clone https://github.com/haikalllp/Matushell-Shell-priv ~/.config/quickshell/Matushell
./scripts/install.sh
quickshell -p ~/.config/quickshell/Matushell
```

The installer symlinks `dots/hypr` → `~/.config/hypr`, making `hyprland.lua`
the Hyprland Lua config entry point. Layer rules for `matushell:*` namespaces
and all keybinds are registered automatically — no manual `source =` lines needed.

For deps only: `./scripts/install.sh -d`

Theme generation via Matugen — see `dots/matugen/config.toml` for template configuration.

## For AI Agents

See `AGENTS.md` for the full coding guide — architecture, conventions, research tools, skills, and documentation references.

## License

Licensed under the [GNU General Public License v3.0](LICENSE).
