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

    // Sub-view router: main settings ↔ select-wallpaper grid ↔ appearance ↔ widgets ↔ wallpaper settings
    StackLayout {
        id: subViewStack

        anchors.fill: parent
        currentIndex: root.subViewIndex

        WallpaperHome {
            barWindow: root.barWindow
            onChangeWallpaperRequested: root.subViewIndex = 1
            onAppearanceSettingsRequested: root.subViewIndex = 2
            onBackgroundWidgetsRequested: root.subViewIndex = 3
            onWallpaperSettingsRequested: root.subViewIndex = 4
        }

        WallpaperPicker {
            overlay: root.overlay
            onBackRequested: root.subViewIndex = 0
        }

        AppearanceSubView {
            onBackRequested: root.subViewIndex = 0
        }

        VisualizerSubView {
            onBackRequested: root.subViewIndex = 0
        }

        WallpaperSettings {
            onBackRequested: root.subViewIndex = 0
        }
    }
}
