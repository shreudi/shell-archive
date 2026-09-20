pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Modules.Bar.Components

// Bar audio visualiser — frequency bars driven by MatusCavaService.
// retain/release refcounts the shared cava process; it only runs while this
// widget and/or the background visualiser is mounted.
MatusBarPillWidget {
    id: root

    // --- Layout & Geometry ---
    readonly property int dotSize: Math.round(3 * Theming.paddingMultiplier)
    readonly property real maxBarHeight: Theming.barPillHeight * 0.7
    // Fixed bar count — independent of MatusConfig.visualiser.bars
    // (which is tuned for the wide background visualiser). Cava data is downsampled below.
    readonly property int barCount: 12
    // Matches the pill shell's inner RowLayout spacing so slot math fills the pill exactly.
    readonly property int barSpacing: Theming.spacingSm
    // Slots share the pill's inner width so bars spread when the pill widens;
    // clamped to dotSize so the layout never collapses below the auto width.
    readonly property real slotWidth: Math.max(dotSize, (width - padH * 2 - (barCount - 1) * barSpacing) / barCount)
    // Auto-size floor (all slots at dotSize). Computed directly instead of reading
    // implicitWidth — width → implicitWidth → slots → width would be a binding loop
    // that QML silently breaks on the first size change.
    readonly property int minPillWidth: barCount * dotSize + (barCount - 1) * barSpacing + padH * 2
    // Silent when no data or service reports silence — bars rest at dotSize floor, opacity dims.
    readonly property bool isSilent: MatusCavaService.isSilent

    // Configurable slot width (Hub: Visualiser Settings); clamped so bars never overflow.
    // Bar sections host widgets in a plain Row — width binding, not Layout attached props.
    width: Math.max(minPillWidth, Math.round(MatusConfig.bar.widgets.audioVisualiser.pillWidth * Theming.paddingMultiplier))

    Component.onCompleted: MatusCavaService.retain()
    Component.onDestruction: MatusCavaService.release()

    onClicked: {
        if (MatusConfig.visualiser.opensMediaPlayer)
            MatusOverlays.toggleMediaPlayer(root);
    }

    // Each delegate is a fixed-height slot (maxBarHeight) so the row stays vertically stable;
    // the inner rect is center-pinned and grows symmetrically (no per-frame recentering bounce).
    Repeater {
        model: root.barCount

        Item {
            id: slot

            required property int index

            Layout.alignment: Qt.AlignVCenter
            Layout.preferredWidth: root.slotWidth
            Layout.preferredHeight: root.maxBarHeight

            Rectangle {
                width: root.dotSize
                height: {
                    const data = MatusCavaService.cavaData;
                    if (data.length === 0)
                        return root.dotSize;
                    const binSize = data.length / root.barCount;
                    const start = Math.floor(slot.index * binSize);
                    const end = Math.min(data.length, Math.max(start + 1, Math.floor((slot.index + 1) * binSize)));
                    let sum = 0;
                    for (let j = start; j < end; j++)
                        sum += data[j];
                    const avg = sum / (end - start);
                    const val = Math.min(1.0, avg * MatusConfig.bar.widgets.audioVisualiser.pillGain);
                    return Math.max(root.dotSize, val * root.maxBarHeight);
                }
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
