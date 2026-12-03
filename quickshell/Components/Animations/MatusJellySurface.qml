pragma ComponentBehavior: Bound

import "./BlobJelly.js" as BlobJelly
import QtQuick
import qs.Core

// Blob spring and optional dent spring for one closing surface.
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
    property real dentGain: BlobJelly.slapGain
    property real dentMaxStretch: BlobJelly.slapMaxStretch
    // Deep-slap dent preset: hotter dent tuning with its own spring (implies
    // separateDentSpring) — the drawer and Hub miniature close slaps.
    property bool dentSlap: false
    // Use the blob spring for the dent when both motions share one tuning.
    property bool separateDentSpring: false
    // Junction the dent slaps, in the background field's coordinates. The depth
    // nulls at rest and at reach 0, so gate surfaces just bind dentEnabled.
    property real dentX: 0
    property real dentY: 0
    property real dentReach: 0
    property real dentThickness: MatusConfig.bar.connectedFrameThickness

    readonly property real stretch: root.driveGated && root.source === 0 ? 1 : blobSpring.stretch
    readonly property bool _dentSpringLive: root.separateDentSpring || root.dentSlap
    readonly property real dentStretch: root._dentSpringLive ? dentSpring.stretch : blobSpring.stretch
    readonly property bool active: root._dentSpringLive ? dentSpring.active : blobSpring.active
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
        gain: root.blobSlap ? BlobJelly.slapGain : root.blobGain
        maxStretch: root.blobSlap ? BlobJelly.slapMaxStretch : root.blobMaxStretch
        stiffness: root.blobStiffness
        damping: root.blobDamping
    }

    MatusJelly {
        id: dentSpring

        // Always connected so the dent can be ready when its output gate opens.
        source: root._dentSpringLive ? root.source : 0
        gain: root.dentSlap ? BlobJelly.deepSlapGain : root.dentGain
        maxStretch: root.dentSlap ? BlobJelly.deepSlapMaxStretch : root.dentMaxStretch
    }
}
