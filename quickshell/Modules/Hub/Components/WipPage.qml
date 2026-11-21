pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Visual

Rectangle {
    id: root

    // --- Public API ---
    property string title: ""

    // --- Local State ---
    readonly property var _hubTone: QsWindow.window?.currentTone ?? null

    color: "transparent"
    Layout.fillWidth: true
    Layout.fillHeight: true

    // Centered placeholder content
    ColumnLayout {
        anchors.centerIn: parent
        spacing: Theming.spacingMd

        MatusIcon {
            text: "construction"
            color: root._hubTone ? root._hubTone.acc : Theming.primary
            font.pixelSize: Theming.iconSizeXXl * 2
            Layout.alignment: Qt.AlignHCenter
        }

        MatusText {
            text: root.title
            color: root._hubTone ? root._hubTone.on : Theming.surfaceOn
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
