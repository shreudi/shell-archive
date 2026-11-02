-- Core keybinds. matushell-specific globals
-- live in shell/matus.lua.
local vars             = require("variables")
local fn               = require("hyprland.functions")

-- Flags
local locked           = { locked = true }
local repeating        = { repeating = true }
local locked_repeating = { locked = true, repeating = true }

--- App launches ---
fn.create_bind(vars.kbTerminal, hl.dsp.exec_cmd(vars.terminal))
fn.create_bind(vars.kbBrowser, hl.dsp.exec_cmd(vars.browser))
fn.create_bind(vars.kbEditor, hl.dsp.exec_cmd(vars.editor))
fn.create_bind(vars.kbFileExplorer, hl.dsp.exec_cmd(vars.fileExplorer))
fn.create_bind(vars.kbSmartFloat, function()
    local win = hl.get_active_window()
    if not win then
        return
    end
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
fn.create_bind(vars.kbCloseWindow, hl.dsp.window.close())
fn.create_bind(vars.kbWindowFullscreen, hl.dsp.window.fullscreen({ mode = "fullscreen" }))
fn.create_bind(vars.kbWindowMaximized, hl.dsp.window.fullscreen({ mode = "maximized" }))
fn.create_bind(vars.kbToggleSplit, hl.dsp.layout("togglesplit"))
fn.create_bind(vars.kbToggleGroup, hl.dsp.group.toggle())

fn.create_bind(vars.kbWindowMoveLeft, hl.dsp.window.move({ direction = "l" }))
fn.create_bind(vars.kbWindowMoveDown, hl.dsp.window.move({ direction = "d" }))
fn.create_bind(vars.kbWindowMoveUp, hl.dsp.window.move({ direction = "u" }))
fn.create_bind(vars.kbWindowMoveRight, hl.dsp.window.move({ direction = "r" }))

-- Mouse move/resize
fn.create_bind(vars.kbMouseMove, hl.dsp.window.drag(), { desc = "Move window" })
fn.create_bind(vars.kbMouseResize, hl.dsp.window.resize(), { desc = "Resize window" })

--- Window groups ---
fn.create_bind(vars.kbWindowCycleNext, hl.dsp.window.cycle_next(), repeating)
fn.create_bind(vars.kbWindowCyclePrev, hl.dsp.window.cycle_next({ next = false }), repeating)
fn.create_bind(vars.kbUngroup, hl.dsp.window.move({ out_of_group = true }))
fn.create_bind(vars.kbGroupLockActive, hl.dsp.group.lock())
fn.create_bind(vars.kbGroupNext, hl.dsp.group.next(), repeating)
fn.create_bind(vars.kbGroupPrev, hl.dsp.group.prev(), repeating)

--- Window actions ---
fn.create_bind(vars.kbPinWindow, hl.dsp.window.pin())
fn.create_bind(vars.kbMoveWindow, hl.dsp.window.drag())
fn.create_bind(vars.kbResizeWindow, hl.dsp.window.resize())
fn.create_bind(vars.kbCenterWindow, hl.dsp.window.center())
fn.create_bind(vars.kbNormalizeWindow, function()
    hl.dispatch(hl.dsp.window.resize(fn.resize_by_screen(55, 70)))
    hl.dispatch(hl.dsp.window.center())
end)

--- Focus ---
fn.create_bind(vars.kbFocusLeft, hl.dsp.focus({ direction = "l" }))
fn.create_bind(vars.kbFocusDown, hl.dsp.focus({ direction = "d" }))
fn.create_bind(vars.kbFocusUp, hl.dsp.focus({ direction = "u" }))
fn.create_bind(vars.kbFocusRight, hl.dsp.focus({ direction = "r" }))
fn.create_bind(vars.kbFocusLastWindow, hl.dsp.focus({ window = "last" }))
fn.create_bind(vars.kbFocusFirstWindow, hl.dsp.focus({ window = "first" }))

--- Resize (percent via dynamic helpers; pixel via native relative delta) ---
fn.create_bind(vars.kbWindowIncreaseWidth, fn.resize_active_window(10, 0), repeating)
fn.create_bind(vars.kbWindowDecreaseWidth, fn.resize_active_window(-10, 0), repeating)
fn.create_bind(vars.kbWindowDecreaseHeight, fn.resize_active_window(0, -10), repeating)
fn.create_bind(vars.kbWindowIncreaseHeight, fn.resize_active_window(0, 10), repeating)
fn.create_bind(
    vars.kbWindowExpandLeft,
    hl.dsp.window.resize({ x = -100, y = 0, relative = true }),
    { desc = "Expand window left" }
)
fn.create_bind(
    vars.kbWindowShrinkLeft,
    hl.dsp.window.resize({ x = 100, y = 0, relative = true }),
    { desc = "Shrink window left" }
)
fn.create_bind(vars.kbWindowFillScreen, function()
    hl.dispatch(hl.dsp.window.resize(fn.resize_by_screen(100, 100)))
end)

--- Workspaces ---
for i = 1, 9 do
    fn.create_bind(fn.extend_keybind(vars.kbGoToWs, i), hl.dsp.focus({ workspace = i }))
    fn.create_bind(fn.extend_keybind(vars.kbMoveWinToWs, i), hl.dsp.window.move({ workspace = i }))
end

--- Workspace navigation ---
--- Need to manually interrupt the launcher on release open, since mouse events dont count it (Thanks Vaxry!!...)
local function with_launcher_interrupt(action)
    return function()
        hl.dispatch(hl.dsp.global("matushell:launcherInterrupt"))
        hl.dispatch(action)
    end
end

fn.create_bind(vars.kbNextWs, with_launcher_interrupt(hl.dsp.focus({ workspace = "+1" })))
fn.create_bind(vars.kbPrevWs, with_launcher_interrupt(hl.dsp.focus({ workspace = "-1" })))
fn.create_bind(vars.kbMoveWinToWsNext, with_launcher_interrupt(hl.dsp.window.move({ workspace = "+1" })))
fn.create_bind(vars.kbMoveWinToWsPrev, with_launcher_interrupt(hl.dsp.window.move({ workspace = "-1" })))
fn.create_bind(vars.kbCycleNextWs, with_launcher_interrupt(hl.dsp.focus({ workspace = "e+1" })))
fn.create_bind(vars.kbCyclePrevWs, with_launcher_interrupt(hl.dsp.focus({ workspace = "e-1" })))
fn.create_bind(vars.kbToggleLastWorkspace, hl.dsp.focus({ workspace = "previous" }))

--- Monitor focus/move ---
fn.create_bind(vars.kbFocusMonitorLeft, hl.dsp.focus({ monitor = "l" }))
fn.create_bind(vars.kbFocusMonitorDown, hl.dsp.focus({ monitor = "d" }))
fn.create_bind(vars.kbFocusMonitorUp, hl.dsp.focus({ monitor = "u" }))
fn.create_bind(vars.kbFocusMonitorRight, hl.dsp.focus({ monitor = "r" }))
fn.create_bind(vars.kbMoveMonitorLeft, hl.dsp.window.move({ monitor = "l" }))
fn.create_bind(vars.kbMoveMonitorDown, hl.dsp.window.move({ monitor = "d" }))
fn.create_bind(vars.kbMoveMonitorUp, hl.dsp.window.move({ monitor = "u" }))
fn.create_bind(vars.kbMoveMonitorRight, hl.dsp.window.move({ monitor = "r" }))

--- Layout ---
fn.create_bind(vars.kbPreselectLeft, hl.dsp.layout("preselect l"))
fn.create_bind(vars.kbPreselectRight, hl.dsp.layout("preselect r"))

--- Special workspaces (toggle + launch their app) ---
fn.create_bind(vars.kbSystemMonitorWs, fn.toggle_special_workspace("sysmon"))
fn.create_bind(vars.kbMusicWs, fn.toggle_special_workspace("music"))
fn.create_bind(vars.kbCommunicationWs, fn.toggle_special_workspace("communication"))
fn.create_bind(vars.kbTodoWs, fn.toggle_special_workspace("todo"))
fn.create_bind(vars.kbSpecialWs, hl.dsp.workspace.toggle_special("special"))
fn.create_bind(vars.kbMoveWinToWsSpecial, hl.dsp.window.move({ workspace = "special:special" }))
fn.create_bind(vars.kbMoveWinFromWsSpecial, hl.dsp.window.move({ workspace = "e+0" }))
fn.create_bind(vars.kbMoveWinToSysmon, hl.dsp.window.move({ workspace = "special:sysmon" }))
fn.create_bind(vars.kbMoveWinToMusic, hl.dsp.window.move({ workspace = "special:music" }))
fn.create_bind(vars.kbMoveWinToCommunication, hl.dsp.window.move({ workspace = "special:communication" }))
fn.create_bind(vars.kbMoveWinToTodo, hl.dsp.window.move({ workspace = "special:todo" }))

--- Volume ---
fn.create_bind(vars.kbMicMute, hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), locked)
fn.create_bind(vars.kbVolumeMute, hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), locked)
fn.create_bind(
    vars.kbVolumeUp,
    hl.dsp.exec_cmd(
        "wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ " ..
        vars.volumeStep .. "%+"
    ),
    locked_repeating
)
fn.create_bind(
    vars.kbVolumeDown,
    hl.dsp.exec_cmd(
        "wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume @DEFAULT_AUDIO_SINK@ " .. vars.volumeStep .. "%-"
    ),
    locked_repeating
)

--- System ---
fn.create_bind(vars.kbSwitchKeyboardLayout, hl.dsp.exec_cmd("hyprctl switchxkblayout all next"))
fn.create_bind(vars.kbSuspend, hl.dsp.exec_cmd("systemctl suspend"), locked)
