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
    property bool showChapterNumber: true
    readonly property bool hovered: cardArea.containsMouse
    default property alias content: contentContainer.data

    // --- Local State ---
    readonly property var ch: HubChapters.chapters[root.chapterIdx] ?? ({})
    readonly property var tone: HubChapters.toneFor(root.chapterIdx)

    // --- Bindings ---
    color: root.tone.bg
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

    MatusText {
        id: chapterNum

        visible: root.showChapterNumber && (root.ch.number ?? "") !== ""
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: root.chapterIdx === 0 ? Math.round(24 * Theming.paddingMultiplier) : Math.round(18 * Theming.paddingMultiplier)
        anchors.rightMargin: root.chapterIdx === 0 ? Math.round(24 * Theming.paddingMultiplier) : Math.round(20 * Theming.paddingMultiplier)
        text: root.ch.number ?? ""
        size: Math.round(16 * Theming.fontMultiplier)
        weight: MatusText.Weight.DemiBold
        color: root.chapterIdx === 0 ? "white" : root.tone.on
        opacity: root.chapterIdx === 0 ? 0.95 : 0.75
        z: 4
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
