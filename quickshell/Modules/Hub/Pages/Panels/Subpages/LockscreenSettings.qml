pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Sliders
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    title: "Lockscreen"
    isSubPage: true

    // Background & Effects Section
    HubSectionHeader {
        first: true
        text: "Background & Effects"
    }

    MatusSliderRow {
        id: elementTransparencySlider

        first: true
        last: false
        connected: true
        width: parent.width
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
            MatusConfig.lockscreen.elementTransparency = Math.round(newValue);
            MatusLogger.log("Set", "Lockscreen element transparency: " + MatusConfig.lockscreen.elementTransparency + "%");
        }
        onResetClicked: {
            MatusConfig.lockscreen.elementTransparency = 88;
            elementTransparencySlider.value = Qt.binding(function () {
                return MatusConfig.lockscreen.elementTransparency;
            });
            MatusLogger.log("Set", "Lockscreen element transparency reset to 88%");
        }
    }

    MatusSliderRow {
        id: blurSlider

        first: false
        last: false
        connected: true
        width: parent.width
        title: "Wallpaper blur"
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
            MatusConfig.lockscreen.blurStrength = Math.round(newValue);
            MatusLogger.log("Set", "Lockscreen blur strength: " + MatusConfig.lockscreen.blurStrength + "%");
        }
        onResetClicked: {
            MatusConfig.lockscreen.blurStrength = 100;
            blurSlider.value = Qt.binding(function () {
                return MatusConfig.lockscreen.blurStrength;
            });
            MatusLogger.log("Set", "Lockscreen blur strength reset to 100%");
        }
    }

    MatusSliderRow {
        id: tintSlider

        first: false
        last: false
        connected: true
        width: parent.width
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
            MatusConfig.lockscreen.tintStrength = Math.round(newValue);
            MatusLogger.log("Set", "Lockscreen tint strength: " + MatusConfig.lockscreen.tintStrength + "%");
        }
        onResetClicked: {
            MatusConfig.lockscreen.tintStrength = 0;
            tintSlider.value = Qt.binding(function () {
                return MatusConfig.lockscreen.tintStrength;
            });
            MatusLogger.log("Set", "Lockscreen tint strength reset to 0%");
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
                    const col = index === 1 ? "surface" : "shadow";
                    MatusConfig.lockscreen.blurColor = col;
                    MatusLogger.log("Set", "Lockscreen blur color: " + col);
                }
            }
        ]
    }

    MatusSliderRow {
        id: vignetteSlider

        first: false
        last: false
        connected: true
        width: parent.width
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
            MatusConfig.lockscreen.vignetteStrength = Math.round(newValue);
            MatusLogger.log("Set", "Lockscreen vignette strength: " + MatusConfig.lockscreen.vignetteStrength + "%");
        }
        onResetClicked: {
            MatusConfig.lockscreen.vignetteStrength = 65;
            vignetteSlider.value = Qt.binding(function () {
                return MatusConfig.lockscreen.vignetteStrength;
            });
            MatusLogger.log("Set", "Lockscreen vignette strength reset to 65%");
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
                    const col = index === 1 ? "surface" : "shadow";
                    MatusConfig.lockscreen.vignetteColor = col;
                    MatusLogger.log("Set", "Lockscreen vignette color: " + col);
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
            MatusConfig.lockscreen.parallaxEnabled = !MatusConfig.lockscreen.parallaxEnabled;
            MatusLogger.log("Set", "Lockscreen parallax enabled: " + MatusConfig.lockscreen.parallaxEnabled);
        }
    }

    // Lockscreen Elements Section
    HubSectionHeader {
        first: false
        text: "Lockscreen Elements"
    }

    MatusToggleRow {
        first: true
        last: false
        active: MatusConfig.lockscreen.showClock
        iconName: "schedule"
        title: "Clock & Date"
        subtitle: MatusConfig.lockscreen.showClock ? "Digital clock, date, and weather shown" : "Hidden"
        checked: MatusConfig.lockscreen.showClock
        onToggled: {
            MatusConfig.lockscreen.showClock = !MatusConfig.lockscreen.showClock;
            MatusLogger.log("Set", "Lockscreen show clock: " + MatusConfig.lockscreen.showClock);
        }
    }

    MatusToggleRow {
        first: false
        last: false
        active: MatusConfig.lockscreen.showAtAGlance
        iconName: "auto_awesome"
        title: "At a Glance"
        subtitle: MatusConfig.lockscreen.showAtAGlance ? "Media playback status and quotes shown" : "Hidden"
        checked: MatusConfig.lockscreen.showAtAGlance
        onToggled: {
            MatusConfig.lockscreen.showAtAGlance = !MatusConfig.lockscreen.showAtAGlance;
            MatusLogger.log("Set", "Lockscreen show at a glance: " + MatusConfig.lockscreen.showAtAGlance);
        }
    }

    MatusToggleRow {
        first: false
        last: false
        active: MatusConfig.lockscreen.showNotifications
        iconName: "notifications"
        title: "Notifications"
        subtitle: MatusConfig.lockscreen.showNotifications ? "Notification deck shown on lockscreen" : "Hidden"
        checked: MatusConfig.lockscreen.showNotifications
        onToggled: {
            MatusConfig.lockscreen.showNotifications = !MatusConfig.lockscreen.showNotifications;
            MatusLogger.log("Set", "Lockscreen show notifications: " + MatusConfig.lockscreen.showNotifications);
        }
    }

    MatusToggleRow {
        first: false
        last: false
        active: MatusConfig.lockscreen.showAvatar
        iconName: "account_circle"
        title: "User avatar"
        subtitle: MatusConfig.lockscreen.showAvatar ? "Profile picture shown above username" : "Hidden"
        checked: MatusConfig.lockscreen.showAvatar
        onToggled: {
            MatusConfig.lockscreen.showAvatar = !MatusConfig.lockscreen.showAvatar;
            MatusLogger.log("Set", "Lockscreen show avatar: " + MatusConfig.lockscreen.showAvatar);
        }
    }

    MatusToggleRow {
        first: false
        last: false
        active: MatusConfig.lockscreen.showQuickTools
        iconName: "widgets"
        title: "Quick tools menu"
        subtitle: MatusConfig.lockscreen.showQuickTools ? "Bottom-left quick toggles (DND, Night Light, etc.) shown" : "Hidden"
        checked: MatusConfig.lockscreen.showQuickTools
        onToggled: {
            MatusConfig.lockscreen.showQuickTools = !MatusConfig.lockscreen.showQuickTools;
            MatusLogger.log("Set", "Lockscreen show quick tools: " + MatusConfig.lockscreen.showQuickTools);
        }
    }

    MatusToggleRow {
        first: false
        last: true
        active: MatusConfig.lockscreen.showPowerMenu
        iconName: "power_settings_new"
        title: "Power menu"
        subtitle: MatusConfig.lockscreen.showPowerMenu ? "Bottom-right power actions (Poweroff, Reboot, Suspend) shown" : "Hidden"
        checked: MatusConfig.lockscreen.showPowerMenu
        onToggled: {
            MatusConfig.lockscreen.showPowerMenu = !MatusConfig.lockscreen.showPowerMenu;
            MatusLogger.log("Set", "Lockscreen show power menu: " + MatusConfig.lockscreen.showPowerMenu);
        }
    }
}
