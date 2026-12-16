import QtQuick
import qs.Core

// Reusable linear cascade driver; call tFor(index) for per-item eased progress.
QtObject {
    id: root

    property int count: 1
    property int enterMs: MatusMotion.durationDefaultSpatial
    property int stepMs: 22
    property int capMs: 320
    readonly property int totalMs: MatusMotion.cascadeTotalMsWith(root.count, root.enterMs, root.stepMs, root.capMs)
    property real progress: 0.0
    property bool _snapping: false

    function tFor(index: int): real {
        return MatusMotion.cascadeTWith(root.progress, index, root.count, root.enterMs, root.stepMs, root.capMs)
    }

    function reset(): void {
        root._snapping = true
        root.progress = 0.0
        root._snapping = false
    }

    function restart(): void {
        root.reset()
        root.progress = 1.0
    }

    // Linear scalar; per-item slices carry MatusMotion.easeSpatial (EditModeDrawer pattern)
    Behavior on progress {
        enabled: !root._snapping

        NumberAnimation {
            duration: root.totalMs
            alwaysRunToEnd: true
        }
    }
}
