import QtQuick
import qs.Core
import qs.Components

Column {
    width: parent.width
    spacing: Theming.spacing

    Text {
        text: "Appearance"
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.weight: Theming.fontWeightDemiBold
    }

    MatusSettingsRow {
        iconName: "blur_on"
        title: "Background blur"
        subtitle: "Blur wallpaper behind panels"
        active: MatusConfig.blurEnabled

        MatusToggleSwitch {
            checked: MatusConfig.blurEnabled
            onToggled: {
                MatusConfig.blurEnabled = !MatusConfig.blurEnabled;
                MatusLogger.log("Set", "Blur enabled: " + MatusConfig.blurEnabled);
            }
        }
    }

    MatusSettingsRow {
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

        MatusConnectedButton {
            model: ["Off", "Always", "Auto"]
            currentIndex: MatusConfig.screenCornerMode
            onSelected: function(index) {
                MatusConfig.screenCornerMode = index;
                MatusLogger.log("Set", "Screen corner mode: " + index);
            }
        }
    }

    MatusSliderRow {
        id: cornerRadiusSlider

        width: parent.width
        visible: MatusConfig.screenCornerMode !== 0
        title: "Corner radius"
        subtitle: "Rounded screen corner size"
        iconName: "rounded_corner"
        sliderVariant: MatusSlider.Variant.XXS
        mode: MatusSliderRow.Mode.Title
        value: MatusConfig.screenCornerRadius
        minValue: 5
        maxValue: 50
        unit: " px"
        defaultValue: MatusConfig.defaults.screenCornerRadius
        onSliderValueChanged: function(newValue) {
            MatusConfig.screenCornerRadius = newValue;
            MatusLogger.log("Set", "Screen corner radius: " + newValue + "px");
        }
        onResetClicked: {
            MatusConfig.screenCornerRadius = MatusConfig.defaults.screenCornerRadius;
            cornerRadiusSlider.value = Qt.binding(function() {
                return MatusConfig.screenCornerRadius;
            });
            MatusLogger.log("Set", "Screen corner radius reset to " + MatusConfig.defaults.screenCornerRadius + "px");
        }
    }

    MatusSettingsRow {
        iconName: "border_outer"
        title: "Screen frame"
        active: true
        subtitle: {
            switch (MatusConfig.screenFrameMode) {
            case 0:
                return "Off";
            case 1:
                return "Always visible";
            case 2:
                return "Hidden when fullscreen";
            }
            return "Unknown";
        }

        MatusConnectedButton {
            model: ["Off", "Always", "Auto"]
            currentIndex: MatusConfig.screenFrameMode
            onSelected: function(index) {
                MatusConfig.screenFrameMode = index;
                MatusLogger.log("Set", "Screen frame mode: " + index);
            }
        }
    }
}
