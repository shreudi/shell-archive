-- Core keybinds, always loaded regardless of active shell.
-- Ported from binds.conf (shared across all shells).
-- Shell-specific globals (matushell:*, caelestia:*) live in the shell modules.
local vars = require("variables")
local fn = require("hyprland.functions")

local hypr = os.getenv("HOME") .. "/.config/hypr"

--- App launches ---
hl.bind(vars.mainMod .. " + Return", hl.dsp.exec_cmd(vars.terminal))
hl.bind(vars.mainMod .. " + B", hl.dsp.exec_cmd(vars.browser))
hl.bind(vars.mainMod .. " + C", hl.dsp.exec_cmd(vars.editor))
hl.bind(vars.mainMod .. " + E", hl.dsp.exec_cmd(vars.fileExplorer))
hl.bind(vars.mainMod .. " + Space", function()
    local win = hl.get_active_window()
    if not win then return end
    if win.floating then
        -- Floating → tile
        hl.dispatch(hl.dsp.window.float({ action = "disable" }))
    else
        -- Tiled → float, resize to 900×600, center
        hl.dispatch(hl.dsp.window.float({ action = "enable" }))
        hl.dispatch(hl.dsp.window.resize({ x = 900, y = 600, relative = false }))
        hl.dispatch(hl.dsp.window.center())
    end
end)

