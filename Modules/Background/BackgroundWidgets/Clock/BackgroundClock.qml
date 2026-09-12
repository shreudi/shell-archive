pragma ComponentBehavior: Bound

import QtQuick
import qs.Components.Animations

// Background clock widget container hosting the active clock style.
// Stays at its pre-entrance state (invisible) until started — hosts gate
// creation on MatusOverlays.shellReady so the widget never shows mid-boot,
// then it pops in once (DashboardClock warm-entrance pattern).
Item {
    id: root

    implicitWidth: cookieClock.implicitWidth
    implicitHeight: cookieClock.implicitHeight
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

    CookieClock {
        id: cookieClock

        anchors.centerIn: parent
    }
}
