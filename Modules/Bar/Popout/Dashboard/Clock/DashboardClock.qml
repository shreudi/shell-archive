pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core

// Full Clock dashboard page: Month calendar and live date summary on the left,
// Pomodoro / Stopwatch / Timer / Alarm productivity suite on the right.
// Publishes its own footprint — DashboardContent sizes the popout around the active view.
RowLayout {
    id: root

    // --- Local State ---
    property bool isOpen: false

    // --- Layout & Geometry ---
    readonly property int calendarWidth: calendarCol.implicitWidth
    readonly property int toolsWidth: Math.round(360 * Theming.paddingMultiplier)
    readonly property int totalHeight: calendarCol.implicitHeight

    implicitWidth: calendarWidth + Theming.spacingMd + toolsWidth
    implicitHeight: totalHeight
    spacing: Theming.spacingMd

    // Left column: Pomodoro / Stopwatch / Timer / Alarm tools card
    ClockTools {
        id: toolsCol

        Layout.preferredWidth: root.toolsWidth
        Layout.preferredHeight: root.totalHeight
        Layout.fillHeight: true
        isOpen: root.isOpen
    }

    // Right column: Calendar month grid + Date summary card
    ClockCalendar {
        id: calendarCol

        Layout.preferredWidth: root.calendarWidth
        Layout.preferredHeight: root.totalHeight
        Layout.fillHeight: true
        isOpen: root.isOpen
    }
}
