pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core

// Full Clock dashboard page: Pomodoro / Stopwatch / Timer / Alarm productivity
// suite on the left, time-progress column (Today hero + Rhythm rows) on the
// right. Publishes its own footprint — DashboardContent sizes the popout
// around the active view.
RowLayout {
    id: root

    // --- Local State ---
    property bool isOpen: false
    property var bar: null

    // --- Layout & Geometry ---
    readonly property int progressWidth: progressCol.implicitWidth
    readonly property int toolsWidth: Math.round(430 * Theming.paddingMultiplier)
    readonly property int totalHeight: Math.max(toolsCol.implicitHeight, progressCol.implicitHeight)

    implicitWidth: progressWidth + Theming.spacingMd + toolsWidth
    implicitHeight: totalHeight
    spacing: Theming.spacingMd

    // Left column: Pomodoro / Stopwatch / Timer / Alarm tools card
    ClockTools {
        id: toolsCol

        Layout.preferredWidth: root.toolsWidth
        Layout.preferredHeight: root.totalHeight
        Layout.fillHeight: true
        isOpen: root.isOpen
        bar: root.bar
    }

    // Right column: Today hero card + week/month/year rhythm rows
    ClockProgress {
        id: progressCol

        Layout.preferredWidth: root.progressWidth
        Layout.preferredHeight: root.totalHeight
        Layout.fillHeight: true
        isOpen: root.isOpen
    }
}
