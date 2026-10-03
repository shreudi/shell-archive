import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Sliders
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    title: "Appearance Settings"
    isSubPage: true

    // General Appearance Section
    HubSectionHeader {
        first: true
        text: "General Appearance"
    }

    MatusToggleRow {
        first: true
        last: false
        iconName: "blur_on"
        title: "Background blur"
        subtitle: "Blur shell surfaces (may significantly reduce performance)"
        active: MatusConfig.appearance.blurEnabled
        checked: MatusConfig.appearance.blurEnabled
        onToggled: {
            MatusConfig.appearance.blurEnabled = !MatusConfig.appearance.blurEnabled;
            MatusLogger.log("Set", "Blur enabled: " + MatusConfig.appearance.blurEnabled);
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "shadow"
        title: "Shadows"
        subtitle: "Drop shadow behind shell surfaces"
        active: MatusConfig.appearance.shadowsEnabled
        checked: MatusConfig.appearance.shadowsEnabled
        onToggled: {
            MatusConfig.appearance.shadowsEnabled = !MatusConfig.appearance.shadowsEnabled;
            MatusLogger.log("Set", "Shadows enabled: " + MatusConfig.appearance.shadowsEnabled);
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "fullscreen"
        title: "Bezel mode"
        subtitle: "Connected frame ring, bar, drawer, popouts, and dock previews render as pure black bezel (requires a connected bar or dock)"
        active: MatusConfig.appearance.bezelMode
        checked: MatusConfig.appearance.bezelMode
        onToggled: {
            MatusConfig.appearance.bezelMode = !MatusConfig.appearance.bezelMode;
            MatusLogger.log("Set", "Bezel mode: " + MatusConfig.appearance.bezelMode);
        }
    }

    MatusConnectedRow {
        first: false
        last: !cornerRadiusSlider.visible
        interactive: false
        iconName: "crop_square"
        title: "Screen corners"
        active: true
        subtitle: {
            switch (MatusConfig.appearance.screenCornerMode) {
            case 0:
                return "Off";
            case 1:
                return "Always visible";
            case 2:
                return "Hidden when fullscreen";
            }
            return "Unknown";
        }

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Off", "Always", "Auto"]
                currentIndex: MatusConfig.appearance.screenCornerMode
                onSelected: function (index) {
                    MatusConfig.appearance.screenCornerMode = index;
                    MatusLogger.log("Set", "Screen corner mode: " + index);
                }
            }
        ]
    }

    MatusSliderRow {
        id: cornerRadiusSlider

        first: false
        last: true
        connected: true
        width: parent.width
        visible: MatusConfig.appearance.screenCornerMode !== 0
        title: "Corner radius"
        subtitle: "Rounded screen corner size"
        iconName: "rounded_corner"
        sliderVariant: MatusSlider.Variant.XXS
        mode: MatusSliderRow.Mode.Title
        revealActive: root.revealActive
        value: MatusConfig.appearance.screenCornerRadius
        minValue: 5
        maxValue: 50
        unit: " px"
        defaultValue: 23
        onSliderValueChanged: function (newValue) {
            MatusConfig.appearance.screenCornerRadius = newValue;
            MatusLogger.log("Set", "Screen corner radius: " + newValue + "px");
        }
        onResetClicked: {
            MatusConfig.appearance.screenCornerRadius = 23;
            cornerRadiusSlider.value = Qt.binding(function () {
                return MatusConfig.appearance.screenCornerRadius;
            });
            MatusLogger.log("Set", "Screen corner radius reset to 23px");
        }
    }

    // Scaling Settings Section
    HubSectionHeader {
        first: false
        text: "Scaling Settings"
    }

    MatusStepperRow {
        first: true
        last: false
        title: "Font size"
        subtitle: "Scale all text sizes"
        iconName: "text_fields"
        value: MatusConfig.appearance.fontScale
        from: 0
        to: 10
        stepSize: 1
        onValueModified: function (newValue) {
            MatusConfig.appearance.fontScale = newValue;
            MatusLogger.log("Set", "Font scale: " + newValue);
        }
    }

    MatusStepperRow {
        first: false
        last: false
        title: "Padding"
        subtitle: "Scale component sizes and heights"
        iconName: "padding"
        value: MatusConfig.appearance.paddingScale
        from: 0
        to: 10
        stepSize: 1
        onValueModified: function (newValue) {
            MatusConfig.appearance.paddingScale = newValue;
            MatusLogger.log("Set", "Padding scale: " + newValue);
        }
    }

    MatusStepperRow {
        first: false
        last: false
        title: "Spacing"
        subtitle: "Scale gaps and margins"
        iconName: "aspect_ratio"
        value: MatusConfig.appearance.spacingScale
        from: 0
        to: 10
        stepSize: 1
        onValueModified: function (newValue) {
            MatusConfig.appearance.spacingScale = newValue;
            MatusLogger.log("Set", "Spacing scale: " + newValue);
        }
    }

    MatusStepperRow {
        first: false
        last: true
        title: "Corner roundness"
        subtitle: "Scale border radius (0 = sharp)"
        iconName: "rounded_corner"
        value: MatusConfig.appearance.radiusScale
        from: 0
        to: 10
        stepSize: 1
        onValueModified: function (newValue) {
            MatusConfig.appearance.radiusScale = newValue;
            MatusLogger.log("Set", "Radius scale: " + newValue);
        }
    }

    // Transparency Settings Section
    HubSectionHeader {
        first: false
        text: "Transparency Settings"
    }

    MatusSliderRow {
        id: lockTransparencySlider

        first: true
        last: false
        connected: true
        width: parent.width
        title: "Lock screen transparency"
        subtitle: "Card background opacity"
        iconName: "lock"
        sliderVariant: MatusSlider.Variant.XXS
        mode: MatusSliderRow.Mode.Title
        revealActive: root.revealActive
        value: Math.round(MatusConfig.appearance.lockTransparency * 100)
        minValue: 50
        maxValue: 100
        unit: "%"
        defaultValue: 85
        onSliderValueChanged: function (newValue) {
            MatusConfig.appearance.lockTransparency = Math.round(newValue) / 100;
            MatusLogger.log("Set", "Lock transparency: " + MatusConfig.appearance.lockTransparency);
        }
        onResetClicked: {
            MatusConfig.appearance.lockTransparency = 0.85;
            lockTransparencySlider.value = Qt.binding(function () {
                return Math.round(MatusConfig.appearance.lockTransparency * 100);
            });
            MatusLogger.log("Set", "Lock transparency reset to " + MatusConfig.appearance.lockTransparency);
        }
    }

    MatusSliderRow {
        id: baseTransparencySlider

        first: false
        last: false
        connected: true
        width: parent.width
        title: "Base transparency"
        subtitle: "Status bar, launcher, and panel backgrounds"
        iconName: "dashboard"
        sliderVariant: MatusSlider.Variant.XXS
        mode: MatusSliderRow.Mode.Title
        revealActive: root.revealActive
        // update on release to not overload hypr eval exec
        updateOnRelease: true
        value: Math.round(MatusConfig.appearance.baseTransparency * 100)
        minValue: 10
        maxValue: 100
        unit: "%"
        defaultValue: 100
        // this one actually calls proper hypr eval for dynamic ignore rules
        onSliderValueChanged: function (newValue) {
            MatusConfig.appearance.baseTransparency = Math.round(newValue) / 100;
            MatusLogger.log("Set", "Base transparency: " + MatusConfig.appearance.baseTransparency);
        }
        onResetClicked: {
            MatusConfig.appearance.baseTransparency = 1.0;
            baseTransparencySlider.value = Qt.binding(function () {
                return Math.round(MatusConfig.appearance.baseTransparency * 100);
            });
            MatusLogger.log("Set", "Base transparency reset to " + MatusConfig.appearance.baseTransparency);
        }
    }

    MatusSliderRow {
        id: layerTransparencySlider

        first: false
        last: true
        connected: true
        width: parent.width
        title: "Layers transparency"
        subtitle: "Pills, buttons, and row interface backgrounds"
        iconName: "layers"
        sliderVariant: MatusSlider.Variant.XXS
        mode: MatusSliderRow.Mode.Title
        revealActive: root.revealActive
        value: Math.round(MatusConfig.appearance.layerTransparency * 100)
        minValue: 0
        maxValue: 100
        unit: "%"
        defaultValue: 100
        onSliderValueChanged: function (newValue) {
            MatusConfig.appearance.layerTransparency = Math.round(newValue) / 100;
            MatusLogger.log("Set", "Layers transparency: " + MatusConfig.appearance.layerTransparency);
        }
        onResetClicked: {
            MatusConfig.appearance.layerTransparency = 1.0;
            layerTransparencySlider.value = Qt.binding(function () {
                return Math.round(MatusConfig.appearance.layerTransparency * 100);
            });
            MatusLogger.log("Set", "Layers transparency reset to " + MatusConfig.appearance.layerTransparency);
        }
    }

    // Animation Settings Section
    HubSectionHeader {
        first: false
        text: "Animation Settings"
    }

    MatusToggleRow {
        first: true
        last: false
        iconName: "animation"
        title: "M3's Expressive motion"
        subtitle: "Bouncy spatial curves with overshoot"
        active: MatusConfig.animation.overshootEnabled
        checked: MatusConfig.animation.overshootEnabled
        onToggled: {
            MatusConfig.animation.overshootEnabled = !MatusConfig.animation.overshootEnabled;
            MatusLogger.log("Set", "Expressive motion: " + MatusConfig.animation.overshootEnabled);
        }
    }

    MatusSliderRow {
        id: strengthSlider

        first: false
        last: false
        connected: true
        width: parent.width
        enabled: MatusConfig.animation.overshootEnabled
        active: MatusConfig.animation.overshootEnabled
        title: "Overshoot strength"
        subtitle: "How bouncy the expressive motion feels"
        iconName: "motion_blur"
        sliderVariant: MatusSlider.Variant.XXS
        revealActive: root.revealActive
        value: MatusConfig.animation.overshootStrength
        minValue: 0
        maxValue: 200
        unit: " %"
        defaultValue: 100
        onSliderValueChanged: function (newValue) {
            MatusConfig.animation.overshootStrength = newValue;
            MatusLogger.log("Set", "Overshoot strength: " + newValue + "%");
        }
        onResetClicked: {
            MatusConfig.animation.overshootStrength = 100;
            strengthSlider.value = Qt.binding(function () {
                return MatusConfig.animation.overshootStrength;
            });
            MatusLogger.log("Set", "Overshoot strength reset to 100%");
        }
    }

    MatusSliderRow {
        id: durationSlider

        first: false
        last: true
        connected: true
        width: parent.width
        title: "Duration scale"
        subtitle: "Lower is faster animation, higher is slower animation"
        iconName: "speed"
        sliderVariant: MatusSlider.Variant.XXS
        revealActive: root.revealActive
        value: MatusConfig.animation.speedScale
        minValue: 50
        maxValue: 200
        unit: " %"
        defaultValue: 100
        onSliderValueChanged: function (newValue) {
            MatusConfig.animation.speedScale = newValue;
            MatusLogger.log("Set", "Duration scale: " + newValue + "%");
        }
        onResetClicked: {
            MatusConfig.animation.speedScale = 100;
            durationSlider.value = Qt.binding(function () {
                return MatusConfig.animation.speedScale;
            });
            MatusLogger.log("Set", "Duration scale reset to 100%");
        }
    }
}
