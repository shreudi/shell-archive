# Matushell

A custom desktop shell for [Hyprland](https://hyprland.org/), built with [Quickshell](https://quickshell.outfoxxed.me/) and QML. Material Design 3 Expressive theming with automatic wallpaper-based color generation via [Matugen](https://github.com/InioX/matugen).

## Requirements

- [Quickshell](https://quickshell.outfoxxed.me/) (QML shell framework)
- [Hyprland](https://hyprland.org/) (Wayland compositor)
- [Matugen](https://github.com/InioX/matugen) (Material You color generator)
- `qt6-m3shapes-git` (M3 shapes)
- `google-sans-flex` font
- `material-symbols-rounded` font icons

## Installation

Install `matus-shell` from the AUR:

```bash
paru -S matus-shell
# or
yay -S matus-shell
```

The package installs:
- `/usr/bin/matus` — Go backend daemon and CLI
- `/etc/xdg/quickshell/matus/` — Quickshell QML shell and compiled shaders (`qs -c matus`)
- `/usr/share/fonts/matus/` — bundled `GoogleSansFlex` and `TitanOne` fonts
- `/usr/share/matus/dots/` — offline snapshot of [`matus-dots`](https://github.com/shreudi/matus-dots)

### Optional Dotfiles Setup

The shell works out of the box without extra dotfiles (you only need your Hyprland binds). To install the companion configs (Hyprland, Matugen, Fontconfig, Kitty, Foot, Fish/Zsh, Yazi, Thunar, Fastfetch) with automatic backups:

```bash
# Interactive Bubble Tea TUI
matus setup

# Non-interactive options
matus setup --all
matus setup --only hypr,matugen,kitty
matus setup --with-tapes    # if tapes is installed on $PATH
matus setup --dry-run       # preview without writing
```

### Updating

```bash
# Interactive TUI: upgrades matus-shell via paru/yay, optionally pulls & updates matus-dots, and restarts the daemon
matus update

# Non-interactive examples
matus update --no-dots
matus update --skip-pkg --dots
```

### Hyprland Binds example

<details>
<summary>Click to expand</summary>

```lua
---- Layer rules  ----
hl.layer_rule({ match = { namespace = "^matushell:.*" }, no_anim = true })
hl.layer_rule({ match = { namespace = "^skwd-paper.*" }, no_anim = true })
hl.layer_rule({ match = { namespace = "^skwd-wall.*" }, no_anim = true })
hl.layer_rule({ name = "matushell-blur", match = { namespace = "^matushell:.*" }, blur = false, ignore_alpha = 0.0 })
hl.layer_rule({
    match = { namespace = "^matushell:(reservation|wallpaper|screencorners|bgwidgets|snip|colorpicker|notifimagecache|adaptiveshadow)$" },
    blur = false,
})

---- matushell global binds ----
hl.bind("SUPER + H", hl.dsp.global("matushell:hub"))
hl.bind("SUPER + N", hl.dsp.global("matushell:notificationView"))
hl.bind("SUPER + C", hl.dsp.global("matushell:controlCenter"))
hl.bind("SUPER + L", hl.dsp.global("matushell:lock"))
hl.bind("SUPER + V", hl.dsp.global("matushell:clipboard"))
hl.bind("SUPER + Period", hl.dsp.global("matushell:emoji"))
hl.bind("SUPER + SHIFT + C", hl.dsp.global("matushell:colorPicker"))
hl.bind("CTRL + ALT + Delete", hl.dsp.global("matushell:powerMenu"))
hl.bind("SUPER + ALT + D", hl.dsp.exec_cmd("matus shell dnd toggle"))
hl.bind("SUPER + ALT + G", hl.dsp.global("matushell:toggleGamemode"))
hl.bind("SUPER + ALT + I", hl.dsp.exec_cmd("matus shell keepawake toggle"))
hl.bind("SUPER + ALT + M", hl.dsp.global("matushell:mediaPlayer"))
hl.bind("SUPER + ALT + S", hl.dsp.global("matushell:systemMonitor"))
hl.bind("SUPER + ALT + T", hl.dsp.global("matushell:themeToggle"))
hl.bind("SUPER + SHIFT + W", hl.dsp.global("matushell:wallpaperCarousel"))
hl.bind("SUPER + Super_L", hl.dsp.global("matushell:launcher"), { release = true })

hl.bind("XF86MonBrightnessUp", hl.dsp.global("matushell:brightnessUp"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.global("matushell:brightnessDown"), { locked = true, repeating = true })

hl.bind("SUPER + SHIFT + S", hl.dsp.global("matushell:screenshotRegion"))
hl.bind("Print", hl.dsp.global("matushell:screenshotFullscreenNow"), { locked = true })
hl.bind("SUPER + ALT + R", hl.dsp.global("matushell:recordFullscreenNow"))
```

</details>

### Running the shell

Use the `matus` CLI to run the shell alongside the Go daemon (defaults to `qs -c matus`, resolving `~/.config/quickshell/matus` then `/etc/xdg/quickshell/matus`):

```bash
# Run in foreground
matus run

# Run detached in background
matus run -d

# Run with verbose logging
matus run -v

# Restart the running daemon and shell in the background
matus restart

# Stop the daemon and shell
matus kill

# Check Arch dependencies, fonts, shaders, and runtime health
matus doctor
```

### Development

```bash
git clone --recurse-submodules https://github.com/shreudi/matus-shell
cd matus-shell
make run                     # builds Go backend + shaders and launches ./quickshell/shell.qml
# or run from a local checkout directly:
matus run --dev
```

## For AI Agents

See `AGENTS.md` for the full coding guide architecture, conventions, research tools, skills, and documentation references.

## License

Licensed under the [GNU General Public License v3.0](LICENSE).
