-- Animation profile selector. Reads .animation state (default m3-hybrid),
-- requires the matching self-contained profile under animations/, and binds the
-- Super+Alt+A cycle switcher. Reload re-runs this module so the new profile's
-- curves/animations re-register cleanly with no accumulation.
local fn = require("hyprland.functions")

local state_file = os.getenv("HOME") .. "/.config/hypr/.animation"

local profiles = { "m3-expressive", "m3-hybrid", "m3-standard", "simple" }

local function active_profile()
    local p = fn.read_state(state_file, "m3-hybrid")
    for _, name in ipairs(profiles) do
        if name == p then return p end
    end
    return "m3-hybrid"
end

require("animations." .. active_profile())

-- Cycle the animation profile forward, persist state, notify and reload so the
-- new profile's curves/animations take effect.
hl.bind("SUPER + ALT + A", function()
    local cur = active_profile()
    local nxt = profiles[1]
    for i = 1, #profiles do
        if profiles[i] == cur then
            nxt = profiles[(i % #profiles) + 1]
            break
        end
    end
    fn.write_state(state_file, nxt)
    hl.exec_cmd("notify-send -u low 'Animations' '" .. nxt .. "'")
    hl.exec_cmd("hyprctl reload")
end)
