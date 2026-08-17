import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Sliders
import qs.Modules.Hub.Components

HubPageBase {
    title: "Appearance Settings"
    isSubPage: true

    MatusConnectedToggleRow {
        first: true
        last: false
        iconName: "blur_on"
        title: "Background blur"
        subtitle: "Blur wallpaper behind panels"
        active: MatusConfig.blurEnabled
        checked: MatusConfig.blurEnabled
        onToggled: {
            MatusConfig.blurEnabled = !MatusConfig.blurEnabled;
            MatusLogger.log("Set", "Blur enabled: " + MatusConfig.blurEnabled);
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
}
