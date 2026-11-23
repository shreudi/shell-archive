pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core

// HubSearchRegistry — Declarative in-memory search index of all settings across Matushell's 9 Garden Chapters.
// Provides sub-8ms keyword filtering and live control manipulation of MatusConfig settings.
Singleton {
    id: root

    // --- Public API ---
    readonly property int totalSettingsCount: catalog.length

    readonly property var catalog: [
        // 01 Style & Theming
        {
            chapterIdx: 0,
            subPageIdx: 3,
            section: "APPEARANCE",
            title: "Background blur",
            subtitle: "Blur shell surfaces (may reduce performance)",
            keywords: "blur effect transparent appearance visual glass",
            controlType: "toggle",
            iconName: "blur_on",
            configKey: "appearance.blurEnabled"
        },
        {
            chapterIdx: 0,
            subPageIdx: 3,
            section: "APPEARANCE",
            title: "Shadows",
            subtitle: "Drop shadow behind shell surfaces",
            keywords: "shadow drop depth elevation appearance",
            controlType: "toggle",
            iconName: "shadow",
            configKey: "appearance.shadowsEnabled"
        },
        {
            chapterIdx: 0,
            subPageIdx: 3,
            section: "APPEARANCE",
            title: "Bezel mode",
            subtitle: "Connected frame ring, bar, and dock render as pure black bezel",
            keywords: "bezel frame black edge border",
            controlType: "toggle",
            iconName: "fullscreen",
            configKey: "appearance.bezelMode"
        },
        {
            chapterIdx: 0,
            subPageIdx: 3,
            section: "APPEARANCE",
            title: "Base transparency",
            subtitle: "Opacity of shell root surfaces",
            keywords: "transparency opacity alpha glass",
            controlType: "slider",
            iconName: "dashboard",
            configKey: "appearance.baseTransparency",
            from: 0.1,
            to: 1.0,
            step: 0.05,
            unit: "%",
            defaultValue: 1.0
        },
        {
            chapterIdx: 0,
            subPageIdx: 3,
            section: "APPEARANCE",
            title: "Layer transparency",
            subtitle: "Opacity of container cards and floating panels",
            keywords: "transparency opacity layer card panel",
            controlType: "slider",
            iconName: "layers",
            configKey: "appearance.layerTransparency",
            from: 0.0,
            to: 1.0,
            step: 0.05,
            unit: "%",
            defaultValue: 1.0
        },
        {
            chapterIdx: 0,
            subPageIdx: 3,
            section: "APPEARANCE",
            title: "Corner roundness",
            subtitle: "Scale border radius (0 = sharp)",
            keywords: "corner radius round scale geometry roundness",
            controlType: "stepper",
            iconName: "rounded_corner",
            configKey: "appearance.radiusScale",
            from: 0,
            to: 10,
            step: 1,
            defaultValue: 0
        },
        {
            chapterIdx: 0,
            subPageIdx: 3,
            section: "APPEARANCE",
            title: "Padding scale",
            subtitle: "Scale component sizes and heights",
            keywords: "padding gap spacing margins scale size",
            controlType: "stepper",
            iconName: "padding",
            configKey: "appearance.paddingScale",
            from: 0,
            to: 10,
            step: 1,
            defaultValue: 0
        },
        {
            chapterIdx: 0,
            subPageIdx: 3,
            section: "APPEARANCE",
            title: "Font size scale",
            subtitle: "Scale all text sizes",
            keywords: "font size text scale typography",
            controlType: "stepper",
            iconName: "text_fields",
            configKey: "appearance.fontScale",
            from: 0,
            to: 10,
            step: 1,
            defaultValue: 0
        },
        {
            chapterIdx: 0,
            subPageIdx: 3,
            section: "APPEARANCE",
            title: "Spacing scale",
            subtitle: "Scale gaps and margins",
            keywords: "spacing gap margins scale",
            controlType: "stepper",
            iconName: "aspect_ratio",
            configKey: "appearance.spacingScale",
            from: 0,
            to: 10,
            step: 1,
            defaultValue: 0
        },
        {
            chapterIdx: 0,
            subPageIdx: 3,
            section: "APPEARANCE",
            title: "Animation duration scale",
            subtitle: "Lower is faster animation, higher is slower animation",
            keywords: "animation speed duration motion transition fast slow",
            controlType: "slider",
            iconName: "speed",
            configKey: "animation.speedScale",
            from: 50,
            to: 200,
            step: 10,
            unit: " %",
            defaultValue: 100
        },
        {
            chapterIdx: 0,
            subPageIdx: 0,
            section: "WALLPAPER",
            title: "Wallpaper picker",
            subtitle: "Browse local wallpapers, Wallhaven, and Wallpaper Engine workshop",
            keywords: "wallpaper background image wallhaven engine steam workshop",
            controlType: "nav"
        },
        {
            chapterIdx: 0,
            subPageIdx: 2,
            section: "THEME",
            title: "Colors and Theme",
            subtitle: "Configure dark/light theme, color schemes, and custom generator",
            keywords: "theme dark light mode scheme colors matugen palette",
            controlType: "nav"
        },
        {
            chapterIdx: 0,
            subPageIdx: 1,
            section: "WALLPAPER",
            title: "Wallpaper manager enabled",
            subtitle: "Control wallpaper rendering and parallax through Matushell",
            keywords: "wallpaper enabled active run",
            controlType: "toggle",
            configKey: "wallpaper.enabled"
        },
        {
            chapterIdx: 0,
            subPageIdx: 1,
            section: "PARALLAX",
            title: "Vertical parallax",
            subtitle: "Scroll wallpaper vertically on workspace switch",
            keywords: "parallax wallpaper vertical scroll movement",
            controlType: "toggle",
            configKey: "wallpaper.parallaxVertical"
        },
        {
            chapterIdx: 0,
            subPageIdx: 1,
            section: "PARALLAX",
            title: "Preferred wallpaper zoom",
            subtitle: "Scale factor for parallax effect (1.00 - 2.00)",
            keywords: "parallax zoom scale factor wallpaper",
            controlType: "slider",
            configKey: "wallpaper.parallaxZoom",
            from: 1.0,
            to: 2.0,
            step: 0.05
        },

        // 02 Background Widgets
        {
            chapterIdx: 1,
            subPageIdx: -1,
            section: "DESKTOP WIDGETS",
            title: "Desktop widgets enabled",
            subtitle: "Display background widgets on the desktop canvas",
            keywords: "desktop widgets background canvas",
            controlType: "toggle",
            configKey: "backgroundWidgets.enabled"
        },
        {
            chapterIdx: 1,
            subPageIdx: -1,
            section: "DESKTOP WIDGETS",
            title: "Global widget scale",
            subtitle: "Scale factor for all widgets on the desktop canvas",
            keywords: "widgets scale size zoom global canvas",
            controlType: "slider",
            configKey: "backgroundWidgets.globalScale",
            from: 0.5,
            to: 2.0,
            step: 0.1
        },
        {
            chapterIdx: 1,
            subPageIdx: 0,
            section: "CLOCKS",
            title: "Cookie clock",
            subtitle: "Material 3 morphing cookie shape clock widget",
            keywords: "clock cookie time shape material",
            controlType: "toggle",
            configKey: "backgroundWidgets.clock.cookie.enabled"
        },
        {
            chapterIdx: 1,
            subPageIdx: 1,
            section: "CLOCKS",
            title: "Pixel clock",
            subtitle: "Retro digital dot-matrix pixel clock widget",
            keywords: "clock pixel digital retro matrix",
            controlType: "toggle",
            configKey: "backgroundWidgets.clock.pixel.enabled"
        },
        {
            chapterIdx: 1,
            subPageIdx: 2,
            section: "CLOCKS",
            title: "Stacked clock",
            subtitle: "Two-line stacked hours and minutes typographic clock",
            keywords: "clock stacked typography big hours minutes",
            controlType: "toggle",
            configKey: "backgroundWidgets.clock.stacked.enabled"
        },
        {
            chapterIdx: 1,
            subPageIdx: 3,
            section: "CLOCKS",
            title: "Smooth clock",
            subtitle: "Analog dial clock with continuous seconds hand",
            keywords: "clock analog smooth dial hands",
            controlType: "toggle",
            configKey: "backgroundWidgets.clock.smooth.enabled"
        },
        {
            chapterIdx: 1,
            subPageIdx: 4,
            section: "WEATHER",
            title: "Weather pill",
            subtitle: "Compact horizontal weather pill with live temperature and condition icon",
            keywords: "weather pill temperature forecast compact",
            controlType: "toggle",
            configKey: "backgroundWidgets.weather.pill.enabled"
        },
        {
            chapterIdx: 1,
            subPageIdx: 5,
            section: "WEATHER",
            title: "Weather card",
            subtitle: "Multi-day forecast weather card with detailed conditions",
            keywords: "weather card forecast multi day temperature",
            controlType: "toggle",
            configKey: "backgroundWidgets.weather.card.enabled"
        },
        {
            chapterIdx: 1,
            subPageIdx: 6,
            section: "PRODUCTIVITY",
            title: "At a glance",
            subtitle: "Smart contextual widget for calendar events and weather",
            keywords: "glance calendar events smart contextual",
            controlType: "toggle",
            configKey: "backgroundWidgets.atAGlance.enabled"
        },
        {
            chapterIdx: 1,
            subPageIdx: 7,
            section: "PRODUCTIVITY",
            title: "Calendar widget",
            subtitle: "Month view desktop calendar with date highlights",
            keywords: "calendar month date agenda events",
            controlType: "toggle",
            configKey: "backgroundWidgets.calendar.enabled"
        },
        {
            chapterIdx: 1,
            subPageIdx: 8,
            section: "PRODUCTIVITY",
            title: "Todo list widget",
            subtitle: "Desktop task management checklist with task completion",
            keywords: "todo tasks checklist list items done",
            controlType: "toggle",
            configKey: "backgroundWidgets.todo.enabled"
        },
        {
            chapterIdx: 1,
            subPageIdx: 9,
            section: "PRODUCTIVITY",
            title: "Notes & scratchpad",
            subtitle: "Quick desktop notes editor with auto-save",
            keywords: "notes scratchpad text memo write editor",
            controlType: "toggle",
            configKey: "backgroundWidgets.notes.enabled"
        },
        {
            chapterIdx: 1,
            subPageIdx: 10,
            section: "PRODUCTIVITY",
            title: "Timers & stopwatch",
            subtitle: "Countdowns, stopwatch, and preset desktop timers",
            keywords: "timer stopwatch countdown alarm time",
            controlType: "toggle",
            configKey: "backgroundWidgets.timers.enabled"
        },
        {
            chapterIdx: 1,
            subPageIdx: 11,
            section: "SYSTEM",
            title: "System resources widget",
            subtitle: "Desktop monitors for CPU, memory, GPU, and disk",
            keywords: "resources cpu ram memory gpu disk monitor hardware",
            controlType: "toggle",
            configKey: "backgroundWidgets.resources.enabled"
        },
        {
            chapterIdx: 1,
            subPageIdx: 12,
            section: "SYSTEM",
            title: "Desktop media player",
            subtitle: "Album artwork, playback controls, and lyrics on desktop",
            keywords: "media player music spotify track lyrics album art",
            controlType: "toggle",
            configKey: "backgroundWidgets.media.enabled"
        },
        {
            chapterIdx: 1,
            subPageIdx: 13,
            section: "SYSTEM",
            title: "Desktop visualiser",
            subtitle: "Background audio spectrum bars driven by CAVA",
            keywords: "visualiser visualizer audio cava spectrum music bars",
            controlType: "toggle",
            configKey: "visualiser.enabled"
        },
        {
            chapterIdx: 1,
            subPageIdx: 16,
            section: "PERSONAL",
            title: "User profile card",
            subtitle: "Profile avatar, user badge, host info, and uptime",
            keywords: "user card profile avatar username host uptime",
            controlType: "toggle",
            configKey: "backgroundWidgets.usercard.enabled"
        },
        {
            chapterIdx: 1,
            subPageIdx: 18,
            section: "TOOLS",
            title: "Image converter widget",
            subtitle: "Desktop drop target to quickly convert images to PNG/JPG/WebP",
            keywords: "image converter format convert webp png jpg tools",
            controlType: "toggle",
            configKey: "backgroundWidgets.imageConverter.enabled"
        },
        {
            chapterIdx: 1,
            subPageIdx: 19,
            section: "MEDIA",
            title: "Lyrics widget",
            subtitle: "Desktop synced lyrics with playback follow and karaoke sweep",
            keywords: "lyrics music track song karaoke sweep lrc synced follow",
            controlType: "toggle",
            configKey: "backgroundWidgets.lyrics.enabled"
        },

        // 03 Status Bar
        {
            chapterIdx: 2,
            subPageIdx: 0,
            section: "BAR GEOMETRY",
            title: "Bar height",
            subtitle: "Height of the top status bar in pixels",
            keywords: "bar height size pixels thickness",
            controlType: "stepper",
            configKey: "bar.height",
            from: 32,
            to: 64,
            step: 2
        },
        {
            chapterIdx: 2,
            subPageIdx: 0,
            section: "BAR GEOMETRY",
            title: "Bar float edge margin",
            subtitle: "Outer spacing around floating status bar in pixels",
            keywords: "bar margin gap floating spacing edge",
            controlType: "stepper",
            configKey: "bar.floatEdgeMargin",
            from: 0,
            to: 32,
            step: 2
        },
        {
            chapterIdx: 2,
            subPageIdx: 0,
            section: "BAR GEOMETRY",
            title: "Bar auto-hide",
            subtitle: "Automatically hide the bar when windows overlap it",
            keywords: "bar autohide hide smart auto conceal",
            controlType: "toggle",
            configKey: "bar.autoHide"
        },
        {
            chapterIdx: 2,
            subPageIdx: 2,
            section: "DYNAMIC ISLAND",
            title: "Dynamic island enabled",
            subtitle: "Centered dynamic island replacing middle bar widgets",
            keywords: "island dynamic notch pill center status",
            controlType: "toggle",
            configKey: "bar.island.enabled"
        },
        {
            chapterIdx: 2,
            subPageIdx: 2,
            section: "DYNAMIC ISLAND",
            title: "Island power menu",
            subtitle: "Show power menu icon in the dynamic island",
            keywords: "island power menu shutdown reboot lock",
            controlType: "toggle",
            configKey: "bar.island.power"
        },
        {
            chapterIdx: 2,
            subPageIdx: 3,
            section: "WORKSPACES",
            title: "Workspaces widget",
            subtitle: "Configure workspace pills layout and styles",
            keywords: "workspaces icons apps pills hyprland virtual",
            controlType: "nav"
        },
        {
            chapterIdx: 2,
            subPageIdx: 5,
            section: "CLOCK",
            title: "Bar clock widget",
            subtitle: "Configure bar clock widget layout and date format",
            keywords: "clock seconds time bar digital date",
            controlType: "nav"
        },
        {
            chapterIdx: 2,
            subPageIdx: 13,
            section: "CONTROL CENTER",
            title: "Control center popout",
            subtitle: "Configure quick-toggles layout and volume sliders",
            keywords: "control center quick toggles volume brightness wifi bluetooth",
            controlType: "nav"
        },
        {
            chapterIdx: 2,
            subPageIdx: 16,
            section: "DASHBOARD",
            title: "Dashboard popout",
            subtitle: "Configure bar dashboard popout pages and widgets",
            keywords: "dashboard popout widgets clock timer notes weather",
            controlType: "nav"
        },

        // 04 Dock & Launcher
        {
            chapterIdx: 3,
            subPageIdx: 0,
            section: "DOCK",
            title: "Dock enabled",
            subtitle: "Application dock at the screen edge",
            keywords: "dock applications launcher drawer pins apps",
            controlType: "toggle",
            configKey: "dock.enabled"
        },
        {
            chapterIdx: 3,
            subPageIdx: 0,
            section: "DOCK",
            title: "Pin dock",
            subtitle: "Keep the dock visible instead of auto-hiding",
            keywords: "dock pinned pin autohide hide hover edge",
            controlType: "toggle",
            configKey: "dock.pinned"
        },
        {
            chapterIdx: 3,
            subPageIdx: 0,
            section: "DOCK",
            title: "Dock icon size",
            subtitle: "Pixel size of app icons in the dock",
            keywords: "dock icon size pixels apps",
            controlType: "stepper",
            configKey: "dock.iconSize",
            from: 24,
            to: 64,
            step: 4
        },

        // 05 Lockscreen
        {
            chapterIdx: 4,
            subPageIdx: 0,
            section: "LOCKSCREEN",
            title: "Lockscreen settings",
            subtitle: "Configure lockscreen widgets, clock styles, and PAM auth",
            keywords: "lockscreen lock pam auth security session",
            controlType: "nav"
        },
        {
            chapterIdx: 4,
            subPageIdx: 0,
            section: "LOCKSCREEN",
            title: "Lockscreen blur strength",
            subtitle: "Blur strength over background wallpaper",
            keywords: "lockscreen blur strength security privacy effect wallpaper",
            controlType: "slider",
            configKey: "lockscreen.blurStrength",
            from: 0,
            to: 100,
            step: 5
        },

        // 06 Services
        {
            chapterIdx: 5,
            subPageIdx: 0,
            section: "NIGHT LIGHT",
            title: "Night light",
            subtitle: "Reduce blue light to ease eye strain",
            keywords: "night light blue warm temperature gammastep wl-gammarelay",
            controlType: "toggle",
            configKey: "services.nightLight.enabled"
        },
        {
            chapterIdx: 5,
            subPageIdx: 0,
            section: "NIGHT LIGHT",
            title: "Color temperature (K)",
            subtitle: "Target color warmth in Kelvin",
            keywords: "temperature warmth kelvin blue light night",
            controlType: "slider",
            configKey: "services.nightLight.nightTemp",
            from: 1000,
            to: 8000,
            step: 250
        },
        {
            chapterIdx: 5,
            subPageIdx: 1,
            section: "IDLE & POWER",
            title: "Idle screen lock",
            subtitle: "Lock screen automatically when idle",
            keywords: "idle timeout sleep suspend lock power",
            controlType: "toggle",
            configKey: "services.idle.lockEnabled"
        },
        {
            chapterIdx: 5,
            subPageIdx: 1,
            section: "IDLE & POWER",
            title: "Lock timeout (seconds)",
            subtitle: "Seconds of inactivity before locking",
            keywords: "lock timeout idle seconds time",
            controlType: "stepper",
            configKey: "services.idle.lockTimeout",
            from: 60,
            to: 3600,
            step: 60
        },
        {
            chapterIdx: 5,
            subPageIdx: 2,
            section: "GAMEMODE",
            title: "Game mode",
            subtitle: "Optimise Hyprland performance and disable shell overlays during gaming",
            keywords: "gamemode performance direct scanout gaming fps",
            controlType: "toggle",
            configKey: "services.gamemode.enabled"
        },
        {
            chapterIdx: 5,
            subPageIdx: 3,
            section: "RECORDINGS",
            title: "Screen recording settings",
            subtitle: "Configure FPS, quality, and audio for recordings",
            keywords: "recording video audio sound screencast fps quality",
            controlType: "nav"
        },

        // 07 System & Devices
        {
            chapterIdx: 6,
            subPageIdx: 0,
            section: "DISPLAY",
            title: "Display & monitors",
            subtitle: "Monitors, resolution, refresh rates, and scaling (WIP)",
            keywords: "display monitor screen resolution refresh hz scaling mirror arrange",
            controlType: "nav"
        },
        {
            chapterIdx: 6,
            subPageIdx: 1,
            section: "CONNECTIVITY",
            title: "Network & Wi-Fi",
            subtitle: "Wi-Fi, ethernet, and VPN connections (WIP)",
            keywords: "network wifi ethernet vpn internet connection wireless",
            controlType: "nav"
        },
        {
            chapterIdx: 6,
            subPageIdx: 2,
            section: "CONNECTIVITY",
            title: "Connected devices & Bluetooth",
            subtitle: "Bluetooth devices and pairing (WIP)",
            keywords: "bluetooth devices pairing wireless headphones mouse keyboard",
            controlType: "nav"
        },
        {
            chapterIdx: 6,
            subPageIdx: 3,
            section: "AUDIO",
            title: "Audio & volume settings",
            subtitle: "App volume mixer and sound devices (WIP)",
            keywords: "audio volume sound mixer sink microphone speaker output input",
            controlType: "nav"
        },

        // 08 Plugins
        {
            chapterIdx: 7,
            subPageIdx: 0,
            section: "EXTENSIONS",
            title: "Plugins",
            subtitle: "Manage shell plugins and extensions (WIP)",
            keywords: "plugins extensions addons manage install",
            controlType: "nav"
        },

        // 09 About & Updates
        {
            chapterIdx: 8,
            subPageIdx: 0,
            section: "SYSTEM",
            title: "System updates",
            subtitle: "Check for system and shell updates (WIP)",
            keywords: "update upgrade packages system software",
            controlType: "nav"
        }
    ]

    // --- Functions ---
    function itemMatches(item, terms) {
        const haystack = ((item.title || "") + " " + (item.subtitle || "") + " " + (item.keywords || "") + " " + (item.section || "") + " " + (item.configKey || "")).toLowerCase()
        for (let t = 0; t < terms.length; t++) {
            if (haystack.indexOf(terms[t]) === -1)
                return false
        }
        return true
    }

    function search(query) {
        if (!query || query.trim() === "")
            return []

        const q = query.toLowerCase().trim()
        const terms = q.split(/\s+/).filter(t => t.length > 0)
        const results = []

        for (let i = 0; i < catalog.length; i++) {
            const item = catalog[i]
            if (itemMatches(item, terms)) {
                results.push(item)
                if (results.length >= 80)
                    break
            }
        }
        return results
    }

    function matchCount(chapterIdx, query) {
        if (!query || query.trim() === "")
            return 0

        const q = query.toLowerCase().trim()
        const terms = q.split(/\s+/).filter(t => t.length > 0)
        let count = 0

        for (let i = 0; i < catalog.length; i++) {
            const item = catalog[i]
            if (item.chapterIdx === chapterIdx && itemMatches(item, terms))
                count++
        }
        return count
    }
}
