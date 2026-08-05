pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Visual

Rectangle {
    id: root

    // --- Public API ---
    property string title: ""

    color: "transparent"
    Layout.fillWidth: true
    Layout.fillHeight: true

    // Centered placeholder content
    ColumnLayout {
        anchors.centerIn: parent
        spacing: Theming.spacingMd

        MatusIcon {
            text: "construction"
            color: Theming.primary
            font.pixelSize: Theming.iconSizeXXl * 2
            Layout.alignment: Qt.AlignHCenter
        }

        Text {
            text: root.title
            color: Theming.surfaceOn
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeHuge
            font.variableAxes: Theming.fontAxesDemiBold
            Layout.alignment: Qt.AlignHCenter
        }

        Text {
            text: "This settings section is currently under development."
            color: Theming.surfaceVariantOn
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeSmall
            Layout.alignment: Qt.AlignHCenter
        }
    }
}
