pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations

// Analog background clock widget container hosting the cookie dial.
// Stays at its pre-entrance state (invisible) until started — hosts gate
// creation on MatusOverlays.shellReady so the widget never shows mid-boot,
// then it pops in once (DashboardClock warm-entrance pattern).
Item {
    id: root

    implicitWidth: cookie.implicitWidth
    implicitHeight: cookie.implicitHeight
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
        id: cookie

        anchors.centerIn: parent
    }
}
