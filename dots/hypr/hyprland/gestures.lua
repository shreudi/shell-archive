local vars = require("variables")

hl.config({
    gestures = {
        workspace_swipe_distance                 = 700,
        workspace_swipe_cancel_ratio             = 0.15,
        workspace_swipe_min_speed_to_force       = 5,
        workspace_swipe_direction_lock           = true,
        workspace_swipe_direction_lock_threshold = 10,
        workspace_swipe_create_new               = true,
    },
})

-- Workspace swipe
hl.gesture({ fingers = vars.workspaceSwipeFingers, direction = "horizontal", action = "workspace" })

-- Overview gesture bridge (/dev/shm/matus-overview)
local OVERVIEW_PROG = "/dev/shm/matus-overview"
local OVERVIEW_SCALE = 400
local overviewFile = io.open(OVERVIEW_PROG, "w")
local overviewVelocity, overviewLastTime = 0, nil
local overviewTravel = 0

local function publish_overview(active, value)
    if not overviewFile then
        overviewFile = io.open(OVERVIEW_PROG, "w")
        if not overviewFile then return end
    end
    overviewFile:seek("set", 0)
    local payload = string.format("%d %.4f", active and 1 or 0, value)
    overviewFile:write(string.format("%-31s\n", payload))
    overviewFile:flush()
end

publish_overview(false, 0)

hl.gesture({
    fingers = vars.gestureFingers,
    direction = "vertical",
    disable_inhibit = true,
    action = {
        start = function(e)
            overviewTravel = 0
            overviewVelocity = 0
            overviewLastTime = e and e.time_ms or nil
            publish_overview(true, 0)
        end,
        update = function(e)
            local delta = (e and e.delta and e.delta.y) or 0
            local now = e and e.time_ms
            if now and overviewLastTime then
                local dt = (now - overviewLastTime) / 1000
                if dt > 0.001 then
                    local instant = -delta / (OVERVIEW_SCALE * dt)
                    overviewVelocity = overviewVelocity + 0.35 * (instant - overviewVelocity)
                end
            end
            overviewLastTime = now

            overviewTravel = overviewTravel - delta / OVERVIEW_SCALE
            publish_overview(true, overviewTravel)
        end,
        finish = function()
            publish_overview(false, overviewVelocity)
        end,
    },
})
-- Suspend (4-finger down)
hl.gesture({
    fingers   = vars.gestureFingersMore,
    direction = "down",
    action    = function()
        hl.exec_cmd(vars.sleepGestureCmd)
    end,
})
