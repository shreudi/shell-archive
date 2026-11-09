pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Modules.Bar

// Shared cava frequency-bars renderer: fixed-height slots with center-pinned
// bars, downsampled once per frame from MatusCavaService. Purely visual —
// consumers own the cava retain/release lifetime (pill AudioVisualiser,
// island mini visualiser). Bar count is fixed here, independent of
// MatusConfig.visualiser.bars (which is tuned for the wide background visualiser).
Item {
    id: root

    // --- Public API ---
    property int barCount: 12
    property int orientation: 0
    // Deprecated alias of orientation; delete in Phase A3 (see vertical-bar-widget-orientation.md).
    readonly property bool vertical: orientation === BarGeometry.Orientation.Vertical
    property real dotSize: Math.round(3 * Theming.paddingMultiplier)
    property real maxBarHeight: Theming.barPillHeight * 0.7
    property real gain: MatusConfig.bar.widgets.audioVisualiser.pillGain

    // --- Layout & Geometry ---
    readonly property real barSpacing: Theming.spacingSm
    // Width of each slot; defaults to dotSize (compact row). Consumers that want
    // bars to spread across a wider area override this from their own width
    // (pill AudioVisualiser) — deriving it from `width` here would loop with
    // implicitWidth under layout-driven sizing.
    property real slotWidth: dotSize
    property real slotHeight: dotSize
    // Silent when no data or service reports silence — bars rest at dotSize floor, opacity dims.
    readonly property bool isSilent: MatusCavaService.isSilent

    // Pre-downsample raw Cava frequencies into a barCount height array once per
    // frame so Repeater delegates perform direct index lookups without looping.
    readonly property var barHeights: {
        const count = root.barCount
        const dot = root.dotSize

        if (!root.visible || root.opacity <= 0.01)
            return new Array(count).fill(dot)

        const data = MatusCavaService.cavaData
        const maxH = root.maxBarHeight
        const dataLen = data.length

        if (dataLen === 0)
            return new Array(count).fill(dot)

        const heights = new Array(count)
        const binSize = dataLen / count

        for (let i = 0; i < count; i++) {
            const start = Math.floor(i * binSize)
            const end = Math.min(dataLen, Math.max(start + 1, Math.floor((i + 1) * binSize)))
            let sum = 0
            for (let j = start; j < end; j++)
                sum += data[j]
            const avg = sum / (end - start)
            const val = Math.min(1.0, avg * root.gain)
            heights[i] = Math.max(dot, val * maxH)
        }
        return heights
    }

    implicitWidth: root.orientation === BarGeometry.Orientation.Vertical ? maxBarHeight : barCount * slotWidth + (barCount - 1) * barSpacing
    implicitHeight: root.orientation === BarGeometry.Orientation.Vertical ? (barCount * slotHeight + (barCount - 1) * barSpacing) : maxBarHeight

    // Each slot is a fixed cell so the row stays stable; the inner bar is
    // center-pinned and grows symmetrically (no recentering bounce).
    Row {
        visible: root.orientation !== BarGeometry.Orientation.Vertical
        anchors.centerIn: parent
        spacing: root.barSpacing

        Repeater {
            model: root.orientation === BarGeometry.Orientation.Vertical ? 0 : root.barCount

            Item {
                id: slot

                required property int index

                width: root.slotWidth
                height: root.maxBarHeight

                Rectangle {
                    width: root.dotSize
                    height: root.barHeights[slot.index] ?? root.dotSize
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: Math.round(1.2 * Theming.fontMultiplier)
                    radius: root.dotSize / 2
                    color: Theming.primary
                    opacity: root.isSilent ? 0.3 : 0.85

                    Behavior on opacity {
                        MatusAnim {
                            type: MatusAnim.SlowEffects
                        }
                    }
                }
            }
        }
    }

    Column {
        visible: root.orientation === BarGeometry.Orientation.Vertical
        anchors.centerIn: parent
        spacing: root.barSpacing

        Repeater {
            model: root.orientation === BarGeometry.Orientation.Vertical ? root.barCount : 0

            Item {
                id: vslot

                required property int index

                width: root.maxBarHeight
                height: root.slotHeight

                Rectangle {
                    width: root.barHeights[vslot.index] ?? root.dotSize
                    height: root.dotSize
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                    radius: root.dotSize / 2
                    color: Theming.primary
                    opacity: root.isSilent ? 0.3 : 0.85

                    Behavior on opacity {
                        MatusAnim {
                            type: MatusAnim.SlowEffects
                        }
                    }
                }
            }
        }
    }
}
