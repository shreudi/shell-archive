local vars = require("variables")

hl.config({
    input = {
        kb_layout = "us,jp",
        numlock_by_default = true,
        repeat_delay = 250,
        repeat_rate = 35,

        accel_profile = "flat",
        force_no_accel = false,
        sensitivity = -0.5,

        focus_on_close = 1,

        touchpad = {
            natural_scroll = true,
            disable_while_typing = vars.touchpadDisableTyping,
            scroll_factor = vars.touchpadScrollFactor,
        },
    },

    binds = {
        scroll_event_delay = 0,
    },

    cursor = {
        hotspot_padding = 1,
        no_hardware_cursors = true,
        hide_on_touch = true,
    },
})
