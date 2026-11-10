pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Visual

// Main content container for the right-edge Sidebar.
Item {
    id: root

    // --- Public API ---
    property var bar: null
    property var hubToggleFn: null
    property bool settingsOpen: false
    property bool isOpen: false

    // --- Signals ---
    signal closeRequested

    anchors.fill: parent

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theming.panelPadding
        spacing: Theming.spacingMd

        // Top Header
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: Theming.rowHeightTall

            MatusText {
                text: "Control Center"
                size: Theming.fontSizeTitle
                weight: MatusText.Weight.DemiBold
                Layout.fillWidth: true
            }

            Rectangle {
                Layout.preferredWidth: Theming.iconCircleSize
                Layout.preferredHeight: Theming.iconCircleSize
                radius: width / 2
                color: Theming.surfaceContainer

                MatusIcon {
                    anchors.centerIn: parent
                    text: "close"
                    color: Theming.surfaceVariantOn
                    font.pixelSize: Theming.iconSize
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.closeRequested()
                }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
        }
    }
}