--- Window management ---
hl.bind(vars.mainMod .. " + SHIFT + Q", hl.dsp.window.close())
hl.bind(vars.mainMod .. " + SHIFT + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
hl.bind(vars.superMod .. " + F", hl.dsp.window.fullscreen({ mode = "maximized" }))
hl.bind(vars.superMod .. " + R", hl.dsp.layout("togglesplit"))
hl.bind(vars.superMod .. " + W", hl.dsp.group.toggle())

hl.bind(vars.mainMod .. " + SHIFT + Down", hl.dsp.window.move({ direction = "d" }))
hl.bind(vars.mainMod .. " + SHIFT + Left", hl.dsp.window.move({ direction = "l" }))
hl.bind(vars.mainMod .. " + SHIFT + Right", hl.dsp.window.move({ direction = "r" }))
hl.bind(vars.mainMod .. " + SHIFT + Up", hl.dsp.window.move({ direction = "u" }))
hl.bind(vars.superMod .. " + SHIFT + H", hl.dsp.window.move({ direction = "l" }))
hl.bind(vars.superMod .. " + SHIFT + J", hl.dsp.window.move({ direction = "d" }))
hl.bind(vars.superMod .. " + SHIFT + K", hl.dsp.window.move({ direction = "u" }))
hl.bind(vars.superMod .. " + SHIFT + L", hl.dsp.window.move({ direction = "r" }))

-- Mouse move/resize (mouse-ness comes from the keyspec, not an opt)
hl.bind(vars.mainMod .. " + SHIFT + mouse:272", hl.dsp.window.drag(), { desc = "Move window" })
hl.bind(vars.mainMod .. " + SHIFT + mouse:273", hl.dsp.window.resize(), { desc = "Resize window" })

--- Window groups ---
hl.bind(vars.superMod .. " + Tab", hl.dsp.window.cycle_next(), { repeating = true })
hl.bind(vars.superMod .. " + SHIFT + Tab", hl.dsp.window.cycle_next({ next = false }), { repeating = true })
hl.bind(vars.superMod .. " + U", hl.dsp.window.move({ out_of_group = true }))
hl.bind(vars.superMod .. " + SHIFT + Comma", hl.dsp.group.lock_active())
hl.bind("CTRL + " .. vars.mainMod .. " + Tab", hl.dsp.group.next(), { repeating = true })
hl.bind("CTRL + SHIFT + " .. vars.mainMod .. " + Tab", hl.dsp.group.prev(), { repeating = true })

--- Window actions ---
hl.bind(vars.superMod .. " + P", hl.dsp.window.pin())
hl.bind(vars.superMod .. " + Z", hl.dsp.window.drag())
hl.bind(vars.superMod .. " + X", hl.dsp.window.resize())
hl.bind("CTRL + " .. vars.superMod .. " + Backslash", hl.dsp.window.center())
hl.bind("CTRL + " .. vars.superMod .. " + ALT + Backslash", function()
	hl.dispatch(hl.dsp.window.resize(fn.resize_by_screen(55, 70)))
	hl.dispatch(hl.dsp.window.center())
end)

--- Focus ---
hl.bind(vars.mainMod .. " + Down", hl.dsp.focus({ direction = "d" }))
hl.bind(vars.mainMod .. " + Left", hl.dsp.focus({ direction = "l" }))
hl.bind(vars.mainMod .. " + Right", hl.dsp.focus({ direction = "r" }))
hl.bind(vars.mainMod .. " + Up", hl.dsp.focus({ direction = "u" }))
hl.bind(vars.superMod .. " + H", hl.dsp.focus({ direction = "l" }))
hl.bind(vars.superMod .. " + J", hl.dsp.focus({ direction = "d" }))
hl.bind(vars.superMod .. " + K", hl.dsp.focus({ direction = "u" }))
hl.bind(vars.superMod .. " + L", hl.dsp.focus({ direction = "r" }))
hl.bind(vars.superMod .. " + End", hl.dsp.focus({ window = "last" }))
hl.bind(vars.superMod .. " + Home", hl.dsp.focus({ window = "first" }))
hl.bind(vars.mainMod .. " + Tab", hl.dsp.focus({ workspace = "previous" }))

--- Resize (percent via dynamic helpers; pixel via native relative delta) ---
hl.bind(vars.mainMod .. " + Equal", function()
	hl.dispatch(hl.dsp.window.resize(fn.resize_active_window(10, 0)))
end, { repeating = true })
hl.bind(vars.mainMod .. " + Minus", function()
	hl.dispatch(hl.dsp.window.resize(fn.resize_active_window(-10, 0)))
end, { repeating = true })
hl.bind(vars.mainMod .. " + SHIFT + Minus", function()
	hl.dispatch(hl.dsp.window.resize(fn.resize_active_window(0, -10)))
end, { repeating = true })
hl.bind(vars.mainMod .. " + SHIFT + Equal", function()
	hl.dispatch(hl.dsp.window.resize(fn.resize_active_window(0, 10)))
end, { repeating = true })
hl.bind(vars.superMod .. " + SHIFT + equal", function()
	hl.dispatch(hl.dsp.window.resize(fn.resize_active_window(0, 10)))
end, { repeating = true })
hl.bind(vars.superMod .. " + SHIFT + minus", function()
	hl.dispatch(hl.dsp.window.resize(fn.resize_active_window(0, -10)))
end, { repeating = true })
hl.bind(
	vars.superMod .. " + code:20",
	hl.dsp.window.resize({ x = -100, y = 0, relative = true }),
	{ desc = "Expand window left" }
)
hl.bind(
	vars.superMod .. " + code:21",
	hl.dsp.window.resize({ x = 100, y = 0, relative = true }),
	{ desc = "Shrink window left" }
)
hl.bind(vars.superMod .. " + CTRL + F", function()
	hl.dispatch(hl.dsp.window.resize(fn.resize_by_screen(100, 100)))
end)

--- Workspaces ---
for i = 1, 9 do
	hl.bind(vars.mainMod .. " + " .. i, hl.dsp.focus({ workspace = i }))
	hl.bind(vars.mainMod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end

--- Workspace navigation ---
hl.bind(vars.superMod .. " + Page_Down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(vars.superMod .. " + Page_Up", hl.dsp.focus({ workspace = "e-1" }))
hl.bind(vars.superMod .. " + mouse_down", hl.dsp.focus({ workspace = "+1" }))
hl.bind(vars.superMod .. " + mouse_up", hl.dsp.focus({ workspace = "-1" }))
hl.bind(vars.superMod .. " + SHIFT + Page_Down", hl.dsp.window.move({ workspace = "e+1" }))
hl.bind(vars.superMod .. " + SHIFT + Page_Up", hl.dsp.window.move({ workspace = "e-1" }))
hl.bind(vars.superMod .. " + CTRL + down", hl.dsp.window.move({ workspace = "e+1" }))
hl.bind(vars.superMod .. " + CTRL + mouse_down", hl.dsp.window.move({ workspace = "e+1" }))
hl.bind(vars.superMod .. " + CTRL + mouse_up", hl.dsp.window.move({ workspace = "e-1" }))
hl.bind(vars.superMod .. " + CTRL + up", hl.dsp.window.move({ workspace = "e-1" }))

--- Monitor focus/move ---
hl.bind(vars.superMod .. " + CTRL + H", hl.dsp.focus({ monitor = "l" }))
hl.bind(vars.superMod .. " + CTRL + J", hl.dsp.focus({ monitor = "d" }))
hl.bind(vars.superMod .. " + CTRL + K", hl.dsp.focus({ monitor = "u" }))
hl.bind(vars.superMod .. " + CTRL + L", hl.dsp.focus({ monitor = "r" }))
hl.bind(vars.superMod .. " + CTRL + left", hl.dsp.focus({ monitor = "l" }))
hl.bind(vars.superMod .. " + CTRL + right", hl.dsp.focus({ monitor = "r" }))
hl.bind(vars.superMod .. " + SHIFT + CTRL + H", hl.dsp.window.move({ monitor = "l" }))
hl.bind(vars.superMod .. " + SHIFT + CTRL + J", hl.dsp.window.move({ monitor = "d" }))
hl.bind(vars.superMod .. " + SHIFT + CTRL + K", hl.dsp.window.move({ monitor = "u" }))
hl.bind(vars.superMod .. " + SHIFT + CTRL + L", hl.dsp.window.move({ monitor = "r" }))
hl.bind(vars.superMod .. " + SHIFT + CTRL + down", hl.dsp.window.move({ monitor = "d" }))
hl.bind(vars.superMod .. " + SHIFT + CTRL + left", hl.dsp.window.move({ monitor = "l" }))
hl.bind(vars.superMod .. " + SHIFT + CTRL + right", hl.dsp.window.move({ monitor = "r" }))
hl.bind(vars.superMod .. " + SHIFT + CTRL + up", hl.dsp.window.move({ monitor = "u" }))

--- Layout ---
hl.bind(vars.superMod .. " + bracketleft", hl.dsp.layout("preselect l"))
hl.bind(vars.superMod .. " + bracketright", hl.dsp.layout("preselect r"))

--- Special workspaces ---
hl.bind("CTRL + SHIFT + Escape", hl.dsp.workspace.toggle_special("sysmon"))
hl.bind(vars.mainMod .. " + M", hl.dsp.workspace.toggle_special("music"))
hl.bind(vars.mainMod .. " + D", hl.dsp.workspace.toggle_special("communication"))
hl.bind(vars.mainMod .. " + T", hl.dsp.workspace.toggle_special("todo"))
hl.bind(vars.mainMod .. " + U", hl.dsp.workspace.toggle_special("special"))
hl.bind(vars.mainMod .. " + S", hl.dsp.workspace.toggle_special("magic"))
hl.bind(vars.superMod .. " + CTRL + SHIFT + U", hl.dsp.window.move({ workspace = "special:special" }))
hl.bind(vars.superMod .. " + CTRL + SHIFT + T", hl.dsp.window.move({ workspace = "special:todo" }))
hl.bind(vars.superMod .. " + CTRL + SHIFT + D", hl.dsp.window.move({ workspace = "special:communication" }))
hl.bind(vars.superMod .. " + CTRL + SHIFT + Escape", hl.dsp.window.move({ workspace = "special:sysmon" }))
hl.bind(vars.superMod .. " + CTRL + SHIFT + M", hl.dsp.window.move({ workspace = "special:music" }))
hl.bind(vars.superMod .. " + CTRL + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))
hl.bind(vars.superMod .. " + CTRL + SHIFT + up", hl.dsp.window.move({ workspace = "special:special" }))
hl.bind(vars.superMod .. " + CTRL + SHIFT + down", hl.dsp.window.move({ workspace = "e+0" }))

--- Volume ---
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
hl.bind(
	vars.mainMod .. " + SHIFT + M",
	hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),
	{ locked = true }
)
hl.bind(
	"XF86AudioRaiseVolume",
	hl.dsp.exec_cmd(
		"wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ " .. vars.volumeStep .. "%+"
	),
	{ locked = true, repeating = true }
)
hl.bind(
	"XF86AudioLowerVolume",
	hl.dsp.exec_cmd(
		"wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume @DEFAULT_AUDIO_SINK@ " .. vars.volumeStep .. "%-"
	),
	{ locked = true, repeating = true }
)

--- Utilities ---
hl.bind(vars.mainMod .. " + SHIFT + C", hl.dsp.exec_cmd("hyprpicker -a"))
hl.bind(
	vars.superMod .. " + ALT + H",
	hl.dsp.exec_cmd(
		'sh -c \'if [ "$(hyprshade current)" = "sharpen" ]; then hyprshade off; else hyprshade on sharpen; fi\''
	)
)

--- System ---
hl.bind(vars.superMod .. " + SHIFT + E", hl.dsp.exit())
hl.bind(vars.superMod .. " + SHIFT + P", hl.dsp.dpms())
hl.bind(vars.superMod .. " + SHIFT + G", hl.dsp.exec_cmd(hypr .. "/scripts/gamemode.sh"))
hl.bind(vars.superMod .. " + SHIFT + Q", hl.dsp.exec_cmd(hypr .. "/scripts/killapp.sh"))
hl.bind(vars.superMod .. " + SHIFT + K", hl.dsp.exec_cmd("hyprctl dispatch switchxkblayout all next"))
hl.bind(vars.superMod .. " + SHIFT + L", hl.dsp.exec_cmd("systemctl suspend"), { locked = true })
