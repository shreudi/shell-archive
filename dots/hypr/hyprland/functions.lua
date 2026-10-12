-- Shared Lua helpers: keybind registration with string-or-array keyspecs and
-- screen-relative/percentage resize builders. Pure functions (no side effects
-- on require); used by the keybind modules.

local function normalise_keybind(key)
    return key:gsub("%s+", ""):lower()
end

local function valid_keybind(key)
    return type(key) == "string" and key:match("%S") ~= nil
end

local function flatten_keybinds(keybinds, keys)
    keys = keys or {}

    if type(keybinds) == "table" then
        for _, keybind in pairs(keybinds) do
            flatten_keybinds(keybind, keys)
        end
    elseif valid_keybind(keybinds) then
        keys[#keys + 1] = keybinds
    end

    return keys
end

-- Bind an action to one keyspec string or an array of keyspecs. flags may be a
-- table or a function receiving each keyspec (for per-key flag overrides).
local function create_bind(keybinds, action, flags)
    local get_flags = type(flags) == "function" and flags or function()
        return flags
    end

    for _, key in ipairs(flatten_keybinds(keybinds)) do
        hl.bind(key, action, get_flags(key))
    end
end

local function extend_keybind(base, suffix)
    return valid_keybind(base) and base .. " + " .. suffix or nil
end

-- Absolute size table sized to x/y percent of the active monitor (for resize).
local function resize_by_screen(x, y)
    local screen = hl.get_active_monitor()
    if screen and type(screen.width) == "number" and type(screen.height) == "number" then
        if not (x == 0 and y == 0) then
            local w = (x and x > 0) and math.floor(screen.width * x / 100) or screen.width
            local h = (y and y > 0) and math.floor(screen.height * y / 100) or screen.height
            return { x = w, y = h, relative = false }
        end
    end
end

-- Percentage resize action for the active window; the delta direction is
-- adjusted for tiled windows based on screen position so positive values
-- always grow the window regardless of which side of a split it resides on.
local function resize_active_window(x, y)
    return function() -- returning the function so hl reloads everytime correctly
        local win = hl.get_active_window()
        if win and win.size then
            local w = (win.size.x * (x / 100)) or 800
            local h = (win.size.y * (y / 100)) or 600

            if win.floating == false then
                local monitor = win.monitor or hl.get_active_monitor()
                if monitor and monitor.width and monitor.height then
                    local scale = monitor.scale or 1
                    local mon_center_x = (monitor.x or 0) + (monitor.width / scale / 2)
                    local mon_center_y = (monitor.y or 0) + (monitor.height / scale / 2)

                    local win_center_x = (win.at.x or 0) + (win.size.x / 2)
                    local win_center_y = (win.at.y or 0) + (win.size.y / 2)

                    if win_center_x > mon_center_x then
                        w = -w
                    end
                    if win_center_y > mon_center_y then
                        h = -h
                    end
                end
            end

            hl.dispatch(hl.dsp.window.resize({ x = w, y = h, relative = true }))
        else
            hl.dispatch(hl.dsp.no_op())
        end
    end
end

return {
    create_bind          = create_bind,
    extend_keybind       = extend_keybind,
    flatten_keybinds     = flatten_keybinds,
    normalise_keybind    = normalise_keybind,
    resize_by_screen     = resize_by_screen,
    resize_active_window = resize_active_window,
}
