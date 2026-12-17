pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core
import qs.Components.Shapes

// HubChapters — Garden Chapters metadata, tonal palette computation, and live status strings.
// Maps Matushell's real configuration domains into 9 Garden Chapters.
Singleton {
    id: root

    readonly property var chapters: [
        {
            number: "01",
            name: "Style & Theming",
            desc: "Wallpapers, colors, themes, fonts, scaling, and shell appearance.",
            iconName: "palette",
            shape: MaterialShape.Shape.Flower,
            hueType: "primary",
            variant: 0,
            subpages: [
                {
                    title: "Wallpaper Picker",
                    iconName: "wallpaper_slideshow",
                    pageCompId: -1
                },
                {
                    title: "Wallpaper Settings",
                    iconName: "image",
                    pageCompId: 1
                },
                {
                    title: "Colors and Theme",
                    iconName: "palette",
                    pageCompId: 2
                },
                {
                    title: "Appearance",
                    iconName: "text_format",
                    pageCompId: 3
                }
            ]
        },
        {
            number: "02",
            name: "Background Widgets",
            desc: "Desktop canvas, interactive widgets, and 20 styleable widgets.",
            iconName: "widgets",
            shape: MaterialShape.Shape.Cookie12Sided,
            hueType: "primary",
            variant: 2,
            subpages: [
                {
                    title: "Cookie clock",
                    iconName: "schedule",
                    pageCompId: 1
                },
                {
                    title: "Pixel clock",
                    iconName: "dialpad",
                    pageCompId: 2
                },
                {
                    title: "Stacked clock",
                    iconName: "view_agenda",
                    pageCompId: 3
                },
                {
                    title: "Smooth clock",
                    iconName: "access_time",
                    pageCompId: 4
                },
                {
                    title: "Weather pill",
                    iconName: "cloud",
                    pageCompId: 5
                },
                {
                    title: "Weather card",
                    iconName: "partly_cloudy_day",
                    pageCompId: 6
                },
                {
                    title: "At a glance",
                    iconName: "dashboard",
                    pageCompId: 7
                },
                {
                    title: "Calendar & events",
                    iconName: "calendar_today",
                    pageCompId: 8
                },
                {
                    title: "Todo & tasks",
                    iconName: "checklist",
                    pageCompId: 9
                },
                {
                    title: "Notes & scratchpad",
                    iconName: "description",
                    pageCompId: 10
                },
                {
                    title: "Timers & stopwatch",
                    iconName: "hourglass_bottom",
                    pageCompId: 11
                },
                {
                    title: "System resources",
                    iconName: "memory",
                    pageCompId: 12
                },
                {
                    title: "Media player",
                    iconName: "music_note",
                    pageCompId: 13
                },
                {
                    title: "Audio visualiser",
                    iconName: "graphic_eq",
                    pageCompId: 14
                },
                {
                    title: "Custom image",
                    iconName: "image",
                    pageCompId: 15
                },
                {
                    title: "Custom text",
                    iconName: "title",
                    pageCompId: 16
                },
                {
                    title: "User profile card",
                    iconName: "person",
                    pageCompId: 17
                },
                {
                    title: "Stickers",
                    iconName: "note",
                    pageCompId: 18
                },
                {
                    title: "Lyrics",
                    iconName: "lyrics",
                    pageCompId: 19
                },
                {
                    title: "Widget category",
                    iconName: "widgets",
                    pageCompId: 20
                }
            ]
        },
        {
            number: "03",
            name: "Status Bar",
            desc: "Status bar layout, Dynamic Island, widget grouping, popouts, and bar widgets.",
            iconName: "crop_16_9",
            shape: MaterialShape.Shape.Clover4Leaf,
            hueType: "secondary",
            variant: 1,
            subpages: [
                {
                    title: "Bar look & style",
                    iconName: "design_services",
                    pageCompId: 1,
                    group: "Look & layout"
                },
                {
                    title: "Widget grouping & styling",
                    iconName: "dashboard_customize",
                    pageCompId: 2,
                    group: "Look & layout"
                },
                {
                    title: "Dynamic island",
                    iconName: "sliders",
                    pageCompId: 3,
                    group: "Look & layout"
                },
                {
                    title: "Workspaces",
                    iconName: "workspaces",
                    pageCompId: 4,
                    group: "Widgets"
                },
                {
                    title: "System tray",
                    iconName: "shelf_auto_hide",
                    pageCompId: 5,
                    group: "Widgets"
                },
                {
                    title: "Clock & date",
                    iconName: "schedule",
                    pageCompId: 6,
                    group: "Widgets"
                },
                {
                    title: "Weather",
                    iconName: "partly_cloudy_day",
                    pageCompId: 7,
                    group: "Widgets"
                },
                {
                    title: "System monitor",
                    iconName: "speed",
                    pageCompId: 8,
                    group: "Widgets"
                },
                {
                    title: "Active window",
                    iconName: "desktop_windows",
                    pageCompId: 9,
                    group: "Widgets"
                },
                {
                    title: "Audio visualiser",
                    iconName: "graphic_eq",
                    pageCompId: 10,
                    group: "Widgets"
                },
                {
                    title: "Media player",
                    iconName: "music_note",
                    pageCompId: 11,
                    group: "Widgets"
                },
                {
                    title: "Power profile",
                    iconName: "battery_charging_full",
                    pageCompId: 12,
                    group: "Widgets"
                },
                {
                    title: "Power menu",
                    iconName: "power_settings_new",
                    pageCompId: 13,
                    group: "Widgets"
                },
                {
                    title: "Control center",
                    iconName: "tune",
                    pageCompId: 14,
                    group: "Widgets"
                },
                {
                    title: "OS icon",
                    iconName: "dvr",
                    pageCompId: 15,
                    group: "Widgets"
                },
                {
                    title: "Clock tools",
                    iconName: "alarm",
                    pageCompId: 16,
                    group: "Widgets"
                },
                {
                    title: "Dashboard",
                    iconName: "dashboard",
                    pageCompId: 17,
                    group: "Widgets"
                },
                {
                    title: "Notifications",
                    iconName: "notifications",
                    pageCompId: 18,
                    group: "Widgets"
                }
            ]
        },
        {
            number: "04",
            name: "Dock & Launcher",
            overviewTitle: "Dock",
            desc: "Application dock, app pins, auto-hide, launcher search, and view modes.",
            iconName: "bottom_drawer",
            shape: MaterialShape.Shape.Cookie9Sided,
            hueType: "primary",
            variant: 1,
            subpages: [
                {
                    title: "Launcher",
                    iconName: "apps",
                    pageCompId: 1
                }
            ]
        },
        {
            number: "05",
            name: "Lockscreen",
            desc: "Lock screen widgets, clock styles, background blur, and PAM authentication.",
            iconName: "lock",
            shape: MaterialShape.Shape.Cookie6Sided,
            hueType: "secondary",
            variant: 2,
            subpages: []
        },
        {
            number: "06",
            name: "Services",
            desc: "System services: night light, idle keep-awake, game mode, and screen recordings.",
            iconName: "settings",
            shape: MaterialShape.Shape.Sunny,
            hueType: "secondary",
            variant: 0,
            subpages: [
                {
                    title: "Night light",
                    iconName: "nightlight",
                    pageCompId: 1
                },
                {
                    title: "Idle & sleep",
                    iconName: "schedule",
                    pageCompId: 2
                },
                {
                    title: "Game mode",
                    iconName: "sports_esports",
                    pageCompId: 3
                },
                {
                    title: "Screen recording",
                    iconName: "videocam",
                    pageCompId: 4
                },
                {
                    title: "Notifications",
                    iconName: "notifications",
                    pageCompId: 5
                },
                {
                    title: "Sound effects",
                    iconName: "volume_up",
                    pageCompId: 6
                }
            ]
        },
        {
            number: "07",
            name: "System & Devices",
            desc: "Display, network connectivity, bluetooth devices, and audio volume.",
            iconName: "devices_other",
            shape: MaterialShape.Shape.Clover8Leaf,
            hueType: "tertiary",
            variant: 0,
            subpages: [
                {
                    title: "Display & monitors",
                    iconName: "desktop_windows",
                    pageCompId: 1
                },
                {
                    title: "Network & Wi-Fi",
                    iconName: "wifi",
                    pageCompId: 2
                },
                {
                    title: "Connected devices",
                    iconName: "devices",
                    pageCompId: 3
                },
                {
                    title: "Audio & sound",
                    iconName: "volume_up",
                    pageCompId: 4
                }
            ]
        },
        {
            number: "08",
            name: "Plugins",
            desc: "Shell extensions, custom modules, community plugins, and addon management.",
            iconName: "extension",
            shape: MaterialShape.Shape.Cookie4Sided,
            hueType: "tertiary",
            variant: 1,
            subpages: [
                {
                    title: "Plugins",
                    iconName: "extension",
                    pageCompId: 1
                }
            ]
        },
        {
            number: "09",
            name: "About & Updates",
            desc: "System updates, package manager status, shell versions, and user account.",
            iconName: "update",
            shape: MaterialShape.Shape.VerySunny,
            hueType: "tertiary",
            variant: 2,
            subpages: [
                {
                    title: "System updates",
                    iconName: "update",
                    pageCompId: 1
                },
                {
                    title: "User account",
                    iconName: "person",
                    pageCompId: 2
                }
            ]
        }
    ]

    // Helper for precise HSL color adjustment, preserving alpha and avoiding NaN
    function adjustHsl(col, deltaH, multS, multL) {
        var c = Qt.color(col)
        var h = c.hslHue
        var s = c.hslSaturation
        var l = c.hslLightness

        if (isNaN(h) || h < 0) {
            h = 0
        } else if (deltaH !== 0) {
            h = (h + deltaH + 1.0) % 1.0
        }

        if (isNaN(s))
            s = 0
        if (isNaN(l))
            l = 0

        if (multS !== 1.0)
            s = Math.max(0.0, Math.min(1.0, s * multS))
        if (multL !== 1.0)
            l = Math.max(0.0, Math.min(1.0, l * multL))

        return Qt.hsla(h, s, l, isNaN(c.a) ? 1.0 : c.a)
    }

    // Helper to tint an M3 surface tier with a thematic tint color
    function tintSurface(surfaceCol, tintCol, tintAmount) {
        var s = Qt.color(surfaceCol)
        var t = Qt.color(tintCol)
        var ratio = Math.max(0.0, Math.min(1.0, 1.0 - tintAmount))
        return Qt.rgba(ratio * s.r + (1.0 - ratio) * t.r, ratio * s.g + (1.0 - ratio) * t.g, ratio * s.b + (1.0 - ratio) * t.b, isNaN(s.a) ? 1.0 : s.a)
    }

    // Derives per-card tonal tokens { bg, cont, on, acc, accOn, row, well, hueType, variant }
    // from a hueType ("primary", "secondary", "tertiary") and variant index (0, 1, 2)
    function deriveTone(hueType, variant) {
        var baseCont, baseOn, baseAcc, baseAccOn
        if (hueType === "secondary") {
            baseCont = Theming.secondaryContainer
            baseOn = Theming.secondaryContainerOn
            baseAcc = Theming.secondary
            baseAccOn = Theming.secondaryOn
        } else if (hueType === "tertiary") {
            baseCont = Theming.tertiaryContainer
            baseOn = Theming.tertiaryContainerOn
            baseAcc = Theming.tertiary
            baseAccOn = Theming.tertiaryOn
        } else { // "primary"
            baseCont = Theming.primaryContainer
            baseOn = Theming.primaryContainerOn
            baseAcc = Theming.primary
            baseAccOn = Theming.primaryOn
        }

        var isDark = Theming.isDark
        var bg, on, acc, accOn

        if (variant === 1) {
            // Variant 1: Vibrant & warm-shifted (higher saturation, subtle warm hue nudge)
            var deltaH = 0.008
            var multS = 1.12
            var multL = isDark ? 1.04 : 0.97
            bg = adjustHsl(baseCont, deltaH, multS, multL)
            on = adjustHsl(baseOn, deltaH, 1.0, 1.0)
            acc = adjustHsl(baseAcc, deltaH, 1.07, isDark ? 1.02 : 0.98)
            accOn = adjustHsl(baseAccOn, deltaH, 1.0, 1.0)
        } else if (variant === 2) {
            // Variant 2: Deep & cool-shifted (rich tone, subtle cool hue nudge)
            var deltaH = -0.008
            var multS = isDark ? 0.98 : 1.06
            var multL = isDark ? 0.95 : 0.96
            bg = adjustHsl(baseCont, deltaH, multS, multL)
            on = adjustHsl(baseOn, deltaH, 1.0, 1.0)
            acc = adjustHsl(baseAcc, deltaH, 1.04, isDark ? 0.98 : 1.02)
            accOn = adjustHsl(baseAccOn, deltaH, 1.0, 1.0)
        } else {
            // Variant 0: Canonical M3 role derivation
            bg = baseCont
            on = baseOn
            acc = baseAcc
            accOn = baseAccOn
        }

        // Tinted surface containers for lowest container, rows (normal container), and items on top
        var surfaceCont = tintSurface(Theming.surfaceContainer, bg, 0.22)
        var surfaceContLow = tintSurface(Theming.surfaceContainerLow, bg, 0.28)
        var surfaceContHigh = tintSurface(Theming.surfaceContainerHigh, bg, 0.22)
        var surfaceContHighest = tintSurface(Theming.surfaceContainerHighest, bg, 0.22)

        return {
            bg: bg,
            cont: bg // alias for backwards compatibility
            ,
            on: on,
            onVariant: Theming.surfaceVariantOn,
            acc: acc,
            accOn: accOn,
            surfaceCont: surfaceCont,
            surfaceContLow: surfaceContLow,
            surfaceContHigh: surfaceContHigh,
            surfaceContHighest: surfaceContHighest,
            row: Theming.withAlpha(surfaceCont, MatusConfig.appearance.layerTransparency),
            well: Theming.withAlpha(surfaceContHigh, MatusConfig.appearance.layerTransparency),
            frame: Theming.withAlpha(surfaceContLow, MatusConfig.appearance.layerTransparency),
            pill: surfaceContHighest,
            pillOn: on,
            border: Theming.withAlpha(Theming.outlineVariant, 0.5),
            hueType: hueType,
            variant: variant
        }
    }

    // Resolves card tone by chapter index (0..8), chapter object, or hueType string
    function toneFor(target) {
        if (typeof target === "number") {
            const ch = root.chapters[target]
            if (ch) {
                return deriveTone(ch.hueType ?? "primary", ch.variant ?? 0)
            }
        } else if (typeof target === "object" && target !== null) {
            return deriveTone(target.hueType ?? "primary", target.variant ?? 0)
        } else if (typeof target === "string") {
            return deriveTone(target, 0)
        }
        return deriveTone("primary", 0)
    }

    function cardTone(idx) {
        return toneFor(idx)
    }
}
