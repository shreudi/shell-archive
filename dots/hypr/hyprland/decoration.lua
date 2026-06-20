local vars = require("variables")

hl.config({
    decoration = {
        rounding = vars.windowRounding,
        rounding_power = vars.windowRoundingPower,

        active_opacity = vars.activeWindowOpacity,
        inactive_opacity = vars.inactiveWindowOpacity,

        blur = {
            enabled = vars.blurEnabled,
            xray = vars.blurXray,
            special = vars.blurSpecialWs,
            ignore_opacity = true, -- Allows opacity blurring
            new_optimizations = true,
            popups = vars.blurPopups,
            input_methods = vars.blurInputMethods,
            size = vars.blurSize,
            passes = vars.blurPasses,
            noise = vars.blurNoise,
        },

        shadow = {
            enabled = vars.shadowEnabled,
            range = vars.shadowRange,
            render_power = vars.shadowRenderPower,
            offset = vars.shadowOffset,
            color = vars.shadowColour,
        },
    },
})
