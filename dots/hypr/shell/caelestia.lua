-- Caelestia shell module. Loaded when current-shell == "caelestia". Self-contained:
-- caelestia-* layer rules + Caelestia global-shortcut binds + workspace-group
-- navigation binds (ported from binds-caelestia.conf + rules-caelestia.conf).
local vars = require("variables")
local fn = require("hyprland.functions")

-- Workspace-group-aware dispatcher closure for use as a bind action.
-- range "" targets the workspace within the current group; "group" targets the
-- group row. action is "focus" or "move".
local function wsaction(action, range, i)
	return function()
		local activews = hl.get_active_workspace()
		if activews then
			local id = activews.id
			local s = (i - 1) * 10 + (id % 10)
			local t = math.floor((id - 1) / 10) * 10 + i
			local z = (range == "group") and s or t

			if action == "move" then
				return hl.dispatch(hl.dsp.window.move({ workspace = z }))
			else
				return hl.dispatch(hl.dsp.focus({ workspace = z }))
			end
		end
	end
end

-- If window.title matches pattern, run every dispatch in actions, then resize
-- by screen percentage and keep aspect ratio. exact=true => plain text match.
local function resizer(window, pattern, x_percent, y_percent, actions, exact)
	if (window and window.title) and string.find(window.title, pattern, 1, exact) then
		local disp = (type(actions) == "table") and actions or { actions }
		for _, x in ipairs(disp) do
			hl.dispatch(x)
		end

		hl.dispatch(hl.dsp.window.resize(fn.resize_by_screen(x_percent, y_percent)))
		hl.dispatch(hl.dsp.window.set_prop({ prop = "keep_aspect_ratio", value = "true" }))
	end
end

-- Bottom-right PiP layout dispatches for a window (1/4 monitor height).
local function move_actions(win)
	local screen = hl.get_active_monitor()

	if screen and screen.width and screen.height and win and win.size then
		local monitor_height = screen.height / screen.scale
		local monitor_width = screen.width / screen.scale

		local scale_factor = (monitor_height / 4) / win.size.y

		local target_width = win.size.x * scale_factor
		local target_height = win.size.y * scale_factor

		local x_resize = math.floor(math.max(200, target_width))
		local y_resize = math.floor(math.max(150, target_height))

		local offset = math.min(monitor_width, monitor_height) * 0.03

		local move_x = math.floor(screen.x + monitor_width - x_resize - offset)
		local move_y = math.floor(screen.y + monitor_height - y_resize - offset)

		return {
			hl.dsp.window.resize({ x = x_resize, y = y_resize, window = win }),
			hl.dsp.window.move({ x = move_x, y = move_y, relative = false, window = win }),
		}
	end
end

-----------------------------
---- Layer rules (caelestia-*) ----
-----------------------------
hl.layer_rule({ match = { namespace = "^caelestia-(border-exclusion|area-picker)$" }, no_anim = true })
hl.layer_rule({ match = { namespace = "^caelestia-(drawers|background)$" }, animation = "fade" })
hl.layer_rule({ match = { namespace = "^hyprpicker$" }, animation = "fade" })
hl.layer_rule({ match = { namespace = "^logout_dialog$" }, animation = "fade" })
hl.layer_rule({ match = { namespace = "^selection$" }, animation = "fade" })
hl.layer_rule({ match = { namespace = "^wayfreeze$" }, animation = "fade" })

-----------------------------
---- Launcher ----
-----------------------------
hl.bind("SUPER + Super_L", hl.dsp.exec_cmd("caelestia shell drawers toggle launcher"), { release = true })

-- bindin (mouse interrupt for launcher) has no Lua API equivalent — omitted.
-- Original 8 bindin binds (mouse:272-277, mouse_up, mouse_down) interrupted
-- the launcher on any mouse input while Super was held.

-----------------------------
---- Shell globals ----
-----------------------------
hl.bind(vars.kbSession, hl.dsp.global("caelestia:session"))
hl.bind(vars.kbShowSidebar, hl.dsp.global("caelestia:sidebar"))
hl.bind(vars.kbClearNotifs, hl.dsp.global("caelestia:clearNotifs"), { locked = true })
hl.bind(vars.kbShowPanels, hl.dsp.global("caelestia:showall"))
hl.bind(vars.kbLock, hl.dsp.global("caelestia:lock"))

-- Restore lock
hl.bind(vars.kbRestoreLock, hl.dsp.exec_cmd("caelestia shell -d"), { locked = true })
hl.bind(vars.kbRestoreLock, hl.dsp.global("caelestia:lock"), { locked = true })

