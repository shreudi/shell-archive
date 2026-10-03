pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Visual

Rectangle {
    id: root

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

        MatusText {
            text: root.title
            size: Theming.fontSizeHuge
            weight: MatusText.Weight.DemiBold
            Layout.alignment: Qt.AlignHCenter
        }

        MatusText {
            text: "This settings section is currently under development."
            color: Theming.surfaceVariantOn
            size: Theming.fontSizeSmall
            Layout.alignment: Qt.AlignHCenter
        }
    }
}
