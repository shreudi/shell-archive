-- Shell router: reads ~/.config/hypr/state/current-shell and requires the matching module.
-- Values: "matus" | "caelestia" | "off"
local switcher = require("shell.switcher")

local shell = switcher.active_shell()

if shell == "matus" then
	require("shell.matus")
elseif shell == "caelestia" then
	require("shell.caelestia")
end
-- "off" loads no shell module
