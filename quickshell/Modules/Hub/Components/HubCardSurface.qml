pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Hub

// Base interactive card container for Hub bento tiles.
Rectangle {
    id: root

    required property int chapterIdx
    required property HubState hubState
    property bool showChapterNumber: true
    property real cascadeT: 1.0
    readonly property bool hovered: cardArea.containsMouse
    default property alias content: contentContainer.data

    readonly property var ch: HubChapters.chapters[root.chapterIdx] ?? ({})
    readonly property var tone: HubChapters.toneFor(root.chapterIdx)
    property real _hoverFactor: 1.0

    function _syncHoverFactor(): void {
        root._hoverFactor = root.cascadeT > 0.99 ? (cardArea.pressed ? 0.98 : (cardArea.containsMouse ? 1.008 : 1.0)) : 1.0
    }

    color: root.tone.bg
    radius: cardArea.containsMouse ? Math.round(44 * Theming.radiusMultiplier) : Math.round(28 * Theming.radiusMultiplier)
    opacity: Math.max(0.0, Math.min(1.0, root.cascadeT))
    scale: (0.85 + 0.15 * root.cascadeT) * root._hoverFactor
    transformOrigin: Item.Center
    z: cardArea.containsMouse ? 2 : 1
    clip: true
    transform: Translate {
        y: (1.0 - root.cascadeT) * Math.round(20 * Theming.paddingMultiplier)
    }
    layer.enabled: root.cascadeT > 0.001 && root.cascadeT < 0.999
    layer.smooth: true

    onCascadeTChanged: root._syncHoverFactor()

    Behavior on radius {
        MatusAnim {
            type: MatusAnim.FastSpatial
        }
    }

    Behavior on _hoverFactor {
        MatusAnim {
            type: MatusAnim.FastSpatial
        }
    }

    Connections {
        function onContainsMouseChanged() {
            root._syncHoverFactor()
        }

        function onPressedChanged() {
            root._syncHoverFactor()
        }

        target: cardArea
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
        color: root.chapterIdx === 0 ? Theming.surfaceOn : root.tone.on
        opacity: root.chapterIdx === 0 ? 0.95 : 0.75
        z: 4
    }

    MouseArea {
        id: cardArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => ripple.triggerRipple(mouse.x, mouse.y)
        onClicked: {
            MatusSoundService.playUi("ui-nav")
            root.hubState.openChapter(root.chapterIdx)
        }
    }
}
