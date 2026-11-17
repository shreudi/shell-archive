pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core
import qs.Components.Shapes

// HubChapters — Garden Chapters metadata, tonal palette computation, and live status strings.
// Maps Matushell's real configuration domains into 6 consolidated Garden Chapters.
Singleton {
    id: root

    // --- Public API ---
    readonly property var chapters: [
        {
            number: "01",
            name: "Style & Theming",
            desc: "Wallpapers, colors, themes, fonts, scaling, and shell appearance.",
            iconName: "palette",
            shape: MaterialShape.Shape.Flower,
            hueType: "primary",
            action: {
                icon: "wallpaper",
                text: "Change wallpaper",
                target: "wallpaper"
            },
            subpages: [
                {
                    title: "Wallpaper picker",
                    iconName: "wallpaper_slideshow",
                    pageCompId: 1,
                    topPageIdx: 0
                },
                {
                    title: "Colors & theme",
                    iconName: "palette",
                    pageCompId: 2,
                    topPageIdx: 0
                },
                {
                    title: "Appearance & fonts",
                    iconName: "text_format",
                    pageCompId: 3,
                    topPageIdx: 0
                },
                {
                    title: "Wallpaper settings",
                    iconName: "image",
                    pageCompId: 4,
                    topPageIdx: 0
                }
            ]
        },
        {
            number: "02",
            name: "Background Widgets",
            desc: "Desktop canvas, interactive widgets, and 19 styleable widgets.",
            iconName: "widgets",
            shape: MaterialShape.Shape.Cookie12Sided,
            hueType: "tertiary",
            action: {
                icon: "widgets",
                text: "Toggle widgets",
                target: "widgets_toggle"
            },
            subpages: [
                {
                    title: "Cookie clock",
                    iconName: "schedule",
                    pageCompId: 1,
                    topPageIdx: 1
                },
                {
                    title: "Pixel clock",
                    iconName: "dialpad",
                    pageCompId: 2,
                    topPageIdx: 1
                },
                {
                    title: "Stacked clock",
                    iconName: "view_agenda",
                    pageCompId: 3,
                    topPageIdx: 1
                },
                {
                    title: "Smooth clock",
                    iconName: "access_time",
                    pageCompId: 19,
                    topPageIdx: 1
                },
                {
                    title: "Weather pill",
                    iconName: "cloud",
                    pageCompId: 4,
                    topPageIdx: 1
                },
                {
                    title: "Weather card",
                    iconName: "partly_cloudy_day",
                    pageCompId: 5,
                    topPageIdx: 1
                },
                {
                    title: "At a glance",
                    iconName: "dashboard",
                    pageCompId: 6,
                    topPageIdx: 1
                },
                {
                    title: "Calendar & events",
                    iconName: "calendar_today",
                    pageCompId: 7,
                    topPageIdx: 1
                },
                {
                    title: "Todo & tasks",
                    iconName: "checklist",
                    pageCompId: 8,
                    topPageIdx: 1
                },
                {
                    title: "Notes & scratchpad",
                    iconName: "description",
                    pageCompId: 9,
                    topPageIdx: 1
                },
                {
                    title: "Timers & stopwatch",
                    iconName: "hourglass_bottom",
                    pageCompId: 10,
                    topPageIdx: 1
                },
                {
                    title: "System resources",
                    iconName: "memory",
                    pageCompId: 11,
                    topPageIdx: 1
                },
                {
                    title: "Media player",
                    iconName: "music_note",
                    pageCompId: 12,
                    topPageIdx: 1
                },
                {
                    title: "Audio visualiser",
                    iconName: "graphic_eq",
                    pageCompId: 13,
                    topPageIdx: 1
                },
                {
                    title: "Custom image",
                    iconName: "image",
                    pageCompId: 14,
                    topPageIdx: 1
                },
                {
                    title: "Custom text",
                    iconName: "title",
                    pageCompId: 15,
                    topPageIdx: 1
                },
                {
                    title: "User profile card",
                    iconName: "person",
                    pageCompId: 16,
                    topPageIdx: 1
                },
                {
                    title: "Stickers",
                    iconName: "note",
                    pageCompId: 17,
                    topPageIdx: 1
                },
                {
                    title: "Image converter",
                    iconName: "transform",
                    pageCompId: 18,
                    topPageIdx: 1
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
            action: {
                icon: "tune",
                text: "Bar look",
                target: "bar_look"
            },
            subpages: [
                {
                    title: "Bar look & style",
                    iconName: "design_services",
                    pageCompId: 14,
                    topPageIdx: 2
                },
                {
                    title: "Widget grouping & styling",
                    iconName: "dashboard_customize",
                    pageCompId: 15,
                    topPageIdx: 2
                },
                {
                    title: "Dynamic island",
                    iconName: "crop_16_9",
                    pageCompId: 13,
                    topPageIdx: 2
                },
                {
                    title: "Workspaces",
                    iconName: "workspaces",
                    pageCompId: 3,
                    topPageIdx: 2
                },
                {
                    title: "System tray",
                    iconName: "shelf_auto_hide",
                    pageCompId: 12,
                    topPageIdx: 2
                },
                {
                    title: "Clock & date",
                    iconName: "schedule",
                    pageCompId: 1,
                    topPageIdx: 2
                },
                {
                    title: "Weather",
                    iconName: "partly_cloudy_day",
                    pageCompId: 2,
                    topPageIdx: 2
                },
                {
                    title: "System monitor",
                    iconName: "speed",
                    pageCompId: 4,
                    topPageIdx: 2
                },
                {
                    title: "Active window",
                    iconName: "desktop_windows",
                    pageCompId: 5,
                    topPageIdx: 2
                },
                {
                    title: "Audio visualiser",
                    iconName: "graphic_eq",
                    pageCompId: 6,
                    topPageIdx: 2
                },
                {
                    title: "Media player",
                    iconName: "music_note",
                    pageCompId: 7,
                    topPageIdx: 2
                },
                {
                    title: "Power profile",
                    iconName: "battery_charging_full",
                    pageCompId: 8,
                    topPageIdx: 2
                },
                {
                    title: "Power menu",
                    iconName: "power_settings_new",
                    pageCompId: 9,
                    topPageIdx: 2
                },
                {
                    title: "Control center",
                    iconName: "tune",
                    pageCompId: 10,
                    topPageIdx: 2
                },
                {
                    title: "OS icon",
                    iconName: "dvr",
                    pageCompId: 11,
                    topPageIdx: 2
                },
                {
                    title: "Clock tools",
                    iconName: "alarm",
                    pageCompId: 16,
                    topPageIdx: 2
                },
                {
                    title: "Dashboard",
                    iconName: "dashboard",
                    pageCompId: 17,
                    topPageIdx: 2
                }
            ]
        },
        {
            number: "04",
            name: "Dock & Launcher",
            desc: "Application dock, app pins, auto-hide, launcher search, and view modes.",
            iconName: "bottom_drawer",
            shape: MaterialShape.Shape.Cookie9Sided,
            hueType: "fixedBlue",
            action: {
                icon: "visibility",
                text: "Toggle auto-hide",
                target: "dock_autohide"
            },
            subpages: []
        },
        {
            number: "05",
            name: "Lockscreen",
            desc: "Lock screen widgets, clock styles, background blur, and PAM authentication.",
            iconName: "lock",
            shape: MaterialShape.Shape.Cookie6Sided,
            hueType: "fixedGreen",
            action: {
                icon: "lock",
                text: "Lock screen",
                target: "lockscreen"
            },
            subpages: []
        },
        {
            number: "06",
            name: "Services",
            desc: "System services: night light, idle keep-awake, game mode, recordings, notifications, and OSD.",
            iconName: "settings",
            shape: MaterialShape.Shape.Sunny,
            hueType: "neutral",
            action: {
                icon: "nightlight",
                text: "Toggle night light",
                target: "nightlight_toggle"
            },
            subpages: [
                {
                    title: "Night light",
                    iconName: "nightlight",
                    pageCompId: 1,
                    topPageIdx: 8
                },
                {
                    title: "Idle & sleep",
                    iconName: "schedule",
                    pageCompId: 2,
                    topPageIdx: 8
                },
                {
                    title: "Game mode",
                    iconName: "sports_esports",
                    pageCompId: 3,
                    topPageIdx: 8
                },
                {
                    title: "Screen recording",
                    iconName: "videocam",
                    pageCompId: 4,
                    topPageIdx: 8
                }
            ]
        }
    ]

    // --- Functions ---
    // Derives tonal color palette role tokens { cont, on, acc, accOn, row, well } from hueType
    function toneFor(hueType) {
        if (hueType === "primary") {
            return {
                cont: Theming.primaryContainer,
                on: Theming.primaryContainerOn,
                acc: Theming.primary,
                accOn: Theming.primaryOn,
                row: Theming.withAlpha(Theming.primaryContainer, 0.45),
                well: Theming.withAlpha(Theming.primaryContainer, 0.25)
            }
        } else if (hueType === "secondary") {
            return {
                cont: Theming.secondaryContainer,
                on: Theming.secondaryContainerOn,
                acc: Theming.secondary,
                accOn: Theming.secondaryOn,
                row: Theming.withAlpha(Theming.secondaryContainer, 0.45),
                well: Theming.withAlpha(Theming.secondaryContainer, 0.25)
            }
        } else if (hueType === "tertiary") {
            return {
                cont: Theming.tertiaryContainer,
                on: Theming.tertiaryContainerOn,
                acc: Theming.tertiary,
                accOn: Theming.tertiaryOn,
                row: Theming.withAlpha(Theming.tertiaryContainer, 0.45),
                well: Theming.withAlpha(Theming.tertiaryContainer, 0.25)
            }
        } else if (hueType === "fixedBlue") {
            const isDark = Theming.isDark
            const cont = isDark ? Qt.rgba(0.20, 0.17, 0.35, 1.0) : Qt.rgba(0.90, 0.87, 1.0, 1.0)
            const on = isDark ? Qt.rgba(0.90, 0.87, 1.0, 1.0) : Qt.rgba(0.12, 0.08, 0.28, 1.0)
            const acc = isDark ? Qt.rgba(0.79, 0.74, 1.0, 1.0) : Qt.rgba(0.38, 0.32, 0.65, 1.0)
            const accOn = isDark ? Qt.rgba(0.18, 0.13, 0.36, 1.0) : Qt.rgba(1.0, 1.0, 1.0, 1.0)
            return {
                cont: cont,
                on: on,
                acc: acc,
                accOn: accOn,
                row: Theming.withAlpha(cont, 0.45),
                well: Theming.withAlpha(cont, 0.25)
            }
        } else if (hueType === "fixedGreen") {
            const isDark = Theming.isDark
            const cont = isDark ? Qt.rgba(0.11, 0.27, 0.18, 1.0) : Qt.rgba(0.85, 0.98, 0.88, 1.0)
            const on = isDark ? Qt.rgba(0.85, 0.98, 0.88, 1.0) : Qt.rgba(0.05, 0.18, 0.09, 1.0)
            const acc = isDark ? Qt.rgba(0.58, 0.89, 0.66, 1.0) : Qt.rgba(0.18, 0.45, 0.26, 1.0)
            const accOn = isDark ? Qt.rgba(0.08, 0.22, 0.13, 1.0) : Qt.rgba(1.0, 1.0, 1.0, 1.0)
            return {
                cont: cont,
                on: on,
                acc: acc,
                accOn: accOn,
                row: Theming.withAlpha(cont, 0.45),
                well: Theming.withAlpha(cont, 0.25)
            }
        } else {
            return {
                cont: Theming.surfaceContainerHigh,
                on: Theming.surfaceOn,
                acc: Theming.secondary,
                accOn: Theming.secondaryOn,
                row: Theming.surfaceContainer,
                well: Theming.surfaceContainerLowest
            }
        }
    }

    // Dynamic live subtitle status for home bento tiles
    function statusText(chapterIdx) {
        if (chapterIdx === 0) {
            return (Theming.isDark ? "Dark" : "Light") + " · Auto palette · from wallpaper"
        } else if (chapterIdx === 1) {
            return "Widgets canvas · 19 desktop widgets"
        } else if (chapterIdx === 2) {
            return "Status bar · Dynamic Island · 17 popouts"
        } else if (chapterIdx === 3) {
            return "App dock · Launcher · Pinned apps"
        } else if (chapterIdx === 4) {
            return "WlSessionLock · Clock · Security"
        } else {
            return "Night light · Idle · Game mode · OSD"
        }
    }
}
