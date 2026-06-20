-- Shared Lua helpers: state-file readers/writers, workspace-group dispatch,
-- and screen-relative resize builders. Pure functions (no side effects on
-- require); used by keybind/gesture modules and the shell/animation selectors.

local home = os.getenv("HOME")
local hypr = home .. "/.config/hypr"

-- Read a single-line state file, returning default when missing/empty.
local function read_state(file, default)
    local f = io.open(file)
    if not f then return default end
    local v = f:read("*l")
    f:close()
    v = v and v:gsub("%s", "") or ""
    if v == "" then return default end
    return v
end

-- Write a value to a single-line state file.
local function write_state(file, value)
    local f = io.open(file, "w")
    if f then
        f:write(value)
        f:close()
    end
end

-- Active shell name: "matus" | "caelestia" | "off" (default "matus")
local function active_shell()
    return read_state(hypr .. "/.shell", "matus")
end

-- Cycle to the next shell (matus -> caelestia -> matus). "off" is only entered
-- via the explicit off toggle, never from the cycle.
local shell_order = { "matus", "caelestia" }
local function next_shell(current)
    for i = 1, #shell_order do
        if shell_order[i] == current then
            return shell_order[(i % #shell_order) + 1]
        end
    end
    return shell_order[1]
end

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

-- Relative size table scaling the active window by x/y percent of its size.
local function resize_active_window(x, y)
    local win = hl.get_active_window()
    if win and win.size then
        local w = (win.size.x * (x / 100)) or 800
        local h = (win.size.y * (y / 100)) or 600
        return { x = w, y = h, relative = true }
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

        hl.dispatch(hl.dsp.window.resize(resize_by_screen(x_percent, y_percent)))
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

return {
    read_state            = read_state,
    write_state           = write_state,
    active_shell          = active_shell,
    next_shell            = next_shell,
    wsaction              = wsaction,
    resize_by_screen      = resize_by_screen,
    resize_active_window  = resize_active_window,
    resizer               = resizer,
    move_actions          = move_actions,
}
