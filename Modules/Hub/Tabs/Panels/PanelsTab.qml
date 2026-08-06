pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    property int subViewIndex: 0
    property var overlay: null

    function resetDropdowns() {
        barSubView.resetDropdowns();
    }

    color: "transparent"
    Layout.fillWidth: true
    Layout.fillHeight: true

    // Sub-view router: panels main landing page ↔ bar settings ↔ dock settings ↔ tray settings ↔ workspaces settings
    StackLayout {
        id: subViewStack

        anchors.fill: parent
        currentIndex: root.subViewIndex

        PanelsHome {
            onBarSubViewRequested: root.subViewIndex = 1
            onDockSubViewRequested: root.subViewIndex = 2
            onTraySubViewRequested: root.subViewIndex = 3
            onWorkspaceSubViewRequested: root.subViewIndex = 4
        }

        BarSubView {
            id: barSubView

            overlay: root.overlay
            onBackRequested: root.subViewIndex = 0
        }

        DockSubView {
            onBackRequested: root.subViewIndex = 0
        }

        TraySubView {
            onBackRequested: root.subViewIndex = 0
        }

        WorkspaceSubView {
            onBackRequested: root.subViewIndex = 0
        }
    }
}
