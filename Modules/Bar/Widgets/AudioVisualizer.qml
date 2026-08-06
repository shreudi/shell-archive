pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Bar

// Bar audio visualizer — pill of frequency bars driven by MatusCavaService.
// retain/release refcounts the shared cava process; it only runs while this
// widget and/or the background visualizer is mounted. Fixed barCount, downsampled
// (nearest-bin) from the shared cava stream — independent of MatusConfig.visualizerBars.
MatusBarPillWidget {
    id: root

    // --- Layout & Geometry ---
    readonly property int dotSize: Math.round(3 * Theming.paddingMultiplier)
    readonly property real maxBarHeight: Theming.barPillHeight * 0.7
    // Fixed bar count for the small pill — independent of MatusConfig.visualizerBars
    // (which is tuned for the wide background visualizer). Cava data is downsampled below.
    readonly property int barCount: 12
    // Silent when no data or peak below threshold — bars rest at dotSize floor, opacity dims.
    readonly property bool isSilent: MatusCavaService.cavaData.length === 0 || Math.max.apply(null, MatusCavaService.cavaData) < 0.03

    Component.onCompleted: MatusCavaService.retain()
    Component.onDestruction: MatusCavaService.release()

    // Frequency bars — fixed barCount, nearest-bin downsampled from MatusCavaService.cavaData
    // (which may hold more points than barCount).
    // Each delegate is a fixed-height slot (maxBarHeight) so the row stays vertically stable;
    // the inner rect is center-pinned and grows symmetrically (no per-frame recentering bounce).
    Repeater {
        model: root.barCount

        Item {
            id: slot

            required property int index

            Layout.alignment: Qt.AlignVCenter
            Layout.preferredWidth: root.dotSize
            Layout.preferredHeight: root.maxBarHeight

            Rectangle {
                width: root.dotSize
                height: {
                    var data = MatusCavaService.cavaData;
                    if (data.length === 0)
                        return root.dotSize;
                    var srcIdx = Math.floor(slot.index * data.length / root.barCount);
                    return Math.max(root.dotSize, data[Math.min(srcIdx, data.length - 1)] * root.maxBarHeight);
                }
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: Math.round(2 * Theming.paddingMultiplier)
                radius: root.dotSize / 2
                color: Theming.primary
                opacity: root.isSilent ? 0.3 : 0.85

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theming.motionDurationSlowEffects
                    }
                }
            }
        }
    }
}
