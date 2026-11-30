pragma ComponentBehavior: Bound

import "./BlobJelly.js" as BlobJelly
import QtQuick
import qs.Core

// Close-surface jelly: a blob spring plus an optional hotter dent spring behind
// one source — the unit the blob field consumes (stretch, dent, matrix).
Item {
    id: root

    // Extent in px, or a dimensionless BlobJelly.closeDrive.
    property real source: 0
    // Source is a close-drive: freeze stretch at 1 while it rests (opens stay
    // clean). The dent stretch stays live so the slap settles visibly (§7.6).
    property bool driveGated: false
    // Blob spring tuning — launcher-class defaults, slap class via blobSlap.
    property bool blobSlap: false
    property real blobGain: 0.006
    property real blobMaxStretch: 0.35
    property real blobStiffness: 200
    property real blobDamping: 16
    // Emit a dent descriptor only while the surface-specific geometry is live.
    property bool dentEnabled: false
    property real dentGain: 0.04
    property real dentMaxStretch: 0.2
    // Use the blob spring for the dent when both motions share one tuning.
    property bool separateDentSpring: false
    // Junction the dent slaps, in the background field's coordinates. The depth
    // nulls at rest and at reach 0, so gate surfaces just bind dentEnabled.
    property real dentX: 0
    property real dentY: 0
    property real dentReach: 0
    property real dentThickness: MatusConfig.bar.connectedFrameThickness

    readonly property real stretch: root.driveGated && root.source === 0 ? 1 : blobSpring.stretch
    readonly property real dentStretch: root.separateDentSpring ? dentSpring.stretch : blobSpring.stretch
    readonly property bool active: root.separateDentSpring ? dentSpring.active : blobSpring.active
    readonly property var dent: root.dentEnabled && root.dentReach > 0 ? BlobJelly.dent(root.dentX, root.dentY, root.dentReach, root.dentThickness, root.dentStretch) : null

    function matrixFor(width, height, motionVertical, atStart, compressPerpendicular, intensity) {
        return blobSpring.matrixFor(width, height, motionVertical, atStart, compressPerpendicular, intensity)
    }

    function rectFor(rect, motionVertical, atStart, compress, stretchOverride) {
        return blobSpring.rectFor(rect, motionVertical, atStart, compress, stretchOverride)
    }

    MatusJelly {
        id: blobSpring

        source: root.source
        gain: root.blobSlap ? 0.04 : root.blobGain
        maxStretch: root.blobSlap ? 0.2 : root.blobMaxStretch
        _stiffness: root.blobStiffness
        _damping: root.blobDamping
    }

    MatusJelly {
        id: dentSpring

        // Always connected so the dent can be ready when its output gate opens.
        source: root.separateDentSpring ? root.source : 0
        gain: root.dentGain
        maxStretch: root.dentMaxStretch
    }
}
