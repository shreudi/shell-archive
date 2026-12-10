pragma Singleton

import QtQuick
import Quickshell

// Catalog of every background widget type editable in edit mode. One entry per
// fixed config node (MatusConfig.backgroundWidgets.<configPath>); subPageIdx is
// the Hub settings subpage reused by the edit-mode options panel.
Singleton {
    id: root

    readonly property var entries: [
        {
            id: "clock.cookie",
            name: "Cookie Clock",
            category: "Clocks",
            icon: "schedule",
            subPageIdx: 1,
            configPath: "clock.cookie"
        },
        {
            id: "clock.pixel",
            name: "Pixel Clock",
            category: "Clocks",
            icon: "dialpad",
            subPageIdx: 2,
            configPath: "clock.pixel"
        },
        {
            id: "clock.stacked",
            name: "Stacked Clock",
            category: "Clocks",
            icon: "view_agenda",
            subPageIdx: 3,
            configPath: "clock.stacked"
        },
        {
            id: "clock.smooth",
            name: "Smooth Clock",
            category: "Clocks",
            icon: "access_time",
            subPageIdx: 4,
            configPath: "clock.smooth"
        },
        {
            id: "atAGlance",
            name: "At a Glance",
            category: "Info",
            icon: "dashboard",
            subPageIdx: 7,
            configPath: "atAGlance"
        },
        {
            id: "weather.pill",
            name: "Weather Pill",
            category: "Info",
            icon: "cloud",
            subPageIdx: 5,
            configPath: "weather.pill"
        },
        {
            id: "weather.card",
            name: "Weather Card",
            category: "Info",
            icon: "partly_cloudy_day",
            subPageIdx: 6,
            configPath: "weather.card"
        },
        {
            id: "calendar",
            name: "Calendar",
            category: "Info",
            icon: "calendar_today",
            subPageIdx: 8,
            configPath: "calendar"
        },
        {
            id: "resources",
            name: "System Resources",
            category: "Info",
            icon: "memory",
            subPageIdx: 12,
            configPath: "resources"
        },
        {
            id: "todo",
            name: "Todo Checklist",
            category: "Productivity",
            icon: "checklist",
            subPageIdx: 9,
            configPath: "todo"
        },
        {
            id: "notes",
            name: "Sticky Notes",
            category: "Productivity",
            icon: "description",
            subPageIdx: 10,
            configPath: "notes"
        },
        {
            id: "timers",
            name: "Productivity Timers",
            category: "Productivity",
            icon: "hourglass_bottom",
            subPageIdx: 11,
            configPath: "timers"
        },
        {
            id: "usercard",
            name: "User Card",
            category: "Productivity",
            icon: "person",
            subPageIdx: 17,
            configPath: "usercard"
        },
        {
            id: "media",
            name: "Media Player",
            category: "Media",
            icon: "music_note",
            subPageIdx: 13,
            configPath: "media"
        },
        {
            id: "lyrics",
            name: "Lyrics",
            category: "Media",
            icon: "lyrics",
            subPageIdx: 19,
            configPath: "lyrics"
        },
        {
            id: "visualiser",
            name: "Audio Visualiser",
            category: "Media",
            icon: "graphic_eq",
            subPageIdx: 14,
            configPath: "visualiser"
        },
        {
            id: "customText",
            name: "Custom Text",
            category: "Custom",
            icon: "title",
            subPageIdx: 16,
            configPath: "customText"
        },
        {
            id: "customImage",
            name: "Custom Images",
            category: "Custom",
            icon: "image",
            subPageIdx: 15,
            configPath: "customImage"
        },
        {
            id: "sticker",
            name: "Stickers",
            category: "Custom",
            icon: "note",
            subPageIdx: 18,
            configPath: "sticker"
        }
    ]

    function baseId(id) {
        if (!id)
            return ""
        var idx = id.indexOf(":")
        return idx >= 0 ? id.slice(0, idx) : id
    }

    function itemId(id) {
        if (!id)
            return ""
        var idx = id.indexOf(":")
        return idx >= 0 ? id.slice(idx + 1) : ""
    }

    function arrayListKey(id) {
        var b = root.baseId(id)
        if (b === "customImage")
            return "images"
        if (b === "sticker")
            return "stickers"
        return ""
    }

    function defaultArrayEntry(id) {
        var b = root.baseId(id)
        if (b === "customImage") {
            return {
                id: Date.now().toString(36) + "_1",
                path: "",
                size: 200,
                shape: "Rounded",
                cornerRadius: 24,
                x: -1,
                y: -1
            }
        }
        if (b === "sticker") {
            return {
                id: Date.now().toString(36) + "_1",
                path: "",
                size: 200,
                outlineWidth: 8,
                glowColor: "white",
                x: -1,
                y: -1
            }
        }
        return null
    }

    function get(id) {
        var b = root.baseId(id)
        for (var i = 0; i < root.entries.length; i++) {
            if (root.entries[i].id === b)
                return root.entries[i]
        }
        return null
    }

    function configNode(id) {
        var entry = root.get(id)
        if (!entry)
            return null
        if (entry.configPath === "visualiser")
            return MatusConfig.visualiser
        var node = MatusConfig.backgroundWidgets
        var parts = entry.configPath.split(".")
        for (var i = 0; i < parts.length; i++) {
            node = node[parts[i]]
            if (!node)
                return null
        }
        return node
    }

    function isEnabled(id) {
        var node = root.configNode(id)
        if (!node || node.enabled !== true)
            return false
        var listKey = root.arrayListKey(id)
        if (listKey !== "") {
            var list = node[listKey] || []
            var item = root.itemId(id)
            if (item !== "") {
                for (var i = 0; i < list.length; i++) {
                    if (list[i].id === item)
                        return true
                }
                return false
            }
            return list.length > 0
        }
        return true
    }
}
