pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components
import qs.Modules.Hub.Pages.Bar.Components

HubPageBase {
    id: root

    // --- Public API ---
    property string expandedSection: ""

    // --- Local State ---
    readonly property bool islandSupported: MatusConfig.bar.position === "left" || MatusConfig.bar.position === "right" || MatusConfig.bar.mode === "transparent" || (MatusConfig.bar.mode === "float" && MatusConfig.bar.floatStyle === "isolated") || (MatusConfig.bar.mode === "connected" && MatusConfig.bar.connectedShape === "isolated")
    readonly property bool isBarConnected: MatusConfig.bar.mode === "connected"
    // Glance options only make sense while the glance sits in the idle layout
    readonly property bool hasClock: MatusConfig.bar.island.layout.indexOf("clock") >= 0
    readonly property bool hasWeather: MatusConfig.bar.island.layout.indexOf("weather") >= 0
    readonly property bool hasNetwork: MatusConfig.bar.island.layout.indexOf("network") >= 0
    readonly property bool hasBattery: MatusConfig.bar.island.layout.indexOf("battery") >= 0
    readonly property bool clockShowDateVisible: root.hasClock && MatusConfig.bar.island.clock.style !== "pixel"
    readonly property bool clockPillSideVisible: root.hasClock && MatusConfig.bar.island.clock.style === "material"
    readonly property bool hasGlanceOptions: root.hasClock || root.hasWeather || root.hasNetwork || root.hasBattery

    // Border rounding helpers for dynamic glance option rows
    readonly property bool clockFirst: root.hasClock
    readonly property bool weatherFirst: !root.hasClock && root.hasWeather
    readonly property bool networkFirst: !root.hasClock && !root.hasWeather && root.hasNetwork
    readonly property bool batteryFirst: !root.hasClock && !root.hasWeather && !root.hasNetwork && root.hasBattery

    readonly property bool batteryLast: root.hasBattery
    readonly property bool networkLast: !root.hasBattery && root.hasNetwork
    readonly property bool weatherLast: !root.hasBattery && !root.hasNetwork && root.hasWeather
    readonly property bool clockPillSideLast: !root.hasBattery && !root.hasNetwork && !root.hasWeather && root.clockPillSideVisible
    readonly property bool clockShowDateLast: !root.hasBattery && !root.hasNetwork && !root.hasWeather && !root.clockPillSideVisible && root.clockShowDateVisible
    readonly property bool clockFormatLast: !root.hasBattery && !root.hasNetwork && !root.hasWeather && !root.clockPillSideVisible && !root.clockShowDateVisible && root.hasClock

    // --- Functions ---
    function resetDropdowns() {
        root.expandedSection = ""
    }

    title: "Dynamic Island"
    isSubPage: true

    // General
    HubSectionHeader {
        first: true
        text: "General"
    }

    MatusToggleRow {
        first: true
        last: true
        iconName: "pill"
        title: "Enable Dynamic Island"
        subtitle: !root.islandSupported ? "Only supported on Isolated and Transparent bar styles" : MatusConfig.bar.island.enabled ? ((MatusConfig.bar.position === "left" || MatusConfig.bar.position === "right") ? "Top-center Dynamic Island (replaces Dashboard)" : "Replaces the bar middle section with Dynamic Island") : "Disabled (middle section is shown)"
        active: root.islandSupported && MatusConfig.bar.island.enabled
        checked: MatusConfig.bar.island.enabled
        interactive: root.islandSupported
        onToggled: {
            if (root.islandSupported) {
                MatusConfig.bar.island.enabled = !MatusConfig.bar.island.enabled
                MatusLogger.log("Set", "Bar island enabled: " + MatusConfig.bar.island.enabled)
            }
        }
    }

    // Shape
    HubSectionHeader {
        first: false
        text: "Shape"
    }

    MatusConnectedRow {
        first: true
        last: false
        interactive: false
        iconName: "dock_to_bottom"
        title: "Island style"
        active: true
        subtitle: root.isBarConnected ? "Locked to Notch in connected bar mode" : (MatusConfig.bar.islandStyle === "notch" ? "Flush with top screen bezel notch" : "Floating dynamic island pill")

        rightChildren: [
            MatusConnectedButton {
                enabled: !root.isBarConnected
                mode: MatusConnectedButton.Mode.TextOnly
                model: root.isBarConnected ? ["Notch"] : ["Pill", "Notch"]
                currentIndex: root.isBarConnected ? 0 : (MatusConfig.bar.islandStyle === "notch" ? 1 : 0)
                onSelected: function (index) {
                    if (!root.isBarConnected) {
                        const style = index === 1 ? "notch" : "pill"
                        MatusConfig.bar.islandStyle = style
                        MatusLogger.log("Set", "Bar island style: " + style)
                    }
                }
            }
        ]
    }

    MatusStepperRow {
        visible: root.isBarConnected || MatusConfig.bar.islandStyle === "notch"
        first: false
        last: false
        title: "Round corner size"
        subtitle: "Rounding size of the concaved fillets joining the screen bezel"
        iconName: "rounded_corner"
        value: root.isBarConnected ? MatusConfig.bar.roundCornerSize : MatusConfig.bar.island.roundCornerSize
        from: 0
        to: 40
        stepSize: 2
        suffix: " px"
        onValueModified: function (newValue) {
            if (root.isBarConnected) {
                MatusConfig.bar.roundCornerSize = newValue
                MatusLogger.log("Set", "Bar connected round corner size: " + newValue + "px")
            } else {
                MatusConfig.bar.island.roundCornerSize = newValue
                MatusLogger.log("Set", "Island notch round corner size: " + newValue + "px")
            }
        }
    }

    MatusStepperRow {
        visible: root.islandSupported && !root.isBarConnected && MatusConfig.bar.islandStyle !== "notch"
        first: false
        last: false
        title: "Edge margin"
        subtitle: "Gap between the floating island and its screen edge"
        iconName: "swap_vert"
        value: MatusConfig.bar.island.edgeMargin
        from: 0
        to: 100
        stepSize: 2
        suffix: " px"
        onValueModified: function (newValue) {
            MatusConfig.bar.island.edgeMargin = newValue
            MatusLogger.log("Set", "Island edge margin: " + newValue + "px")
        }
    }

    MatusStepperRow {
        first: false
        last: !(MatusConfig.bar.position === "left" || MatusConfig.bar.position === "right")
        title: "Island height"
        subtitle: "Height of the compact dynamic island capsule"
        iconName: "height"
        value: MatusConfig.bar.island.height
        from: 20
        to: 60
        stepSize: 2
        suffix: " px"
        onValueModified: function (newValue) {
            MatusConfig.bar.island.height = newValue
            MatusLogger.log("Set", "Island height: " + newValue + "px")
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.bar.position === "left" || MatusConfig.bar.position === "right"
        first: false
        last: true
        interactive: false
        iconName: "keyboard_capslock"
        title: "Auto-hide island"
        active: MatusConfig.bar.island.autoHide !== "off"
        subtitle: MatusConfig.bar.island.autoHide === "smart" ? "Hide when windows are on screen" : MatusConfig.bar.island.autoHide === "always" ? "Always hide when not in use" : "Disabled"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Off", "Always", "Smart"]
                currentIndex: MatusConfig.bar.island.autoHide === "smart" ? 2 : MatusConfig.bar.island.autoHide === "always" ? 1 : 0
                onSelected: function (index) {
                    const mode = index === 0 ? "off" : index === 1 ? "always" : "smart"
                    MatusConfig.bar.island.autoHide = mode
                    MatusLogger.log("Set", "Island auto-hide: " + mode)
                }
            }
        ]
    }

    // Style
    HubSectionHeader {
        first: false
        text: "Style"
    }

    MatusToggleRow {
        first: true
        last: false
        iconName: "lens_blur"
        title: "Allow transparency"
        checked: MatusConfig.bar.island.transparent
        active: MatusConfig.bar.island.transparent
        subtitle: MatusConfig.bar.island.transparent ? "Island will be transparent and blurred when blur is enabled" : "Island will be opaque"
        onToggled: {
            MatusConfig.bar.island.transparent = !MatusConfig.bar.island.transparent
            MatusLogger.log("Set", "Island transparency: " + MatusConfig.bar.island.transparent)
        }
    }

    MatusConnectedRow {
        first: false
        last: true
        interactive: false
        iconName: "view_week"
        title: "Group style"
        active: true
        subtitle: MatusConfig.bar.island.groupStyle === "segmented" ? "Neighbouring glances fuse, ChromeOS style" : MatusConfig.bar.island.groupStyle === "none" ? "No glance backgrounds" : "Each glance gets its own floating pill"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Pills", "Segmented", "None"]
                currentIndex: MatusConfig.bar.island.groupStyle === "segmented" ? 1 : MatusConfig.bar.island.groupStyle === "none" ? 2 : 0
                onSelected: function (index) {
                    const style = index === 1 ? "segmented" : index === 2 ? "none" : "pills"
                    MatusConfig.bar.island.groupStyle = style
                    MatusLogger.log("Set", "Island group style: " + style)
                }
            }
        ]
    }

    // Idle layout — glance picker + ordering, BarHome-style
    HubSectionHeader {
        first: false
        text: "Idle Layout"
    }

    BarSectionLayout {
        first: false
        last: false
        sectionTitle: "Idle Row"
        sectionIcon: "dynamic_feed"
        layout: MatusConfig.bar.island.layout
        availableWidgets: IslandGlanceRegistry.getAvailableWidgets(MatusConfig.bar.island.layout)
        registry: IslandGlanceRegistry
        expandedSection: root.expandedSection
        hubState: root.hubState
        onToggleRequest: root.expandedSection = root.expandedSection === "Idle Row" ? "" : "Idle Row"
        onUpdate: function (list) {
            MatusConfig.bar.island.layout = list
            MatusLogger.log("Set", "Island idle layout: " + list.join(", "))
        }
    }

    // Per-glance options
    HubSectionHeader {
        visible: root.hasGlanceOptions
        first: false
        text: "Idle Glance Options"
    }

    // Clock options
    MatusConnectedRow {
        visible: root.hasClock
        first: root.clockFirst
        last: root.clockFormatLast
        interactive: false
        iconName: "schedule"
        title: "Clock format"
        active: true
        subtitle: MatusConfig.bar.island.clock.format === "hh:mm" ? "24-hour clock" : MatusConfig.bar.island.clock.format === "h:mm ap" ? "12-hour with am/pm" : "12-hour with AM/PM"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["24h", "am/pm", "AM/PM"]
                currentIndex: MatusConfig.bar.island.clock.format === "hh:mm" ? 0 : MatusConfig.bar.island.clock.format === "h:mm ap" ? 1 : 2
                onSelected: function (index) {
                    const format = index === 0 ? "hh:mm" : index === 1 ? "h:mm ap" : "h:mm AP"
                    MatusConfig.bar.island.clock.format = format
                    MatusLogger.log("Set", "Island clock format: " + format)
                }
            }
        ]
    }

    MatusToggleRow {
        visible: root.clockShowDateVisible
        first: false
        last: root.clockShowDateLast
        iconName: "date_range"
        title: "Show date in clock"
        active: MatusConfig.bar.island.clock.showDate
        subtitle: MatusConfig.bar.island.clock.showDate ? "Date shown before the time" : "Time only"
        checked: MatusConfig.bar.island.clock.showDate
        onToggled: {
            MatusConfig.bar.island.clock.showDate = !MatusConfig.bar.island.clock.showDate
            MatusLogger.log("Set", "Island clock show date: " + MatusConfig.bar.island.clock.showDate)
        }
    }

    MatusConnectedRow {
        visible: root.clockPillSideVisible
        first: false
        last: root.clockPillSideLast
        interactive: false
        iconName: "swap_horiz"
        title: "Time pill side"
        active: true
        subtitle: MatusConfig.bar.island.clock.pillSide === "left" ? "Time pill on the left of the date" : "Time pill on the right of the date"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Left", "Right"]
                currentIndex: MatusConfig.bar.island.clock.pillSide === "left" ? 0 : 1
                onSelected: function (index) {
                    const side = index === 0 ? "left" : "right"
                    MatusConfig.bar.island.clock.pillSide = side
                    MatusLogger.log("Set", "Island clock pill side: " + side)
                }
            }
        ]
    }

    // Weather options
    MatusConnectedRow {
        visible: root.hasWeather
        first: root.weatherFirst
        last: root.weatherLast
        interactive: false
        iconName: "swap_horiz"
        title: "Weather icon side"
        active: true
        subtitle: MatusConfig.bar.island.weather.iconSide === "right" ? "Icon on the right of the temperature" : "Icon on the left of the temperature"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Left", "Right"]
                currentIndex: MatusConfig.bar.island.weather.iconSide === "right" ? 1 : 0
                onSelected: function (index) {
                    const side = index === 1 ? "right" : "left"
                    MatusConfig.bar.island.weather.iconSide = side
                    MatusLogger.log("Set", "Island weather icon side: " + side)
                }
            }
        ]
    }

    // Network options
    MatusConnectedRow {
        visible: root.hasNetwork
        first: root.networkFirst
        last: root.networkLast
        interactive: false
        iconName: "stacked_bar_chart"
        title: "Network bar scale"
        active: true
        subtitle: MatusConfig.bar.island.network.bars === 4 ? "4-bar Android cell glyph" : "5-bar Android cell glyph"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["5 Bars", "4 Bars"]
                currentIndex: MatusConfig.bar.island.network.bars === 4 ? 1 : 0
                onSelected: function (index) {
                    const bars = index === 1 ? 4 : 5
                    MatusConfig.bar.island.network.bars = bars
                    MatusLogger.log("Set", "Island network bars: " + bars)
                }
            }
        ]
    }

    // Battery options
    MatusToggleRow {
        visible: root.hasBattery
        first: root.batteryFirst
        last: root.batteryLast
        iconName: "percent"
        title: "Show percentage"
        active: MatusConfig.bar.island.battery.showPercentage
        subtitle: MatusConfig.bar.island.battery.showPercentage ? "Display battery charge level text" : "Battery gauge only"
        checked: MatusConfig.bar.island.battery.showPercentage
        onToggled: {
            MatusConfig.bar.island.battery.showPercentage = !MatusConfig.bar.island.battery.showPercentage
            MatusLogger.log("Set", "Island battery show percentage: " + MatusConfig.bar.island.battery.showPercentage)
        }
    }

    // Glances & activities
    HubSectionHeader {
        text: "Rest Activities"
    }

    MatusToggleRow {
        first: true
        last: false
        iconName: "music_note"
        title: "Media playback"
        active: MatusConfig.bar.island.media
        subtitle: MatusConfig.bar.island.media ? "Show album art and mini visualiser while audio plays" : "Stay in idle state during playback"
        checked: MatusConfig.bar.island.media
        onToggled: {
            MatusConfig.bar.island.media = !MatusConfig.bar.island.media
            MatusLogger.log("Set", "Island media glance: " + MatusConfig.bar.island.media)
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "lyrics"
        title: "Show lyrics"
        active: MatusConfig.bar.island.media && MatusConfig.bar.island.mediaLyrics
        subtitle: !MatusConfig.bar.island.media ? "Requires media playback to be enabled" : (MatusConfig.bar.island.mediaLyrics ? "Display active lyric line instead of media title" : "Display media title only")
        checked: MatusConfig.bar.island.mediaLyrics
        interactive: MatusConfig.bar.island.media
        onToggled: {
            MatusConfig.bar.island.mediaLyrics = !MatusConfig.bar.island.mediaLyrics
            MatusLogger.log("Set", "Island media lyrics: " + MatusConfig.bar.island.mediaLyrics)
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "volume_up"
        title: "OSD glances"
        active: MatusConfig.bar.island.osd
        subtitle: MatusConfig.bar.island.osd ? "Show volume, brightness, and status glances in the island" : "Standalone OSD windows above the bar"
        checked: MatusConfig.bar.island.osd
        onToggled: {
            MatusConfig.bar.island.osd = !MatusConfig.bar.island.osd
            MatusLogger.log("Set", "Island OSD glances: " + MatusConfig.bar.island.osd)
        }
    }

    MatusToggleRow {
        first: false
        last: true
        iconName: "grid_view"
        title: "Workspace flash"
        active: MatusConfig.bar.island.workspaces
        subtitle: MatusConfig.bar.island.workspaces ? "Show workspace on every switch" : "Workspace switches are silent"
        checked: MatusConfig.bar.island.workspaces
        onToggled: {
            MatusConfig.bar.island.workspaces = !MatusConfig.bar.island.workspaces
            MatusLogger.log("Set", "Island workspace flash: " + MatusConfig.bar.island.workspaces)
        }
    }

    // Expanded State
    HubSectionHeader {
        text: "Expanded Activities"
    }

    MatusToggleRow {
        first: true
        last: false
        iconName: "power_settings_new"
        title: "Power menu face"
        active: MatusConfig.bar.island.power
        subtitle: MatusConfig.bar.island.power ? "Session actions expand inside the island" : "Centered power menu modal"
        checked: MatusConfig.bar.island.power
        onToggled: {
            MatusConfig.bar.island.power = !MatusConfig.bar.island.power
            MatusLogger.log("Set", "Island power menu face: " + MatusConfig.bar.island.power)
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "lock"
        title: "Polkit auth face"
        active: MatusConfig.bar.island.polkit
        subtitle: MatusConfig.bar.island.polkit ? "Authentication prompts expand inside the island" : "Floating authentication window"
        checked: MatusConfig.bar.island.polkit
        onToggled: {
            MatusConfig.bar.island.polkit = !MatusConfig.bar.island.polkit
            MatusLogger.log("Set", "Island polkit face: " + MatusConfig.bar.island.polkit)
        }
    }

    MatusToggleRow {
        first: false
        last: true
        iconName: "chat_bubble"
        title: "Notification popups face"
        active: MatusConfig.bar.island.notificationsPopup
        subtitle: MatusConfig.bar.island.notificationsPopup ? "Notification toasts expand inside the island" : "Floating notification toasts window"
        checked: MatusConfig.bar.island.notificationsPopup
        onToggled: {
            MatusConfig.bar.island.notificationsPopup = !MatusConfig.bar.island.notificationsPopup
            MatusLogger.log("Set", "Island notification popups face: " + MatusConfig.bar.island.notificationsPopup)
        }
    }
}
