pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core

// Central metadata catalog for all bar widgets, their names, icons, subpage
// IDs, style options, and configuration property mappings.
Singleton {
    id: root

    // --- Public API ---
    readonly property list<var> allWidgets: [
        {
            id: "osIcon",
            name: "OS Icon",
            icon: "dvr",
            subPageIdx: 15,
            styleOptions: [
                {
                    text: "Simple",
                    value: "simple"
                },
                {
                    text: "Material",
                    value: "material"
                }
            ]
        },
        {
            id: "activeWindow",
            name: "Active Window",
            icon: "desktop_windows",
            subPageIdx: 9,
            styleOptions: []
        },
        {
            id: "mediaPlayer",
            name: "Media Player",
            icon: "music_note",
            subPageIdx: 11,
            styleOptions: [
                {
                    text: "Filled",
                    value: "filled"
                },
                {
                    text: "Outline",
                    value: "outline"
                },
                {
                    text: "Material",
                    value: "material"
                }
            ]
        },
        {
            id: "wallpaperToggle",
            name: "Wallpaper",
            icon: "wallpaper",
            subPageIdx: -1,
            styleOptions: [
                {
                    text: "Material",
                    value: "material"
                },
                {
                    text: "Simple",
                    value: "simple"
                }
            ]
        },
        {
            id: "colorPicker",
            name: "Color Picker",
            icon: "colorize",
            subPageIdx: -1,
            styleOptions: [
                {
                    text: "Material",
                    value: "material"
                },
                {
                    text: "Simple",
                    value: "simple"
                }
            ]
        },
        {
            id: "notes",
            name: "Notes",
            icon: "edit_note",
            subPageIdx: -1,
            styleOptions: [
                {
                    text: "Material",
                    value: "material"
                },
                {
                    text: "Simple",
                    value: "simple"
                }
            ]
        },
        {
            id: "powerMenuToggle",
            name: "Power Menu",
            icon: "power_settings_new",
            subPageIdx: 13,
            styleOptions: [
                {
                    text: "Simple",
                    value: "simple"
                },
                {
                    text: "Material",
                    value: "material"
                }
            ]
        },
        {
            id: "clock",
            name: "Clock",
            icon: "schedule",
            subPageIdx: 6,
            styleOptions: [
                {
                    text: "Simple",
                    value: "simple"
                },
                {
                    text: "Material",
                    value: "material"
                },
                {
                    text: "Pixel",
                    value: "pixel"
                }
            ]
        },
        {
            id: "clockTools",
            name: "Clock Tools",
            icon: "timer",
            subPageIdx: 16,
            styleOptions: []
        },
        {
            id: "weather",
            name: "Weather",
            icon: "cloudy",
            subPageIdx: 7,
            styleOptions: [
                {
                    text: "Material",
                    value: "material"
                },
                {
                    text: "Simple",
                    value: "simple"
                }
            ]
        },
        {
            id: "workspaces",
            name: "Workspaces",
            icon: "apps",
            subPageIdx: 4,
            styleOptions: [
                {
                    text: "Material",
                    value: "material"
                },
                {
                    text: "Gnome",
                    value: "gnome"
                },
                {
                    text: "Index",
                    value: "index"
                },
                {
                    text: "Ticks",
                    value: "ticks"
                }
            ]
        },
        {
            id: "systemTray",
            name: "System Tray",
            icon: "grid_view",
            subPageIdx: 5,
            styleOptions: []
        },
        {
            id: "taskbar",
            name: "Taskbar",
            icon: "apps",
            subPageIdx: 19,
            styleOptions: [
                {
                    text: "Simple",
                    value: "simple"
                },
                {
                    text: "Material",
                    value: "material"
                }
            ]
        },
        {
            id: "settingsToggle",
            name: "Settings",
            icon: "settings",
            subPageIdx: -1,
            styleOptions: [
                {
                    text: "Material",
                    value: "material"
                },
                {
                    text: "Simple",
                    value: "simple"
                }
            ]
        },
        {
            id: "systemMonitor",
            name: "System Monitor",
            icon: "memory",
            subPageIdx: 8,
            styleOptions: [
                {
                    text: "Filled",
                    value: "filled"
                },
                {
                    text: "Outline",
                    value: "outline"
                },
                {
                    text: "Simple",
                    value: "simple"
                }
            ]
        },
        {
            id: "controlCenterToggle",
            name: "Control Center",
            icon: "tune",
            subPageIdx: 14,
            styleOptions: [
                {
                    text: "Simple",
                    value: "simple"
                },
                {
                    text: "Material",
                    value: "material"
                }
            ]
        },
        {
            id: "powerProfileToggle",
            name: "Power Profile",
            icon: "battery_charging_full",
            subPageIdx: 12,
            styleOptions: [
                {
                    text: "Material",
                    value: "material"
                },
                {
                    text: "Simple",
                    value: "simple"
                }
            ]
        },
        {
            id: "notificationToggle",
            name: "Notifications",
            icon: "notifications",
            subPageIdx: 18,
            styleOptions: [
                {
                    text: "Material",
                    value: "material"
                },
                {
                    text: "Simple",
                    value: "simple"
                }
            ]
        },
        {
            id: "themeToggle",
            name: "Theme",
            icon: "light_mode",
            subPageIdx: -1,
            styleOptions: [
                {
                    text: "Material",
                    value: "material"
                },
                {
                    text: "Simple",
                    value: "simple"
                }
            ]
        },
        {
            id: "idleToggle",
            name: "Idle",
            icon: "visibility",
            subPageIdx: -1,
            styleOptions: [
                {
                    text: "Material",
                    value: "material"
                },
                {
                    text: "Simple",
                    value: "simple"
                }
            ]
        },
        {
            id: "audioVisualiser",
            name: "Audio Visualiser",
            icon: "graphic_eq",
            subPageIdx: 10,
            repeatable: true,
            styleOptions: []
        },
        {
            id: "dotSpacer",
            name: "Dot Spacer",
            icon: "lens",
            subPageIdx: -1,
            repeatable: true,
            styleOptions: []
        },
        {
            id: "verticalSpacer",
            name: "Vertical Spacer",
            icon: "align_self_stretch",
            subPageIdx: -1,
            repeatable: true,
            styleOptions: []
        }
    ]

    // --- Functions ---
    function getWidget(id) {
        for (let i = 0; i < root.allWidgets.length; i++) {
            if (root.allWidgets[i].id === id)
                return root.allWidgets[i]
        }
        return {
            id: id,
            name: id,
            icon: "widgets",
            subPageIdx: -1,
            styleOptions: []
        }
    }

    function getStyleOptions(id) {
        const w = root.getWidget(id)
        // Canonical order: "simple" always first so style pickers list consistently;
        return (w.styleOptions || []).slice().sort((a, b) => (b.value === "simple") - (a.value === "simple"))
    }

    function getAvailableWidgets(usedIds) {
        const used = usedIds || []
        return root.allWidgets.filter(w => w.repeatable || !used.includes(w.id))
    }

    function getStyleValue(id) {
        const w = MatusConfig.bar.widgets
        if (!w)
            return ""

        switch (id) {
        case "clock":
            return w.clock?.style ?? "material"
        case "weather":
            return w.weather?.style ?? "material"
        case "workspaces":
            return w.workspaces?.style ?? "material"
        case "mediaPlayer":
            return w.mediaPlayer?.style ?? "material"
        case "systemMonitor":
            return w.monitors?.style ?? "outline"
        case "powerProfileToggle":
            return w.powerProfile?.style ?? "material"
        case "powerMenuToggle":
            return w.powerMenu?.style ?? "material"
        case "controlCenterToggle":
            return w.controlCenter?.style ?? "material"
        case "osIcon":
            return w.osIcon?.style ?? "material"
        case "taskbar":
            return w.taskbar?.style ?? "simple"
        case "settingsToggle":
        case "notificationToggle":
        case "themeToggle":
        case "idleToggle":
        case "wallpaperToggle":
        case "colorPicker":
        case "notes":
            return MatusConfig.iconWidgetStyle(id)
        default:
            return ""
        }
    }

    function setStyleValue(id, value) {
        const w = MatusConfig.bar.widgets
        if (!w)
            return
        switch (id) {
        case "clock":
            w.clock.style = value
            MatusLogger.log("Set", "Clock style: " + value)
            break
        case "weather":
            w.weather.style = value
            MatusLogger.log("Set", "Weather style: " + value)
            break
        case "workspaces":
            w.workspaces.style = value
            MatusLogger.log("Set", "Workspace style: " + value)
            break
        case "mediaPlayer":
            w.mediaPlayer.style = value
            MatusLogger.log("Set", "Media player style: " + value)
            break
        case "systemMonitor":
            w.monitors.style = value
            MatusLogger.log("Set", "System monitor style: " + value)
            break
        case "powerProfileToggle":
            w.powerProfile.style = value
            MatusLogger.log("Set", "Power profile style: " + value)
            break
        case "powerMenuToggle":
            w.powerMenu.style = value
            MatusLogger.log("Set", "Power menu style: " + value)
            break
        case "controlCenterToggle":
            w.controlCenter.style = value
            MatusLogger.log("Set", "Control Center style: " + value)
            break
        case "osIcon":
            w.osIcon.style = value
            MatusLogger.log("Set", "OS icon style: " + value)
            break
        case "taskbar":
            w.taskbar.style = value
            MatusLogger.log("Set", "Taskbar style: " + value)
            break
        case "settingsToggle":
        case "notificationToggle":
        case "themeToggle":
        case "idleToggle":
        case "wallpaperToggle":
        case "colorPicker":
        case "notes":
            MatusConfig.setIconWidgetStyle(id, value)
            MatusLogger.log("Set", "Icon widget style (" + id + "): " + value)
            break
        }
    }

    function getStyleIndex(id) {
        const options = root.getStyleOptions(id)
        if (options.length === 0)
            return 0

        const current = root.getStyleValue(id)
        const idx = options.findIndex(opt => opt.value === current)
        return idx >= 0 ? idx : 0
    }

    function setStyleByIndex(id, index) {
        const options = root.getStyleOptions(id)
        if (index < 0 || index >= options.length)
            return
        root.setStyleValue(id, options[index].value)
    }
}
