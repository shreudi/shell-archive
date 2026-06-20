-- Shell router: reads ~/.config/hypr/.shell and requires the matching module.
-- Values: "matus" | "caelestia" | "off"
local fn = require("hyprland.functions")

local shell = fn.active_shell()

if shell == "matus" then
    require("hyprland.matus")
elseif shell == "caelestia" then
    require("hyprland.caelestia")
end
-- "off" loads no shell module
