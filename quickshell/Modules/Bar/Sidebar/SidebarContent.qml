pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Visual
import qs.Modules.Bar.Sidebar.AndroidGrid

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

    Flickable {
        anchors.fill: parent
        contentWidth: width
        contentHeight: contentCol.implicitHeight + Theming.panelPadding * 2
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        ColumnLayout {
            id: contentCol

            width: parent.width - Theming.panelPadding * 2
            x: Theming.panelPadding
            y: Theming.panelPadding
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

                // Edit Mode Toggle Button
                Rectangle {
                    Layout.preferredWidth: Theming.iconCircleSize
                    Layout.preferredHeight: Theming.iconCircleSize
                    radius: width / 2
                    color: quickPanel.editMode ? Theming.primary : Theming.surfaceContainer

                    MatusIcon {
                        anchors.centerIn: parent
                        text: "edit"
                        color: quickPanel.editMode ? Theming.primaryOn : Theming.surfaceVariantOn
                        font.pixelSize: Theming.iconSize
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: quickPanel.editMode = !quickPanel.editMode
                    }
                }

                // Close Button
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

            // Android Quick Panel
            AndroidQuickPanel {
                id: quickPanel

                Layout.fillWidth: true
            }
        }
    }
}