-----------------------------
---- Brightness ----
-----------------------------
hl.bind("XF86MonBrightnessUp", hl.dsp.global("caelestia:brightnessUp"), { locked = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.global("caelestia:brightnessDown"), { locked = true })

-----------------------------
---- Media ----
-----------------------------
hl.bind("CTRL + SUPER + Space", hl.dsp.global("caelestia:mediaToggle"), { locked = true })
hl.bind("XF86AudioPlay", hl.dsp.global("caelestia:mediaToggle"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.global("caelestia:mediaToggle"), { locked = true })
hl.bind("CTRL + SUPER + Equal", hl.dsp.global("caelestia:mediaNext"), { locked = true })
hl.bind("XF86AudioNext", hl.dsp.global("caelestia:mediaNext"), { locked = true })
hl.bind("CTRL + SUPER + Minus", hl.dsp.global("caelestia:mediaPrev"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.global("caelestia:mediaPrev"), { locked = true })
hl.bind("XF86AudioStop", hl.dsp.global("caelestia:mediaStop"), { locked = true })

-----------------------------
---- Kill/restart shell ----
-----------------------------
hl.bind("CTRL + SUPER + SHIFT + R", hl.dsp.exec_cmd("qs -c caelestia kill"), { release = true })
hl.bind(
	"CTRL + SUPER + ALT + R",
	hl.dsp.exec_cmd("qs -c caelestia kill; sleep .1; caelestia shell -d"),
	{ release = true }
)

-----------------------------
---- Workspace navigation (via wsaction) ----
-----------------------------
for i = 1, 10 do
	local key = (i == 10) and 0 or i
	hl.bind(vars.kbGoToWs .. " + " .. key, wsaction("focus", "", i))
	hl.bind(vars.kbGoToWsGroup .. " + " .. key, wsaction("focus", "group", i))
	hl.bind(vars.kbMoveWinToWs .. " + " .. key, wsaction("move", "", i))
	hl.bind(vars.kbMoveWinToWsGroup .. " + " .. key, wsaction("move", "group", i))
end

-----------------------------
---- Window pip ----
-----------------------------
hl.bind(vars.kbWindowPip, hl.dsp.exec_cmd("caelestia resizer pip"))

-----------------------------
---- Utilities ----
-----------------------------
hl.bind("Print", hl.dsp.exec_cmd("caelestia screenshot"), { locked = true })
hl.bind("SUPER + SHIFT + S", hl.dsp.global("caelestia:screenshotFreeze"))
hl.bind("SUPER + SHIFT + ALT + S", hl.dsp.global("caelestia:screenshot"))
hl.bind("SUPER + ALT + R", hl.dsp.exec_cmd("caelestia record -s"))
hl.bind("CTRL + ALT + R", hl.dsp.exec_cmd("caelestia record"))
hl.bind("SUPER + SHIFT + ALT + R", hl.dsp.exec_cmd("caelestia record -r"))

-----------------------------
---- Clipboard and emoji picker ----
-----------------------------
hl.bind("SUPER + V", hl.dsp.exec_cmd("pkill fuzzel || caelestia clipboard"))
hl.bind("SUPER + ALT + V", hl.dsp.exec_cmd("pkill fuzzel || caelestia clipboard -d"))
hl.bind("SUPER + Period", hl.dsp.exec_cmd("pkill fuzzel || caelestia emoji -p"))
hl.bind(
	"CTRL + SHIFT + ALT + V",
	hl.dsp.exec_cmd('sleep 0.5s && ydotool type -d 1 "$(cliphist list | head -1 | cliphist decode)"'),
	{ locked = true }
)

-----------------------------
---- Testing ----
-----------------------------
hl.bind(
	"SUPER + ALT + F12",
	hl.dsp.exec_cmd(
		'notify-send -u low -i dialog-information-symbolic \'Test notification\' "Here\'s a really long message to test truncation and wrapping\\nYou can middle click or flick this notification to dismiss it!" -a \'Shell\' -A "Test1=I got it!" -A "Test2=Another action"'
	),
	{ locked = true }
)

-----------------------------
---- Gestures (shell-specific) ----
-----------------------------
-- 3-finger down: toggle special workspace (caelestia CLI handles animated toggle)
hl.gesture({
	fingers = vars.gestureFingers,
	direction = "down",
	action = function()
		hl.exec_cmd("caelestia toggle specialws")
	end,
})
