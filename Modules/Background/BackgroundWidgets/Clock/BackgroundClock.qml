pragma ComponentBehavior: Bound

import QtQuick

// Background clock widget container hosting the active clock style.
Item {
    id: root

    implicitWidth: cookieClock.implicitWidth
    implicitHeight: cookieClock.implicitHeight
    width: implicitWidth
    height: implicitHeight

    CookieClock {
        id: cookieClock

        anchors.centerIn: parent
    }
}
