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
    property var tone: null

    // --- Local State ---
    readonly property var effTone: root.tone ?? MatusTone.activeTone ?? MatusTone.defaultTone
    readonly property var _hubTone: effTone

    color: "transparent"
    Layout.fillWidth: true
    Layout.fillHeight: true

    // Centered placeholder content
    ColumnLayout {
        anchors.centerIn: parent
        spacing: Theming.spacingMd

        MatusIcon {
            text: "construction"
            color: root.effTone.acc
            font.pixelSize: Theming.iconSizeXXl * 2
            Layout.alignment: Qt.AlignHCenter
        }

        MatusText {
            text: root.title
            color: root.effTone.on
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
