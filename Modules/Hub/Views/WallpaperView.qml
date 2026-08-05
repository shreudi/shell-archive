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

    // Sub-view router: main settings ↔ select-wallpaper grid
    StackLayout {
        id: subViewStack

        anchors.fill: parent
        currentIndex: root.subViewIndex

        WallpaperMainView {
            barWindow: root.barWindow
            onChangeWallpaperRequested: root.subViewIndex = 1
        }

        WallpaperSubView {
            overlay: root.overlay
            onBackRequested: root.subViewIndex = 0
        }
    }
}
