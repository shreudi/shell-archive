# Matushell

A Quickshell-based Wayland desktop shell for Hyprland, inspired by DankMaterialShell with its own identity.

## Features

- Material You dynamic theming via matugen (wallpaper-based color generation)
- Per-monitor status bar with gothic corner shapes
- Hyprland workspace switcher
- Dark/light mode toggle with auto-detection
- Modular architecture: Common, Widgets, Modules, Services

## Requirements

- [Quickshell](https://quickshell.outfoxxed.me/)
- Hyprland
- matugen
- Material Symbols Rounded font
- Google Sans font (or change in Theme.qml)

## Usage

```bash
quickshell -p ~/.config/quickshell/Matushell
```

## Project Structure

```
shell.qml              Entry point
Matushell.qml          Root orchestrator
Common/                Singletons (Theme, Colors, Clock)
Widgets/               Reusable UI primitives
Modules/               Feature modules
  Bar/                 Status bar
Services/              Data/service layer (in progress)
dots/                  Reference configs (Hyprland, matugen)
```

## Architecture

Theming pipeline:
```
matushell.json → MatushellColors → Colors → Theme
     ↑
  matugen (from wallpaper)
```

Module pattern:
```
Modules/<Feature>/qmldir     → qs.Modules.<Feature>
Modules/<Feature>/<Widget>.qml
```

## Status

Currently in Phase 0-1: Foundation and service layer development.

## License

Personal project. Do what you want with it.
