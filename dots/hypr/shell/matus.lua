-- Matushell shell module. Loaded when current-shell == "matus". Self-contained:
-- matushell:* layer rules + Matushell global-shortcut binds + gesture.
-- Core window-management binds live in hyprland/keybinds.lua (always loaded).
local vars = require("variables")

-----------------------------
---- Layer rules (matushell:*) ----
-----------------------------
-- Disable Hyprland layer animations Matushell use their own QML anims.
hl.layer_rule({ match = { namespace = "^matushell:.*" }, no_anim = true })
-- Disable Hyprland blur Matushell controls their own blur.
hl.layer_rule({ name = "matushell-blur", match = { namespace = "^matushell:.*" }, blur = false, ignore_alpha = 0.0 })
hl.layer_rule({
	match = { namespace = "^matushell:(reservation|wallpaper|screencorners|bgwidgets|snip|colorpicker)$" },
	blur = false,
})

-----------------------------
---- Matushell global binds ----
-----------------------------

hl.bind("SUPER + H", hl.dsp.global("matushell:hub"))
hl.bind("SUPER + N", hl.dsp.global("matushell:notificationPanel"))
hl.bind("SUPER + C", hl.dsp.global("matushell:controlCenter"))
hl.bind("SUPER + L", hl.dsp.global("matushell:lock"))
hl.bind("SUPER + V", hl.dsp.global("matushell:clipboard"))
hl.bind("SUPER + Period", hl.dsp.global("matushell:emoji"))
hl.bind("SUPER + SHIFT + C", hl.dsp.global("matushell:colorPicker"))
hl.bind("CTRL + ALT + Delete", hl.dsp.global("matushell:powerMenu"))
hl.bind("SUPER + ALT + D", hl.dsp.exec_cmd("qs -p $HOME/.config/quickshell/matushell/quickshell/shell.qml ipc call dnd toggle"))
hl.bind("SUPER + ALT + G", hl.dsp.global("matushell:toggleGamemode"))
hl.bind("SUPER + ALT + I", hl.dsp.exec_cmd("qs -p $HOME/.config/quickshell/matushell/quickshell/shell.qml ipc call keepawake toggle"))
hl.bind("SUPER + ALT + M", hl.dsp.global("matushell:mediaPlayer"))
hl.bind("SUPER + ALT + S", hl.dsp.global("matushell:systemMonitor"))
hl.bind("SUPER + ALT + T", hl.dsp.global("matushell:themeToggle"))

-- Super_L release: hl.dsp.global does not fire on Super_L due to a Hyprland
-- quirk. Route via hyprctl dispatch using the new Lua expression syntax instead.
hl.bind(
	"SUPER + Super_L",
	hl.dsp.exec_cmd("hyprctl dispatch \"hl.dsp.global('matushell:launcher')\""),
	{ release = true }
)

-- OSD — brightness (safe on laptops, handled at kernel level — no double-fire)
hl.bind("XF86MonBrightnessUp", hl.dsp.global("matushell:brightnessUp"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.global("matushell:brightnessDown"), { locked = true, repeating = true })

-- OSD fallback binds for PCs without dedicated media keys
hl.bind("SUPER + up", hl.dsp.global("matushell:volumeUp"), { locked = true, repeating = true })
hl.bind("SUPER + down", hl.dsp.global("matushell:volumeDown"), { locked = true, repeating = true })
hl.bind("SUPER + right", hl.dsp.global("matushell:brightnessUp"), { locked = true, repeating = true })
hl.bind("SUPER + left", hl.dsp.global("matushell:brightnessDown"), { locked = true, repeating = true })

-- Other
hl.bind("ALT + SHIFT + W", hl.dsp.global("matushell:wallpaperCarousel"))
hl.bind("SUPER + SHIFT + S", hl.dsp.global("matushell:screenshotRegion"))
hl.bind("Print", hl.dsp.global("matushell:screenshotFullscreenNow"), { locked = true })
hl.bind("SUPER + ALT + R", hl.dsp.global("matushell:recordFullscreenNow"))

-----------------------------
---- Gestures (shell-specific) ----
-----------------------------
-- 3-finger down: toggle special workspace (native Hyprland dispatcher)
hl.gesture({
	fingers = vars.gestureFingers,
	direction = "down",
	action = function()
		hl.dispatch(hl.dsp.workspace.toggle_special("special"))
	end,
})
