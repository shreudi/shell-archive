pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core

Text {
    id: root

    property bool first: false

    Layout.fillWidth: true
    Layout.topMargin: first ? 0 : Math.round(16 * Theming.spacingMultiplier) - (parent && parent.spacing !== undefined ? parent.spacing : 0)
    Layout.bottomMargin: Math.round(4 * Theming.spacingMultiplier)
    Layout.leftMargin: Math.round(4 * Theming.spacingMultiplier)
    color: Theming.primary
    font.family: Theming.fontFamily
    font.pixelSize: Theming.fontSizeNormal
    font.variableAxes: Theming.fontAxesDemiBold
}
