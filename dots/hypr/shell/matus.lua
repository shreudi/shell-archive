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
hl.window_rule({ match = { class = "org\\.quickshell" }, float = true, no_anim = true })
-- Hub: initial center + native shadow; no hard-coded size so user resize persists.
hl.window_rule({ match = { class = "org\\.quickshell", title = "^matushell:hub$" }, center = true, decorate = false, drop_shadow = true })

-----------------------------
---- Matushell global binds ----
-----------------------------

hl.bind("SUPER + H", hl.dsp.global("matushell:hub"))
hl.bind("SUPER + N", hl.dsp.global("matushell:notifications"))
hl.bind("SUPER + C", hl.dsp.global("matushell:controlCenter"))
hl.bind("SUPER + L", hl.dsp.global("matushell:lock"))
hl.bind("SUPER + V", hl.dsp.global("matushell:clipboard"))
hl.bind("SUPER + Period", hl.dsp.global("matushell:emoji"))
hl.bind("SUPER + SHIFT + C", hl.dsp.global("matushell:colorPicker"))
hl.bind("CTRL + ALT + Delete", hl.dsp.global("matushell:powerMenu"))
hl.bind("SUPER + ALT + D", hl.dsp.global("matushell:toggleDnd"))
hl.bind("SUPER + ALT + M", hl.dsp.global("matushell:mediaPlayer"))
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

-- OSD keyboard state
hl.bind("Caps_Lock", hl.dsp.global("matushell:capslock"))
hl.bind("Num_Lock", hl.dsp.global("matushell:numlock"))

-- Other
hl.bind("ALT + SHIFT + W", hl.dsp.global("matushell:wallpaperPicker"))
hl.bind("SUPER + SHIFT + S", hl.dsp.exec_cmd("quickshell -c HyprQuickFrame -n"))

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
