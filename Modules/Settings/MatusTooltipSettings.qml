import QtQuick
import qs.Components
import qs.Core

Column {
    width: parent.width
    spacing: Theming.spacing

    Text {
        text: "Tooltips"
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSize
        font.bold: true
    }

    MatusSettingsRow {
        iconName: "ads_click"
        title: "Click to show"
        subtitle: "Show tooltips on click instead of hover"
        active: MatusConfig.tooltipClickToShow
        onClicked: {
            MatusConfig.tooltipClickToShow = !MatusConfig.tooltipClickToShow;
            MatusLogger.log("Set", "Tooltip click mode: " + MatusConfig.tooltipClickToShow);
        }

        MatusToggleSwitch {
            checked: MatusConfig.tooltipClickToShow
            onToggled: {
                MatusConfig.tooltipClickToShow = !MatusConfig.tooltipClickToShow;
                MatusLogger.log("Set", "Tooltip click mode: " + MatusConfig.tooltipClickToShow);
            }
        }

    }

}
