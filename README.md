# Matushell

A custom desktop shell for [Hyprland](https://hyprland.org/), built with [Quickshell](https://quickshell.outfoxxed.me/) and QML. Material Design 3 Expressive theming with automatic wallpaper-based color generation via [Matugen](https://github.com/InioX/matugen).

## Requirements

- [Quickshell](https://quickshell.outfoxxed.me/) (QML shell framework)
- [Hyprland](https://hyprland.org/) (Wayland compositor)
- [Matugen](https://github.com/InioX/matugen) (Material You color generator)
- `google-sans` font (or change `Theming.fontFamily`)
- `material-symbols-rounded` font (or change `Theming.fontFamilyIcon`)

Install all dependencies (Arch Linux): `./scripts/install-deps.sh`

## Setup

Clone and run:

```bash
git clone ~/.config/quickshell/Matushell
quickshell -p ~/.config/quickshell/Matushell
```

Include Hyprland integration in your config:

```bash
source = ~/.config/quickshell/Matushell/dots/hypr/conf/binds-matus.conf
source = ~/.config/quickshell/Matushell/dots/hypr/conf/rules-matus.conf
```

Theme generation via Matugen — see `dots/matugen/config.toml` for template configuration.

## For AI Agents

See `AGENTS.md` for the full coding guide — architecture, conventions, research tools, skills, and documentation references.

## License

Licensed under the [GNU General Public License v3.0](LICENSE).
