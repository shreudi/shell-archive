pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Modules.Hub

Item {
    id: root

    required property HubState hubState
    property int activeProvider: 0
    property int weMode: 0
    property var tone: null

    readonly property var effTone: tone ?? HubChapters.cardTone(0)
    readonly property var _hubWindow: QsWindow.window

    signal providerSelected(int index)
    signal weModeSelected(int mode)

    implicitHeight: Math.round(56 * Theming.paddingMultiplier)

    // Full-header drag handler for empty areas between controls
    DragHandler {
        target: null
        grabPermissions: PointerHandler.CanTakeOverFromItems | PointerHandler.CanTakeOverFromHandlersOfDifferentType
        onActiveChanged: {
            if (active && root._hubWindow)
                root._hubWindow.startSystemMove()
        }
    }

    // Left: Circular Back Button
    RowLayout {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        spacing: Math.round(14 * Theming.spacingMultiplier)

        MatusIconButton {
            id: backBtn

            Layout.alignment: Qt.AlignVCenter
            iconName: "arrow_back"
            buttonSize: Math.round(56 * Theming.paddingMultiplier)
            iconSize: Math.round(24 * Theming.fontMultiplier)
            bgColor: Theming.surfaceContainerHigh
            hoverColor: Theming.surfaceContainerHighest
            iconColor: Theming.surfaceOn
            restShape: MaterialShape.Shape.Circle
            morphShape: MaterialShape.Shape.Circle
            engage: MatusIconButton.Engage.Morph
            onClicked: root.hubState.closeWallpaperPicker()
        }
    }

    // Center: Provider tab strip (strictly centered in the header)
    MatusTabStrip {
        id: providerTabs

        anchors.centerIn: parent
        animateReveal: false
        uniformTabWidths: false
        tabHeight: Math.round(42 * Theming.paddingMultiplier)
        tabPaddingH: Math.round(14 * Theming.paddingMultiplier)
        trackColor: root.effTone.bg
        activeColor: root.effTone.acc
        activeContentColor: root.effTone.accOn
        inactiveContentColor: root.effTone.on
        activeTab: root.activeProvider
        tabs: [
            {
                icon: "folder_open",
                title: "Local",
                shape: MaterialShape.Shape.Cookie6Sided
            },
            {
                icon: "animation",
                title: "Wallpaper Engine",
                shape: MaterialShape.Shape.SoftBurst
            },
            {
                icon: "explore",
                title: "Wallhaven",
                shape: MaterialShape.Shape.Clover8Leaf
            }
        ]
        onTabSelected: index => root.providerSelected(index)
    }

    // Right: Wallpaper Engine Installed/Workshop tab strip
    MatusTabStrip {
        id: weModeTabs

        readonly property bool shown: root.activeProvider === 1 && !MatusConfig.wallpaper.parallaxEnabled

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        animateReveal: false
        uniformTabWidths: false
        tabHeight: Math.round(42 * Theming.paddingMultiplier)
        tabPaddingH: Math.round(12 * Theming.paddingMultiplier)
        trackColor: root.effTone.bg
        activeColor: root.effTone.acc
        activeContentColor: root.effTone.accOn
        inactiveContentColor: root.effTone.on
        activeTab: root.weMode
        opacity: shown ? 1.0 : 0.0
        visible: opacity > 0.01
        enabled: shown
        tabs: [
            {
                icon: "download_done",
                title: "Installed",
                shape: MaterialShape.Shape.Cookie4Sided
            },
            {
                icon: "storefront",
                title: "Workshop",
                shape: MaterialShape.Shape.Flower
            }
        ]
        onTabSelected: index => root.weModeSelected(index)

        Behavior on opacity {
            MatusAnim {
                type: MatusAnim.FastEffects
            }
        }
    }
}
