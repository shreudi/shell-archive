# Matushell

A custom desktop shell for [Hyprland](https://hyprland.org/), built with [Quickshell](https://quickshell.outfoxxed.me/) and QML. Material Design 3 Expressive theming with automatic wallpaper-based color generation via [Matugen](https://github.com/InioX/matugen).

## Requirements

- [Quickshell](https://quickshell.outfoxxed.me/) (QML shell framework)
- [Hyprland](https://hyprland.org/) (Wayland compositor)
- [Matugen](https://github.com/InioX/matugen) (Material You color generator)
- `qt6-m3shapes-git` (M3 shapes)
- `google-sans-flex` font
- `material-symbols-rounded` font icons

## Setup

Clone, then run the full installer:

```bash
git clone https://github.com/shreudi/matushell ~/.config/quickshell/matushell
./install.sh
```

The installer installs all the dependencies and necessary setup, it also install my custom dotfiles you can skip the dotfiles if you want.
The shell should world out of the box without it, although you might need to set your hyprland bindings.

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
hl.bind("SUPER + N", hl.dsp.global("matushell:notificationPanel"))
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

You can use the cli to run the shell along with the go daemon

```bash
# to run as a terminal instance
matus run

# to run as a daemon
matus run -d

# to run with verbose logging
matus run -v

# to restart the running daemon and shell in the background
matus restart

# to stop the daemon and shell
matus kill

# to check Arch dependencies, fonts, shaders, and runtime health
matus doctor
```

## For AI Agents

See `AGENTS.md` for the full coding guide architecture, conventions, research tools, skills, and documentation references.

## License

Licensed under the [GNU General Public License v3.0](LICENSE).
