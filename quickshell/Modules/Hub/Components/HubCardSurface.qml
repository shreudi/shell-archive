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
    readonly property bool hovered: cardArea.containsMouse
    readonly property bool cascadeRunning: cascadeAnim.running
    default property alias content: contentContainer.data

    readonly property var ch: HubChapters.chapters[root.chapterIdx] ?? ({})
    readonly property var tone: HubChapters.toneFor(root.chapterIdx)
    readonly property int _cascadeDelayMs: Math.min(MatusMotion.scaledMs(360), Math.max(0, root.chapterIdx) * MatusMotion.scaledMs(36))
    readonly property real _restOffset: Math.round(20 * Theming.paddingMultiplier)
    property real _hoverFactor: 1.0
    property bool _cascadeDone: true

    function _syncHoverFactor(): void {
        root._hoverFactor = root._cascadeDone ? (cardArea.pressed ? 0.98 : (cardArea.containsMouse ? 1.008 : 1.0)) : 1.0
    }

    function resetCascade(): void {
        cascadeAnim.stop()
        root._cascadeDone = false
        root.opacity = 0.0
        cascadeScale.xScale = 0.85
        cascadeScale.yScale = 0.85
        cascadeTranslate.y = root._restOffset
        root._syncHoverFactor()
    }

    function restartCascade(): void {
        root.resetCascade()
        cascadeAnim.start()
    }

    color: root.tone.bg
    radius: cardArea.containsMouse ? Math.round(44 * Theming.radiusMultiplier) : Math.round(28 * Theming.radiusMultiplier)
    scale: root._hoverFactor
    transformOrigin: Item.Center
    z: cardArea.containsMouse ? 2 : 1
    clip: true
    transform: [
        Scale {
            id: cascadeScale

            origin.x: root.width / 2
            origin.y: root.height / 2
        },
        Translate {
            id: cascadeTranslate
        }
    ]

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

    SequentialAnimation {
        id: cascadeAnim

        onFinished: {
            root._cascadeDone = true
            root._syncHoverFactor()
        }

        PauseAnimation {
            duration: root._cascadeDelayMs
        }

        ParallelAnimation {
            OpacityAnimator {
                target: root
                from: 0.0
                to: 1.0
                duration: MatusMotion.durationSlowSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveDefaultSpatial
            }

            NumberAnimation {
                target: cascadeScale
                properties: "xScale,yScale"
                from: 0.85
                to: 1.0
                duration: MatusMotion.durationSlowSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveDefaultSpatial
            }

            NumberAnimation {
                target: cascadeTranslate
                property: "y"
                from: root._restOffset
                to: 0
                duration: MatusMotion.durationSlowSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveDefaultSpatial
            }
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
