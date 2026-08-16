pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Modules.Hub

Rectangle {
    id: root

    // --- Public API ---
    required property HubState hubState

    property bool showUserView: false

    // --- Bindings ---
    implicitWidth: 260
    Layout.fillHeight: true
    radius: Theming.radius
    color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)

    // Window drag handle (entire sidebar body)
    MouseArea {
        anchors.fill: parent
        onPressed: {
            if (root.QsWindow.window)
                root.QsWindow.window.startSystemMove();
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theming.spacingMd
        spacing: Theming.spacingLg

        HubUserButton {
            active: root.showUserView
            onClicked: root.showUserView = true
        }

        // Scrollable tab button list
        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentHeight: buttonCol.implicitHeight
            clip: true

            ColumnLayout {
                id: buttonCol

                anchors.fill: parent
                spacing: Theming.spacingLg

                Repeater {
                    model: PageRegistry.pages

                    HubTabButton {
                        active: !root.showUserView && root.hubState.currentPageIdx === index
                        enabled: !modelData.wip
                        opacity: enabled ? 1.0 : Theming.opacityDisabled

                        onClicked: {
                            root.showUserView = false;
                            root.hubState.currentPageIdx = index;
                        }
                    }
                }
            }
        }
    }
}
