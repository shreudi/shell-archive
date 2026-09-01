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
        active: MatusConfig.blurEnabled
        checked: MatusConfig.blurEnabled
        onToggled: {
            MatusConfig.blurEnabled = !MatusConfig.blurEnabled;
            MatusLogger.log("Set", "Blur enabled: " + MatusConfig.blurEnabled);
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "shadow"
        title: "Shadows"
        subtitle: "Drop shadow behind shell surfaces"
        active: MatusConfig.shadowsEnabled
        checked: MatusConfig.shadowsEnabled
        onToggled: {
            MatusConfig.shadowsEnabled = !MatusConfig.shadowsEnabled;
            MatusLogger.log("Set", "Shadows enabled: " + MatusConfig.shadowsEnabled);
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
            switch (MatusConfig.screenCornerMode) {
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
                currentIndex: MatusConfig.screenCornerMode
                onSelected: function (index) {
                    MatusConfig.screenCornerMode = index;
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
        visible: MatusConfig.screenCornerMode !== 0
        title: "Corner radius"
        subtitle: "Rounded screen corner size"
        iconName: "rounded_corner"
        sliderVariant: MatusSlider.Variant.XXS
        mode: MatusSliderRow.Mode.Title
        revealActive: root.revealActive
        value: MatusConfig.screenCornerRadius
        minValue: 5
        maxValue: 50
        unit: " px"
        defaultValue: MatusConfig.defaults.screenCornerRadius
        onSliderValueChanged: function (newValue) {
            MatusConfig.screenCornerRadius = newValue;
            MatusLogger.log("Set", "Screen corner radius: " + newValue + "px");
        }
        onResetClicked: {
            MatusConfig.screenCornerRadius = MatusConfig.defaults.screenCornerRadius;
            cornerRadiusSlider.value = Qt.binding(function () {
                return MatusConfig.screenCornerRadius;
            });
            MatusLogger.log("Set", "Screen corner radius reset to " + MatusConfig.defaults.screenCornerRadius + "px");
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
        value: MatusConfig.fontScale
        from: 0
        to: 10
        stepSize: 1
        onValueModified: function (newValue) {
            MatusConfig.fontScale = newValue;
            MatusLogger.log("Set", "Font scale: " + newValue);
        }
    }

    MatusStepperRow {
        first: false
        last: false
        title: "Padding"
        subtitle: "Scale component sizes and heights"
        iconName: "padding"
        value: MatusConfig.paddingScale
        from: 0
        to: 10
        stepSize: 1
        onValueModified: function (newValue) {
            MatusConfig.paddingScale = newValue;
            MatusLogger.log("Set", "Padding scale: " + newValue);
        }
    }

    MatusStepperRow {
        first: false
        last: false
        title: "Spacing"
        subtitle: "Scale gaps and margins"
        iconName: "aspect_ratio"
        value: MatusConfig.spacingScale
        from: 0
        to: 10
        stepSize: 1
        onValueModified: function (newValue) {
            MatusConfig.spacingScale = newValue;
            MatusLogger.log("Set", "Spacing scale: " + newValue);
        }
    }

    MatusStepperRow {
        first: false
        last: true
        title: "Corner roundness"
        subtitle: "Scale border radius (0 = sharp)"
        iconName: "rounded_corner"
        value: MatusConfig.radiusScale
        from: 0
        to: 10
        stepSize: 1
        onValueModified: function (newValue) {
            MatusConfig.radiusScale = newValue;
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
        value: Math.round(MatusConfig.lockTransparency * 100)
        minValue: 50
        maxValue: 100
        unit: "%"
        defaultValue: Math.round(MatusConfig.defaults.lockTransparency * 100)
        onSliderValueChanged: function (newValue) {
            MatusConfig.lockTransparency = Math.round(newValue) / 100;
            MatusLogger.log("Set", "Lock transparency: " + MatusConfig.lockTransparency);
        }
        onResetClicked: {
            MatusConfig.lockTransparency = MatusConfig.defaults.lockTransparency;
            lockTransparencySlider.value = Qt.binding(function () {
                return Math.round(MatusConfig.lockTransparency * 100);
            });
            MatusLogger.log("Set", "Lock transparency reset to " + MatusConfig.lockTransparency);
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
        value: Math.round(MatusConfig.baseTransparency * 100)
        minValue: 10
        maxValue: 100
        unit: "%"
        defaultValue: Math.round(MatusConfig.defaults.baseTransparency * 100)
        // this one actually calls proper hypr eval for dynamic ignore rules
        onSliderValueChanged: function (newValue) {
            MatusConfig.baseTransparency = Math.round(newValue) / 100;
            MatusLogger.log("Set", "Base transparency: " + MatusConfig.baseTransparency);
        }
        onResetClicked: {
            MatusConfig.baseTransparency = MatusConfig.defaults.baseTransparency;
            baseTransparencySlider.value = Qt.binding(function () {
                return Math.round(MatusConfig.baseTransparency * 100);
            });
            MatusLogger.log("Set", "Base transparency reset to " + MatusConfig.baseTransparency);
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
        value: Math.round(MatusConfig.layerTransparency * 100)
        minValue: 0
        maxValue: 100
        unit: "%"
        defaultValue: Math.round(MatusConfig.defaults.layerTransparency * 100)
        onSliderValueChanged: function (newValue) {
            MatusConfig.layerTransparency = Math.round(newValue) / 100;
            MatusLogger.log("Set", "Layers transparency: " + MatusConfig.layerTransparency);
        }
        onResetClicked: {
            MatusConfig.layerTransparency = MatusConfig.defaults.layerTransparency;
            layerTransparencySlider.value = Qt.binding(function () {
                return Math.round(MatusConfig.layerTransparency * 100);
            });
            MatusLogger.log("Set", "Layers transparency reset to " + MatusConfig.layerTransparency);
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
        active: MatusConfig.animOvershootEnabled
        checked: MatusConfig.animOvershootEnabled
        onToggled: {
            MatusConfig.animOvershootEnabled = !MatusConfig.animOvershootEnabled;
            MatusLogger.log("Set", "Expressive motion: " + MatusConfig.animOvershootEnabled);
        }
    }

    MatusSliderRow {
        id: strengthSlider

        first: false
        last: false
        connected: true
        width: parent.width
        enabled: MatusConfig.animOvershootEnabled
        active: MatusConfig.animOvershootEnabled
        title: "Overshoot strength"
        subtitle: "How bouncy the expressive motion feels"
        iconName: "motion_blur"
        sliderVariant: MatusSlider.Variant.XXS
        revealActive: root.revealActive
        value: MatusConfig.animOvershootStrength
        minValue: 0
        maxValue: 200
        unit: " %"
        defaultValue: MatusConfig.defaults.animOvershootStrength
        onSliderValueChanged: function (newValue) {
            MatusConfig.animOvershootStrength = newValue;
            MatusLogger.log("Set", "Overshoot strength: " + newValue + "%");
        }
        onResetClicked: {
            MatusConfig.animOvershootStrength = MatusConfig.defaults.animOvershootStrength;
            strengthSlider.value = Qt.binding(function () {
                return MatusConfig.animOvershootStrength;
            });
            MatusLogger.log("Set", "Overshoot strength reset to " + MatusConfig.defaults.animOvershootStrength + "%");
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
        value: MatusConfig.animSpeedScale
        minValue: 50
        maxValue: 200
        unit: " %"
        defaultValue: MatusConfig.defaults.animSpeedScale
        onSliderValueChanged: function (newValue) {
            MatusConfig.animSpeedScale = newValue;
            MatusLogger.log("Set", "Duration scale: " + newValue + "%");
        }
        onResetClicked: {
            MatusConfig.animSpeedScale = MatusConfig.defaults.animSpeedScale;
            durationSlider.value = Qt.binding(function () {
                return MatusConfig.animSpeedScale;
            });
            MatusLogger.log("Set", "Duration scale reset to " + MatusConfig.defaults.animSpeedScale + "%");
        }
    }
}
