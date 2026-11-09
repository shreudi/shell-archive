pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Modules.Bar
import qs.Modules.Bar.Components

// Bar audio visualiser — frequency bars driven by MatusCavaService.
// retain/release refcounts the shared cava process; it only runs while this
// widget and/or the island mini visualiser holds a reference.
MatusBarPillWidget {
    id: root

    // --- Layout & Geometry ---
    // Auto-size floor (all slots at dotSize). Computed from the bars' metrics;
    // reading bars.implicitWidth would create a width → implicitWidth → width
    // loop that QML silently breaks on the first size change.
    readonly property int minPillWidth: bars.barCount * bars.dotSize + (bars.barCount - 1) * bars.barSpacing + padH * 2
    readonly property int minPillHeight: bars.barCount * bars.dotSize + (bars.barCount - 1) * bars.barSpacing + padH * 2

    // Configurable width (Hub: Visualiser Settings); clamped so bars never overflow.
    width: root.orientation === BarGeometry.Orientation.Vertical ? Theming.barPillHeight : Math.max(minPillWidth, Math.round(MatusConfig.bar.widgets.audioVisualiser.pillWidth * Theming.paddingMultiplier))
    // Settled height comes from config, not implicitHeight
    height: root.orientation === BarGeometry.Orientation.Vertical ? Math.max(minPillHeight, Math.round(MatusConfig.bar.widgets.audioVisualiser.pillWidth * Theming.paddingMultiplier)) : Theming.barPillHeight

    Component.onCompleted: MatusCavaService.retain()
    Component.onDestruction: MatusCavaService.release()

    onClicked: {
        const action = MatusConfig.visualiser.clickAction
        if (action === "mediaPlayer")
            MatusOverlays.toggleMediaPlayer(root)
        else if (action === "dashboard")
            MatusOverlays.toggleDashboard("music", root)
    }

    // Bars spread across the pill's inner axis as the pill widens.
    MatusCavaBars {
        id: bars

        orientation: root.orientation
        slotWidth: Math.max(bars.dotSize, (root.width - root.padH * 2 - (bars.barCount - 1) * bars.barSpacing) / bars.barCount)
        slotHeight: Math.max(bars.dotSize, (root.height - root.padH * 2 - (bars.barCount - 1) * bars.barSpacing) / bars.barCount)
        Layout.alignment: root.orientation === BarGeometry.Orientation.Vertical ? Qt.AlignHCenter : Qt.AlignVCenter
    }
}
