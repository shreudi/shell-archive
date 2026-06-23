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

    MatusSliderRow {
        id: frameThicknessSlider

        width: parent.width
        visible: MatusConfig.screenFrameMode !== 0
        title: "Frame thickness"
        subtitle: "Border width around screen"
        iconName: "border_style"
        sliderVariant: MatusSlider.Variant.XXS
        mode: MatusSliderRow.Mode.Title
        value: MatusConfig.screenFrameThickness
        minValue: 1
        maxValue: 20
        unit: " px"
        defaultValue: MatusConfig.defaults.screenFrameThickness
        onSliderValueChanged: function(newValue) {
            MatusConfig.screenFrameThickness = newValue;
            MatusLogger.log("Set", "Screen frame thickness: " + newValue + "px");
        }
        onResetClicked: {
            MatusConfig.screenFrameThickness = MatusConfig.defaults.screenFrameThickness;
            frameThicknessSlider.value = Qt.binding(function() {
                return MatusConfig.screenFrameThickness;
            });
            MatusLogger.log("Set", "Screen frame thickness reset to " + MatusConfig.defaults.screenFrameThickness + "px");
        }
    }

    MatusSettingsRow {
        visible: MatusConfig.screenFrameMode !== 0
        iconName: "crop_din"
        title: "Frame wraps bar"
        subtitle: "Bar merges into screen frame edge"
        active: MatusConfig.screenFrameContainBar

        MatusToggleSwitch {
            checked: MatusConfig.screenFrameContainBar
            onToggled: {
                MatusConfig.screenFrameContainBar = !MatusConfig.screenFrameContainBar;
                MatusLogger.log("Set", "Frame contains bar: " + MatusConfig.screenFrameContainBar);
            }
        }
    }
}
