pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons

HubView {
    id: root

    signal barSubViewRequested
    signal dockSubViewRequested

    title: "Panels"

    RowLayout {
        width: parent.width
        spacing: Theming.spacingLg

        MatusButton {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            iconName: "splitscreen"
            text: "Bar & Widgets"
            onClicked: root.barSubViewRequested()
        }

        MatusButton {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            iconName: "dock"
            text: "Dock & Launcher"
            onClicked: root.dockSubViewRequested()
        }
    }
}
