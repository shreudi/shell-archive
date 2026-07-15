-- Matushell shell module. Loaded when current-shell == "matus". Self-contained:
-- matushell:* layer rules + Matushell global-shortcut binds + gesture.
-- Core window-management binds live in hyprland/keybinds.lua (always loaded).
local vars = require("variables")

-----------------------------
---- Layer rules (matushell:*) ----
-----------------------------
-- Disable Hyprland layer animations so QML animations are the sole driver.
hl.layer_rule({ match = { namespace = "^matushell:.*" }, no_anim = true })
-- Unified shell surface: blur + ignore_alpha (all shell backgrounds live here).
-- Overridden dynamically by MatusConfig._updateHyprlandIgnoreAlpha when the user
-- changes blur/transparency settings.
hl.layer_rule({ name = "matushell-blur", match = { namespace = "^matushell:.*" }, blur = false, ignore_alpha = 0.0 })
-- Non-visual overlays: no blur needed.
hl.layer_rule({ match = { namespace = "^matushell:screencorners$" }, blur = false })
-- Reservation windows are invisible space-holders — no blur needed
hl.layer_rule({ match = { namespace = "^matushell:reservation$" }, blur = false })
-- Wallpaper background renders at WlrLayer.Background — no blur needed
hl.layer_rule({ match = { namespace = "^matushell:wallpaper$" }, blur = false })
-- BackgroundWidgets render at WlrLayer.Bottom — no blur needed
hl.layer_rule({ match = { namespace = "^matushell:visualizer$" }, blur = false })

-----------------------------
---- Matushell global binds ----
-----------------------------

hl.bind("SUPER + I", hl.dsp.global("matushell:settings"))
hl.bind("SUPER + N", hl.dsp.global("matushell:notifications"))
hl.bind("SUPER + B", hl.dsp.global("matushell:controlCenter"))
hl.bind("SUPER + T", hl.dsp.global("matushell:themeToggle"))
hl.bind("SUPER + D", hl.dsp.global("matushell:toggleDnd"))
hl.bind("SUPER + V", hl.dsp.global("matushell:clipboard"))
hl.bind("SUPER + Period", hl.dsp.global("matushell:emoji"))
-- Super_L release: hl.dsp.global does not fire on Super_L due to a Hyprland
-- quirk. Route via hyprctl dispatch using the new Lua expression syntax instead.
hl.bind(
	"SUPER + Super_L",
	hl.dsp.exec_cmd("hyprctl dispatch \"hl.dsp.global('matushell:launcher')\""),
	{ release = true }
)

-- Power menu / media player / color picker / lock
hl.bind("CTRL + ALT + Delete", hl.dsp.global("matushell:powerMenu"))
hl.bind("SUPER + SHIFT + M", hl.dsp.global("matushell:mediaPlayer"))
hl.bind("SUPER + SHIFT + C", hl.dsp.global("matushell:colorPicker"))
hl.bind("SUPER + L", hl.dsp.global("matushell:lock"))

-- OSD — audio: XF86Audio binds intentionally omitted. On laptops wireplumber
-- intercepts these and changes volume via Pipewire; a Hyprland bind would
-- double-step. Osd.qml watches MatusAudioService reactively instead. Users
-- without laptop media keys should use the Super binds below.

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
