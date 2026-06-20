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

-- Apply gamemode overrides (if gamemode.lua exists and is non-empty).
-- Merged into vars before core modules load so every module picks up overrides.
do
	local f = io.open(hypr .. "/state/gamemode.lua")
	if f then
		local content = f:read("*a")
		f:close()
		if content and content:match("%S") then
			local overrides = require("state.gamemode")
			if type(overrides) == "table" then
				for k, v in pairs(overrides) do
					vars[k] = v
				end
			end
		end
	end
end

-- Monitor
hl.monitor({
	output = "DP-3",
	mode = "1920x1080@200",
	position = "0x0",
	scale = "1",
	bitdepth = 10,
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
