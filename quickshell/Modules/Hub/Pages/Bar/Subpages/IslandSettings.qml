pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    // --- Visibility Helpers for Idle Section Border Rounding ---
    readonly property bool isSimple: MatusConfig.bar.island.style === "simple"
    readonly property bool isPixel: MatusConfig.bar.island.style === "pixel"
    readonly property bool isMaterial: MatusConfig.bar.island.style === "material"

    readonly property bool clockFormatVisible: MatusConfig.bar.island.showClock
    readonly property bool clockShowDateVisible: clockFormatVisible && !isPixel
    readonly property bool clockPillSideVisible: clockFormatVisible && isMaterial
    readonly property bool showWeatherVisible: !isPixel
    readonly property bool weatherDisplayed: showWeatherVisible && MatusConfig.bar.island.showWeather
    readonly property bool weatherIconSideVisible: weatherDisplayed
    readonly property bool dotSpacerVisible: isSimple && MatusConfig.bar.island.showClock && MatusConfig.bar.island.showWeather
    readonly property bool networkOptionsVisible: MatusConfig.bar.island.showNetwork
    readonly property bool batteryOptionsVisible: MatusConfig.bar.island.showBattery
    readonly property bool notifOptionsVisible: MatusConfig.bar.island.showNotifications
    readonly property bool hasOtherGlance: root.weatherDisplayed || MatusConfig.bar.island.showNetwork || (MatusConfig.bar.island.showBattery && MatusBatteryService.isPresent) || MatusConfig.bar.island.showNotifications

    title: "Dynamic Island"
    isSubPage: true

    // Shape
    HubSectionHeader {
        first: true
        text: "Shape"
    }

    MatusConnectedRow {
        first: true
        last: MatusConfig.bar.islandStyle !== "notch"
        interactive: false
        iconName: "dock_to_bottom"
        title: "Island style"
        active: true
        subtitle: MatusConfig.bar.islandStyle === "notch" ? "Flush with top screen bezel notch" : "Floating dynamic island pill"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Pill", "Notch"]
                currentIndex: MatusConfig.bar.islandStyle === "notch" ? 1 : 0
                onSelected: function (index) {
                    const style = index === 1 ? "notch" : "pill";
                    MatusConfig.bar.islandStyle = style;
                    MatusLogger.log("Set", "Bar island style: " + style);
                }
            }
        ]
    }

    MatusStepperRow {
        visible: MatusConfig.bar.islandStyle === "notch"
        first: false
        last: true
        title: "Round corner size"
        subtitle: "Rounding size of the concaved fillets joining the screen bezel"
        iconName: "rounded_corner"
        value: MatusConfig.bar.island.roundCornerRadius
        from: 0
        to: 40
        stepSize: 2
        suffix: " px"
        onValueModified: function (newValue) {
            MatusConfig.bar.island.roundCornerRadius = newValue;
            MatusLogger.log("Set", "Island notch round corner size: " + newValue + "px");
        }
    }

    // Rest State: Idle glances
    HubSectionHeader {
        first: false
        text: "Idle"
    }

    MatusConnectedRow {
        first: true
        last: false
        interactive: false
        iconName: "interests"
        title: "Preset mode"
        active: true
        subtitle: MatusConfig.bar.island.style === "material" ? "Material 3 expressive pills" : MatusConfig.bar.island.style === "pixel" ? "Google Pixel display digits" : "Clean simple glyphs and text"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Simple", "Material", "Pixel"]
                currentIndex: MatusConfig.bar.island.style === "material" ? 1 : MatusConfig.bar.island.style === "pixel" ? 2 : 0
                onSelected: function (index) {
                    const style = index === 1 ? "material" : index === 2 ? "pixel" : "simple";
                    MatusConfig.bar.island.style = style;
                    MatusLogger.log("Set", "Island preset mode: " + style);
                }
            }
        ]
    }

    MatusToggleRow {
        first: false
        last: root.isMaterial || root.dotSpacerVisible ? false : true
        iconName: "lens_blur"
        title: "Allow transparency"
        checked: MatusConfig.bar.island.transparent
        active: MatusConfig.bar.island.transparent
        subtitle: MatusConfig.bar.island.transparent ? "Island will be transparent and blurred when blur is enabled" : "Island will be opaque"
        onToggled: {
            MatusConfig.bar.island.transparent = !MatusConfig.bar.island.transparent;
            MatusLogger.log("Set", "Island transparency: " + MatusConfig.bar.island.transparent);
        }
    }

    MatusConnectedRow {
        visible: root.isMaterial
        first: false
        last: true
        interactive: false
        iconName: "view_week"
        title: "Group style"
        active: true
        subtitle: MatusConfig.bar.island.groupStyle === "segmented" ? "Neighbouring widgets fuse, ChromeOS style" : MatusConfig.bar.island.groupStyle === "none" ? "No widget backgrounds" : "Each widget gets its own floating pill"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Pills", "Segmented", "None"]
                currentIndex: MatusConfig.bar.island.groupStyle === "segmented" ? 1 : MatusConfig.bar.island.groupStyle === "none" ? 2 : 0
                onSelected: function (index) {
                    const style = index === 1 ? "segmented" : index === 2 ? "none" : "pills";
                    MatusConfig.bar.island.groupStyle = style;
                    MatusLogger.log("Set", "Island group style: " + style);
                }
            }
        ]
    }

    MatusToggleRow {
        visible: root.dotSpacerVisible
        first: false
        last: true
        iconName: "more_horiz"
        title: "Dot spacer"
        active: MatusConfig.bar.island.dotSpacer
        subtitle: MatusConfig.bar.island.dotSpacer ? "Show dot separator between clock and weather" : "Hide dot separator"
        checked: MatusConfig.bar.island.dotSpacer
        onToggled: {
            MatusConfig.bar.island.dotSpacer = !MatusConfig.bar.island.dotSpacer;
            MatusLogger.log("Set", "Island dot spacer: " + MatusConfig.bar.island.dotSpacer);
        }
    }

    // Clock
    HubSectionHeader {
        first: false
        text: "Idle Clock"
    }

    MatusToggleRow {
        first: true
        last: !root.clockFormatVisible
        iconName: "schedule"
        title: "Show clock"
        active: MatusConfig.bar.island.showClock
        subtitle: !root.hasOtherGlance && MatusConfig.bar.island.showClock ? "Clock stays on — the only active idle glance" : MatusConfig.bar.island.showClock ? "Display clock in idle state" : "Hide clock in idle state"
        checked: MatusConfig.bar.island.showClock
        onToggled: {
            // Idle never renders empty — the clock is the forced fallback glance
            if (MatusConfig.bar.island.showClock && !root.hasOtherGlance) {
                MatusLogger.warn("Set", "Island idle needs at least one glance — clock stays on");
                return;
            }
            MatusConfig.bar.island.showClock = !MatusConfig.bar.island.showClock;
            MatusLogger.log("Set", "Island show clock: " + MatusConfig.bar.island.showClock);
        }
    }

    MatusConnectedRow {
        visible: root.clockFormatVisible
        first: false
        last: !root.clockShowDateVisible && !root.clockPillSideVisible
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
                    const format = index === 0 ? "hh:mm" : index === 1 ? "h:mm ap" : "h:mm AP";
                    MatusConfig.bar.island.clock.format = format;
                    MatusLogger.log("Set", "Island clock format: " + format);
                }
            }
        ]
    }

    MatusToggleRow {
        visible: root.clockShowDateVisible
        first: false
        last: root.isSimple
        iconName: "date_range"
        title: "Show date in clock"
        active: MatusConfig.bar.island.clock.showDate
        subtitle: MatusConfig.bar.island.clock.showDate ? "Date shown before the time" : "Time only"
        checked: MatusConfig.bar.island.clock.showDate
        onToggled: {
            MatusConfig.bar.island.clock.showDate = !MatusConfig.bar.island.clock.showDate;
            MatusLogger.log("Set", "Island clock show date: " + MatusConfig.bar.island.clock.showDate);
        }
    }

    MatusConnectedRow {
        visible: root.clockPillSideVisible
        first: false
        last: true
        interactive: false
        iconName: "swap_horiz"
        title: "Pill side"
        active: true
        subtitle: MatusConfig.bar.island.clock.pillSide === "left" ? "Time pill on the left of the date" : "Time pill on the right of the date"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Left", "Right"]
                currentIndex: MatusConfig.bar.island.clock.pillSide === "left" ? 0 : 1
                onSelected: function (index) {
                    const side = index === 0 ? "left" : "right";
                    MatusConfig.bar.island.clock.pillSide = side;
                    MatusLogger.log("Set", "Island clock pill side: " + side);
                }
            }
        ]
    }

    // Weather
    HubSectionHeader {
        visible: root.showWeatherVisible
        first: false
        text: "Idle Weather"
    }

    MatusToggleRow {
        visible: root.showWeatherVisible
        first: true
        last: !root.weatherIconSideVisible
        iconName: "partly_cloudy_day"
        title: "Show weather"
        active: MatusConfig.bar.island.showWeather
        subtitle: MatusConfig.bar.island.showWeather ? "Display temperature and weather glyph" : "Hide weather glance"
        checked: MatusConfig.bar.island.showWeather
        onToggled: {
            if (MatusConfig.bar.island.showWeather && !MatusConfig.bar.island.showClock) {
                MatusConfig.bar.island.showClock = true;
                MatusLogger.log("Set", "Island show clock: true (fallback glance)");
            }
            MatusConfig.bar.island.showWeather = !MatusConfig.bar.island.showWeather;
            MatusLogger.log("Set", "Island show weather: " + MatusConfig.bar.island.showWeather);
        }
    }

    MatusConnectedRow {
        visible: root.weatherIconSideVisible
        first: false
        last: true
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
                    const side = index === 1 ? "right" : "left";
                    MatusConfig.bar.island.weather.iconSide = side;
                    MatusLogger.log("Set", "Island weather icon side: " + side);
                }
            }
        ]
    }

    // Network
    HubSectionHeader {
        first: false
        text: "Idle Network"
    }

    MatusToggleRow {
        first: true
        last: !root.networkOptionsVisible
        iconName: "signal_cellular_alt"
        title: "Show network"
        active: MatusConfig.bar.island.showNetwork
        subtitle: MatusConfig.bar.island.showNetwork ? "Display Android cell signal bars" : "Hide network indicator"
        checked: MatusConfig.bar.island.showNetwork
        onToggled: {
            MatusConfig.bar.island.showNetwork = !MatusConfig.bar.island.showNetwork;
            MatusLogger.log("Set", "Island show network: " + MatusConfig.bar.island.showNetwork);
        }
    }

    MatusConnectedRow {
        visible: root.networkOptionsVisible
        first: false
        last: false
        interactive: false
        iconName: "swap_horiz"
        title: "Network side"
        active: true
        subtitle: MatusConfig.bar.island.network.side === "left" ? "Placed on the left of clock & weather" : "Placed on the right of clock & weather"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Left", "Right"]
                currentIndex: MatusConfig.bar.island.network.side === "left" ? 0 : 1
                onSelected: function (index) {
                    const side = index === 0 ? "left" : "right";
                    MatusConfig.bar.island.network.side = side;
                    MatusLogger.log("Set", "Island network side: " + side);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: root.networkOptionsVisible
        first: false
        last: true
        interactive: false
        iconName: "stacked_bar_chart"
        title: "Bar scale"
        active: true
        subtitle: MatusConfig.bar.island.network.bars === 4 ? "4-bar Android cell glyph" : "5-bar Android cell glyph"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["5 Bars", "4 Bars"]
                currentIndex: MatusConfig.bar.island.network.bars === 4 ? 1 : 0
                onSelected: function (index) {
                    const bars = index === 1 ? 4 : 5;
                    MatusConfig.bar.island.network.bars = bars;
                    MatusLogger.log("Set", "Island network bars: " + bars);
                }
            }
        ]
    }

    // Battery
    HubSectionHeader {
        first: false
        text: "Idle Battery"
    }

    MatusToggleRow {
        first: true
        last: !root.batteryOptionsVisible
        iconName: "battery_charging_full"
        title: "Show battery"
        active: MatusConfig.bar.island.showBattery
        subtitle: !MatusBatteryService.isPresent ? "No battery detected (hidden when absent)" : (MatusConfig.bar.island.showBattery ? "Display battery indicator" : "Hide battery indicator")
        checked: MatusConfig.bar.island.showBattery
        onToggled: {
            MatusConfig.bar.island.showBattery = !MatusConfig.bar.island.showBattery;
            MatusLogger.log("Set", "Island show battery: " + MatusConfig.bar.island.showBattery);
        }
    }

    MatusConnectedRow {
        visible: root.batteryOptionsVisible
        first: false
        last: false
        interactive: false
        iconName: "swap_horiz"
        title: "Battery side"
        active: true
        subtitle: MatusConfig.bar.island.battery.side === "left" ? "Placed on the left of clock & weather" : "Placed on the right of clock & weather"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Left", "Right"]
                currentIndex: MatusConfig.bar.island.battery.side === "left" ? 0 : 1
                onSelected: function (index) {
                    const side = index === 0 ? "left" : "right";
                    MatusConfig.bar.island.battery.side = side;
                    MatusLogger.log("Set", "Island battery side: " + side);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: root.batteryOptionsVisible
        first: false
        last: false
        interactive: false
        iconName: "palette"
        title: "Battery style"
        active: true
        subtitle: MatusConfig.bar.island.battery.style === "simple" ? "Android status glyphs" : "Material custom capsule gauge with fill"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Material", "Simple"]
                currentIndex: MatusConfig.bar.island.battery.style === "simple" ? 1 : 0
                onSelected: function (index) {
                    const style = index === 1 ? "simple" : "material";
                    MatusConfig.bar.island.battery.style = style;
                    MatusLogger.log("Set", "Island battery style: " + style);
                }
            }
        ]
    }

    MatusToggleRow {
        visible: root.batteryOptionsVisible
        first: false
        last: true
        iconName: "percent"
        title: "Show percentage"
        active: MatusConfig.bar.island.battery.showPercentage
        subtitle: MatusConfig.bar.island.battery.showPercentage ? "Display battery charge level text" : "Battery gauge only"
        checked: MatusConfig.bar.island.battery.showPercentage
        onToggled: {
            MatusConfig.bar.island.battery.showPercentage = !MatusConfig.bar.island.battery.showPercentage;
            MatusLogger.log("Set", "Island battery show percentage: " + MatusConfig.bar.island.battery.showPercentage);
        }
    }

    // Notifications
    HubSectionHeader {
        first: false
        text: "Idle Notifications"
    }

    MatusToggleRow {
        first: true
        last: !root.notifOptionsVisible
        iconName: "notifications"
        title: "Show notifications"
        active: MatusConfig.bar.island.showNotifications
        subtitle: MatusConfig.bar.island.showNotifications ? "Display notification icon in idle state (with count when unread)" : "Hide notification glance"
        checked: MatusConfig.bar.island.showNotifications
        onToggled: {
            MatusConfig.bar.island.showNotifications = !MatusConfig.bar.island.showNotifications;
            MatusLogger.log("Set", "Island show notifications: " + MatusConfig.bar.island.showNotifications);
        }
    }

    MatusConnectedRow {
        visible: root.notifOptionsVisible
        first: false
        last: true
        interactive: false
        iconName: "swap_horiz"
        title: "Notification side"
        active: true
        subtitle: MatusConfig.bar.island.notifications.side === "left" ? "Placed on the left of clock & weather" : "Placed on the right of clock & weather"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Left", "Right"]
                currentIndex: MatusConfig.bar.island.notifications.side === "left" ? 0 : 1
                onSelected: function (index) {
                    const side = index === 0 ? "left" : "right";
                    MatusConfig.bar.island.notifications.side = side;
                    MatusLogger.log("Set", "Island notification side: " + side);
                }
            }
        ]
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
            MatusConfig.bar.island.media = !MatusConfig.bar.island.media;
            MatusLogger.log("Set", "Island media glance: " + MatusConfig.bar.island.media);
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
            MatusConfig.bar.island.osd = !MatusConfig.bar.island.osd;
            MatusLogger.log("Set", "Island OSD glances: " + MatusConfig.bar.island.osd);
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
            MatusConfig.bar.island.workspaces = !MatusConfig.bar.island.workspaces;
            MatusLogger.log("Set", "Island workspace flash: " + MatusConfig.bar.island.workspaces);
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
            MatusConfig.bar.island.power = !MatusConfig.bar.island.power;
            MatusLogger.log("Set", "Island power menu face: " + MatusConfig.bar.island.power);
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
            MatusConfig.bar.island.polkit = !MatusConfig.bar.island.polkit;
            MatusLogger.log("Set", "Island polkit face: " + MatusConfig.bar.island.polkit);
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
            MatusConfig.bar.island.notificationsPopup = !MatusConfig.bar.island.notificationsPopup;
            MatusLogger.log("Set", "Island notification popups face: " + MatusConfig.bar.island.notificationsPopup);
        }
    }
}
