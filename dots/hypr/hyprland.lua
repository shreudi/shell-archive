-- Hyprland Lua configuration entry point.
-- Replaces the old hyprland.conf — loaded by Hyprland's Lua config engine.
local home = os.getenv("HOME")
local hypr = home .. "/.config/hypr"
package.path = package.path .. ";" .. hypr .. "/?.lua"

-- Copy src to dst, but only if dst doesn't already exist
local function maybe_copy(src, dst)
	local out = io.open(dst)
	if out then
		out:close()
		return
	end
	local input = io.open(src, "r")
	if not input then
		return
	end
	out = io.open(dst, "w")
	if out then
		out:write(input:read("*a"))
		out:close()
	end
	input:close()
end

-- Initialize scheme (copy defaults on first boot)
maybe_copy(hypr .. "/scheme/default.lua", hypr .. "/scheme/current.lua")

-- Load base variables
local vars = require("variables")

-- Monitor
hl.monitor({
	output = "",
	mode = "highrr",
	position = "0x0",
	scale = "1",
	vrr = 2,
})

-- Core modules (order matters: settings before binds/rules)
require("hyprland.functions")
require("hyprland.env")
require("hyprland.general")
require("hyprland.input")
require("hyprland.decoration")
require("hyprland.group")
require("hyprland.misc")
require("hyprland.gestures")
require("hyprland.animations")
require("hyprland.execs")
require("hyprland.rules")
require("hyprland.keybinds")

-- Shell modules
require("shell.router")
require("shell.toggles")
