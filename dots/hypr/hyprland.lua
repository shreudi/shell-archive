-- Hyprland Lua configuration entry point.
-- Order: scheme bootstrap → variables (with user overrides) → core modules →
-- matushell shell module → user free config.
local home = os.getenv("HOME")
local hypr = home .. "/.config/hypr"
local matus = home .. "/.config/matushell/hypr"
package.path = package.path .. ";" .. hypr .. "/?.lua"

-- User overrides live outside the deployed config dir (in matushell's own
-- config)
os.execute("mkdir -p '" .. matus .. "'")

-- Create a file if it doesn't exist, optionally with initial content
local function maybe_create(file, content)
    local f = io.open(file)

    if f then
        f:close()
        return
    end

    f = io.open(file, "w")
    if f then
        if content then f:write(content) end
        f:close()
    end
end

-- Copy src to dst, but only if dst doesn't already exist
local function maybe_copy(src, dst)
    local out = io.open(dst)
    if out then
        out:close()
        return
    end

    local input = io.open(src, "r")
    if not input then return end

    out = io.open(dst, "w")
    if out then
        out:write(input:read("*a"))
        out:close()
    end
    input:close()
end

-- Maybe set current colours to defaults
maybe_copy(hypr .. "/scheme/default.lua", hypr .. "/scheme/current.lua")

-- User variable overrides, merged over the defaults in variables.lua.
-- Loaded with dofile: their filenames collide with core modules on
-- package.path, and require() would resolve to the deployed defaults first.
maybe_create(matus .. "/variables.lua", "return {}\n")
local overrides = dofile(matus .. "/variables.lua")
if type(overrides) == "table" then
    local vars = require("variables")
    for k, v in pairs(overrides) do
        vars[k] = v
    end
end

-- Default monitor conf. Add your own hl.monitor() calls in user/hyprland.lua.
hl.monitor({
    output   = "",
    mode     = "highrr",
    position = "0x0",
    scale    = 1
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

-- Shell module (matushell)
require("shell.matus")

-- User free config: monitors, extra binds/rules, anything you want
maybe_create(
    matus .. "/hyprland.lua",
    '-- Free-form Hyprland config. Loaded after every core module.\n'
    .. 'local vars   = require("variables")\n'
    .. 'local scheme = require("scheme.current")\n'
    .. 'local fn     = require("hyprland.functions")\n'
)
dofile(matus .. "/hyprland.lua")
