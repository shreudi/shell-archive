import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Visual
import qs.Modules.Bar.Components

// Weather widget — clock material-form styling: gray outer pill with
// asymmetric padding wrapping a primary icon pill + temperature text
MatusBarWidget {
    id: root

    // Whole-widget background pill. Asymmetric padding:
    // the icon side has less padding than the text side
    Item {
        readonly property bool iconRight: MatusConfig.weatherIconSide === "right"
        readonly property int padLeft: Math.round((iconRight ? 8 : 4) * Theming.paddingMultiplier)
        readonly property int padRight: Math.round((iconRight ? 4 : 8) * Theming.paddingMultiplier)

        width: implicitWidth
        height: implicitHeight
        implicitWidth: weatherRow.implicitWidth + padLeft + padRight
        implicitHeight: 32 * Theming.paddingMultiplier // slightly larger than bar pill

        Rectangle {
            anchors.fill: parent
            radius: Theming.radiusPill
            color: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.layerTransparency)
        }

        RowLayout {
            id: weatherRow

            anchors.verticalCenter: parent.verticalCenter
            x: parent.padLeft
            spacing: Theming.spacingSm
            // Flips visual order so the icon pill sits on the configured side
            layoutDirection: parent.iconRight ? Qt.RightToLeft : Qt.LeftToRight

            // Icon pill — primary background, filled weather glyph
            Rectangle {
                Layout.alignment: Qt.AlignVCenter

                implicitWidth: weatherIcon.implicitWidth + Math.round(12 * Theming.paddingMultiplier)
                implicitHeight: Math.round(26 * Theming.paddingMultiplier)
                radius: Theming.radiusPill
                color: Theming.primary

                MatusIcon {
                    id: weatherIcon

                    anchors.centerIn: parent
                    fill: 1
                    text: MatusWeatherService.iconName
                    color: Theming.primaryOn
                    font.pixelSize: Theming.fontSizeSmall
                }
            }

            Text {
                Layout.alignment: Qt.AlignVCenter

                text: MatusWeatherService.loading ? "..." : MatusWeatherService.temperature
                color: Theming.primary
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmall
                font.variableAxes: Theming.fontAxesMedium
            }
        }
    }
}
