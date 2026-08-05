pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    property var overlay: null
    property var barWindow: null
    property int subViewIndex: 0

    color: "transparent"
    Layout.fillWidth: true
    Layout.fillHeight: true

    StackLayout {
        id: subViewStack

        anchors.fill: parent
        currentIndex: root.subViewIndex

        WallpaperOverview {
            barWindow: root.barWindow
            onChangeWallpaperRequested: root.subViewIndex = 1
        }

        SelectWallpaperSubView {
            overlay: root.overlay
            onBackRequested: root.subViewIndex = 0
        }
    }
}
