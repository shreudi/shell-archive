pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Visual
import qs.Modules.Hub

// HubCardSurface — Base interactive card container for Hub bento tiles.
// Provides tonal container styling, hover corner-radius morphing, and press ripple.
Rectangle {
    id: root

    // --- Public API ---
    required property int chapterIdx
    required property HubState hubState
    default property alias content: contentContainer.data

    // --- Local State ---
    readonly property var ch: HubChapters.chapters[root.chapterIdx] ?? ({})
    readonly property var tone: HubChapters.toneFor(ch.hueType ?? "neutral")

    // --- Bindings ---
    color: root.tone.cont
    radius: cardArea.containsMouse ? Math.round(44 * Theming.radiusMultiplier) : Math.round(28 * Theming.radiusMultiplier)
    clip: true

    Behavior on radius {
        NumberAnimation {
            duration: MatusMotion.durationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveFastSpatial
        }
    }

    // --- Child Objects ---
    MatusRipple {
        id: ripple

        anchors.fill: parent
        cornerRadius: root.radius
        rippleColor: root.tone.acc
    }

    Item {
        id: contentContainer

        anchors.fill: parent
    }

    MouseArea {
        id: cardArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => ripple.triggerRipple(mouse.x, mouse.y)
        onClicked: root.hubState.openChapter(root.chapterIdx)
    }
}
