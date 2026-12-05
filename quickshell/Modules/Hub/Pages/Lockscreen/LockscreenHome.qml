pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Shapes
import qs.Components.Sliders
import qs.Modules.Hub.Components
import qs.Modules.Hub.Pages.Lockscreen.Components as LockComponents

HubPageBase {
    id: root

    title: "Lockscreen"

    // Background & Effects Section
    HubSectionHeader {
        first: true
        text: "Background & Effects"
    }

    // Live background illustrator (wallpaper blur / tint / vignette preview)
    LockComponents.LockEffectsIllustrator {
        first: true
        last: false
        tone: root.tone
    }

    MatusSliderRow {
        id: blurSlider

        first: false
        last: false
        connected: true
        Layout.fillWidth: true
        title: "Blur strength"
        subtitle: "Lockscreen wallpaper blur amount"
        iconName: "blur_on"
        sliderVariant: MatusSlider.Variant.XXS
        mode: MatusSliderRow.Mode.Title
        revealActive: root.revealActive
        value: MatusConfig.lockscreen.blurStrength
        minValue: 0
        maxValue: 100
        unit: "%"
        defaultValue: 100
        onSliderValueChanged: function (newValue) {
            MatusConfig.lockscreen.blurStrength = Math.round(newValue)
            MatusLogger.log("Set", "Lockscreen blur strength: " + MatusConfig.lockscreen.blurStrength + "%")
        }
        onResetClicked: {
            MatusConfig.lockscreen.blurStrength = 100
            blurSlider.value = Qt.binding(function () {
                return MatusConfig.lockscreen.blurStrength
            })
            MatusLogger.log("Set", "Lockscreen blur strength reset to 100%")
        }
    }

    MatusSliderRow {
        id: tintSlider

        first: false
        last: false
        connected: true
        Layout.fillWidth: true
        title: "Blur tint opacity"
        subtitle: "Color wash opacity over wallpaper blur"
        iconName: "opacity"
        sliderVariant: MatusSlider.Variant.XXS
        mode: MatusSliderRow.Mode.Title
        revealActive: root.revealActive
        value: MatusConfig.lockscreen.tintStrength
        minValue: 0
        maxValue: 100
        unit: "%"
        defaultValue: 0
        onSliderValueChanged: function (newValue) {
            MatusConfig.lockscreen.tintStrength = Math.round(newValue)
            MatusLogger.log("Set", "Lockscreen tint strength: " + MatusConfig.lockscreen.tintStrength + "%")
        }
        onResetClicked: {
            MatusConfig.lockscreen.tintStrength = 0
            tintSlider.value = Qt.binding(function () {
                return MatusConfig.lockscreen.tintStrength
            })
            MatusLogger.log("Set", "Lockscreen tint strength reset to 0%")
        }
    }

    MatusConnectedRow {
        first: false
        last: false
        interactive: false
        iconName: "format_color_fill"
        title: "Blur tint color"
        active: true
        subtitle: MatusConfig.lockscreen.blurColor === "surface" ? "Surface (adapts to active Material 3 theme)" : "Shadow (always dark background tint)"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Shadow", "Surface"]
                currentIndex: MatusConfig.lockscreen.blurColor === "surface" ? 1 : 0
                onSelected: function (index) {
                    const col = index === 1 ? "surface" : "shadow"
                    MatusConfig.lockscreen.blurColor = col
                    MatusLogger.log("Set", "Lockscreen blur color: " + col)
                }
            }
        ]
    }

    MatusSliderRow {
        id: vignetteSlider

        first: false
        last: false
        connected: true
        Layout.fillWidth: true
        title: "Vignette strength"
        subtitle: "Radial edge vignette falloff"
        iconName: "gradient"
        sliderVariant: MatusSlider.Variant.XXS
        mode: MatusSliderRow.Mode.Title
        revealActive: root.revealActive
        value: MatusConfig.lockscreen.vignetteStrength
        minValue: 0
        maxValue: 100
        unit: "%"
        defaultValue: 65
        onSliderValueChanged: function (newValue) {
            MatusConfig.lockscreen.vignetteStrength = Math.round(newValue)
            MatusLogger.log("Set", "Lockscreen vignette strength: " + MatusConfig.lockscreen.vignetteStrength + "%")
        }
        onResetClicked: {
            MatusConfig.lockscreen.vignetteStrength = 65
            vignetteSlider.value = Qt.binding(function () {
                return MatusConfig.lockscreen.vignetteStrength
            })
            MatusLogger.log("Set", "Lockscreen vignette strength reset to 65%")
        }
    }

    MatusConnectedRow {
        first: false
        last: false
        interactive: false
        iconName: "palette"
        title: "Vignette color"
        active: true
        subtitle: MatusConfig.lockscreen.vignetteColor === "surface" ? "Surface (adapts to active Material 3 theme)" : "Shadow (always dark vignette)"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Shadow", "Surface"]
                currentIndex: MatusConfig.lockscreen.vignetteColor === "surface" ? 1 : 0
                onSelected: function (index) {
                    const col = index === 1 ? "surface" : "shadow"
                    MatusConfig.lockscreen.vignetteColor = col
                    MatusLogger.log("Set", "Lockscreen vignette color: " + col)
                }
            }
        ]
    }

    MatusToggleRow {
        first: false
        last: true
        active: MatusConfig.lockscreen.parallaxEnabled
        iconName: "wallpaper"
        title: "Match wallpaper parallax"
        subtitle: MatusConfig.lockscreen.parallaxEnabled ? "Lockscreen background matches active workspace wallpaper position" : "Static centered wallpaper"
        checked: MatusConfig.lockscreen.parallaxEnabled
        onToggled: {
            MatusConfig.lockscreen.parallaxEnabled = !MatusConfig.lockscreen.parallaxEnabled
            MatusLogger.log("Set", "Lockscreen parallax enabled: " + MatusConfig.lockscreen.parallaxEnabled)
        }
    }

    // Element Transparency Section
    HubSectionHeader {
        text: "Element Transparency"
    }

    // Live elements illustrator (visibility + transparency preview)
    LockComponents.LockElementsIllustrator {
        first: true
        last: false
        tone: root.tone
    }

    MatusSliderRow {
        id: elementTransparencySlider

        first: false
        last: true
        connected: true
        Layout.fillWidth: true
        title: "Element transparency"
        subtitle: "Password field, tools, power menu, toast, and notification background opacity"
        iconName: "layers"
        sliderVariant: MatusSlider.Variant.XXS
        mode: MatusSliderRow.Mode.Title
        revealActive: root.revealActive
        value: MatusConfig.lockscreen.elementTransparency
        minValue: 10
        maxValue: 100
        unit: "%"
        defaultValue: 88
        onSliderValueChanged: function (newValue) {
            MatusConfig.lockscreen.elementTransparency = Math.round(newValue)
            MatusLogger.log("Set", "Lockscreen element transparency: " + MatusConfig.lockscreen.elementTransparency + "%")
        }
        onResetClicked: {
            MatusConfig.lockscreen.elementTransparency = 88
            elementTransparencySlider.value = Qt.binding(function () {
                return MatusConfig.lockscreen.elementTransparency
            })
            MatusLogger.log("Set", "Lockscreen element transparency reset to 88%")
        }
    }

    // Element Visibility Section
    HubSectionHeader {
        text: "Element Visibility"
    }

    // Element visibility cards
    GridLayout {
        Layout.fillWidth: true
        columns: 2
        columnSpacing: Math.round(10 * Theming.spacingMultiplier)
        rowSpacing: Math.round(10 * Theming.spacingMultiplier)

        // Clock & Date Card
        HubToggleCard {
            Layout.fillWidth: true
            Layout.fillHeight: true
            tone: root.tone
            iconName: "schedule"
            restShape: MaterialShape.Shape.Cookie9Sided
            morphShape: MaterialShape.Shape.SoftBurst
            title: "Clock & Date"
            subtitle: checked ? "Digital clock, date, and weather shown" : "Hidden"
            checked: MatusConfig.lockscreen.showClock
            onToggled: function (nextChecked) {
                MatusConfig.lockscreen.showClock = nextChecked
                MatusLogger.log("Set", "Lockscreen show clock: " + nextChecked)
            }
        }

        // At a Glance Card
        HubToggleCard {
            Layout.fillWidth: true
            Layout.fillHeight: true
            tone: root.tone
            iconName: "auto_awesome"
            restShape: MaterialShape.Shape.Cookie6Sided
            morphShape: MaterialShape.Shape.Sunny
            title: "At a Glance"
            subtitle: checked ? "Media playback status and quotes shown" : "Hidden"
            checked: MatusConfig.lockscreen.showAtAGlance
            onToggled: function (nextChecked) {
                MatusConfig.lockscreen.showAtAGlance = nextChecked
                MatusLogger.log("Set", "Lockscreen show at a glance: " + nextChecked)
            }
        }

        // Notifications Card
        HubToggleCard {
            Layout.fillWidth: true
            Layout.fillHeight: true
            tone: root.tone
            iconName: "notifications"
            restShape: MaterialShape.Shape.Circle
            morphShape: MaterialShape.Shape.SoftBurst
            title: "Notifications"
            subtitle: checked ? "Notification deck shown on lockscreen" : "Hidden"
            checked: MatusConfig.lockscreen.showNotifications
            onToggled: function (nextChecked) {
                MatusConfig.lockscreen.showNotifications = nextChecked
                MatusLogger.log("Set", "Lockscreen show notifications: " + nextChecked)
            }
        }

        // User Avatar Card
        HubToggleCard {
            Layout.fillWidth: true
            Layout.fillHeight: true
            tone: root.tone
            iconName: "account_circle"
            restShape: MaterialShape.Shape.Cookie7Sided
            morphShape: MaterialShape.Shape.Clover8Leaf
            title: "User avatar"
            subtitle: checked ? "Profile picture shown above username" : "Hidden"
            checked: MatusConfig.lockscreen.showAvatar
            onToggled: function (nextChecked) {
                MatusConfig.lockscreen.showAvatar = nextChecked
                MatusLogger.log("Set", "Lockscreen show avatar: " + nextChecked)
            }
        }

        // Quick Tools Card
        HubToggleCard {
            Layout.fillWidth: true
            Layout.fillHeight: true
            tone: root.tone
            iconName: "widgets"
            restShape: MaterialShape.Shape.Cookie12Sided
            morphShape: MaterialShape.Shape.Sunny
            title: "Quick tools menu"
            subtitle: checked ? "Bottom-left quick toggles (DND, Night Light, etc.) shown" : "Hidden"
            checked: MatusConfig.lockscreen.showQuickTools
            onToggled: function (nextChecked) {
                MatusConfig.lockscreen.showQuickTools = nextChecked
                MatusLogger.log("Set", "Lockscreen show quick tools: " + nextChecked)
            }
        }

        // Power Menu Card
        HubToggleCard {
            Layout.fillWidth: true
            Layout.fillHeight: true
            tone: root.tone
            iconName: "power_settings_new"
            restShape: MaterialShape.Shape.Cookie6Sided
            morphShape: MaterialShape.Shape.SoftBurst
            title: "Power menu"
            subtitle: checked ? "Poweroff, Reboot and Suspend actions shown" : "Hidden"
            checked: MatusConfig.lockscreen.showPowerMenu
            onToggled: function (nextChecked) {
                MatusConfig.lockscreen.showPowerMenu = nextChecked
                MatusLogger.log("Set", "Lockscreen show power menu: " + nextChecked)
            }
        }
    }
}
