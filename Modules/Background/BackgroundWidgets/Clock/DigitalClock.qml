pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations

// Digital background clock widget container hosting the active digital style
// (giant pixel digits or stacked date and time text). Stays at its
// pre-entrance state (invisible) until started — hosts gate creation on
// MatusOverlays.shellReady so the widget never shows mid-boot, then it pops
// in once (DashboardClock warm-entrance pattern).
Item {
    id: root

    implicitWidth: styleLoader.item ? styleLoader.item.implicitWidth : 0
    implicitHeight: styleLoader.item ? styleLoader.item.implicitHeight : 0
    width: implicitWidth
    height: implicitHeight

    // Pre-entrance state — PopAnim.start() animates both to their final values
    opacity: 0.0
    scale: 0.9

    Component.onCompleted: Qt.callLater(popAnim.start)

    PopAnim {
        id: popAnim

        target: root
    }

    // Only the active style is instantiated; a warm swap on style change would
    // clobber the wrapper's implicit size mid-drag for no benefit.
    Loader {
        id: styleLoader

        anchors.centerIn: parent
        sourceComponent: MatusConfig.backgroundWidgets.clock.digital.style === "stacked" ? stackedClock : pixelClock
    }

    Component {
        id: pixelClock

        PixelClock {}
    }

    Component {
        id: stackedClock

        StackedClock {}
    }
}
