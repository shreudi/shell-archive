pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import M3Shapes
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// Glass password entry field with M3 expressive shape bullets, smooth morphing
// submit arrow button, integrated spring loading indicator, and MultiEffect blurred shadow.
Item {
    id: root

    // --- Public API ---
    property string buffer: ""
    property bool isError: false
    property bool isAuthenticating: false
    property bool isCapsLock: false
    property real maxWidth: Math.round(380 * Theming.paddingMultiplier)
    property int _prevBufferLen: 0

    // --- Local State ---
    readonly property var shapeQueue: {
        const shapes = [MaterialShape.Shape.Slanted, MaterialShape.Shape.Arch, MaterialShape.Shape.Fan, MaterialShape.Shape.Arrow, MaterialShape.Shape.SemiCircle, MaterialShape.Shape.Triangle, MaterialShape.Shape.Diamond, MaterialShape.Shape.ClamShell, MaterialShape.Shape.Pentagon, MaterialShape.Shape.Gem, MaterialShape.Shape.Sunny, MaterialShape.Shape.VerySunny, MaterialShape.Shape.Cookie4Sided, MaterialShape.Shape.Ghostish, MaterialShape.Shape.SoftBurst]
        for (let i = shapes.length - 1; i > 0; i--) {
            const j = Math.floor(Math.random() * (i + 1))
            const temp = shapes[i]
            shapes[i] = shapes[j]
            shapes[j] = temp
        }
        return shapes
    }

    readonly property color dotColor: {
        if (root.isError)
            return Theming.error
        if (root.isAuthenticating)
            return Theming.primary
        return Theming.surfaceOn
    }

    signal submitted
    signal focusRequested

    onBufferChanged: {
        if (root.buffer.length > root._prevBufferLen)
            MatusSoundService.playKey(false)
        else if (root.buffer.length < root._prevBufferLen && (root.buffer.length > 0 || root._prevBufferLen === 1))
            MatusSoundService.playKey(true)
        root._prevBufferLen = root.buffer.length
    }

    // --- Layout & Geometry ---
    implicitHeight: Math.round(Theming.rowHeight * 1.15)
    implicitWidth: {
        if (root.buffer !== "" || root.isAuthenticating)
            return root.maxWidth
        const compact = placeholderText.implicitWidth + iconWrapper.implicitWidth + submitButton.implicitWidth + inputRow.spacing * 2 + Math.round(36 * Theming.paddingMultiplier)
        return Math.min(root.maxWidth, Math.max(compact, Math.round(240 * Theming.paddingMultiplier)))
    }
    width: implicitWidth

    Behavior on implicitWidth {
        MatusAnim {
            type: MatusAnim.FastSpatial
        }
    }

    // Frosted glass pill background with MultiEffect shadow (RectangularShadow fills behind translucent glass and darkens it)
    Rectangle {
        id: fieldBg

        anchors.fill: parent
        radius: height / 2
        color: Theming.withAlpha(Theming.surfaceContainerHigh, (MatusConfig.configLoaded ? MatusConfig.lockscreen.elementTransparency : 88) / 100)

        layer.enabled: root.visible && MatusConfig.appearance.shadowsEnabled
        layer.smooth: true
        layer.effect: MultiEffect {
            shadowEnabled: MatusConfig.appearance.shadowsEnabled
            blurMax: Theming.shellShadowBlurMax
            shadowColor: Theming.shellShadowColor
            shadowOpacity: Theming.shellShadowOpacity
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.IBeamCursor
            onClicked: root.focusRequested()
        }
    }

    RowLayout {
        id: inputRow

        anchors.fill: parent
        anchors.leftMargin: Math.round(8 * Theming.paddingMultiplier)
        anchors.rightMargin: Math.round(8 * Theming.paddingMultiplier)
        spacing: Theming.spacingSm

        // Left icon / morphing loading indicator / Caps Lock indicator
        Item {
            id: iconWrapper

            implicitWidth: Math.round(36 * Theming.paddingMultiplier)
            implicitHeight: Math.round(36 * Theming.paddingMultiplier)
            Layout.alignment: Qt.AlignVCenter

            MaterialShape {
                id: capsLockShape

                anchors.centerIn: parent
                implicitSize: Math.round(32 * Theming.paddingMultiplier)
                width: implicitSize
                height: implicitSize
                shape: MaterialShape.Shape.Cookie6Sided
                color: Theming.primary
                opacity: (root.isCapsLock && !root.isAuthenticating) ? 1 : 0
                scale: (root.isCapsLock && !root.isAuthenticating) ? 1 : 0.6
                animationDuration: MatusMotion.durationFastSpatial
                animationEasing.type: Easing.BezierSpline
                animationEasing.bezierCurve: MatusMotion.curveFastSpatial

                Behavior on opacity {
                    MatusAnim {
                        type: MatusAnim.FastEffects
                    }
                }

                Behavior on scale {
                    MatusAnim {
                        type: MatusAnim.FastSpatial
                    }
                }
            }

            MatusIcon {
                id: actionIcon

                anchors.centerIn: parent
                font.pixelSize: root.isCapsLock ? Math.round(18 * Theming.fontMultiplier) : Theming.iconSize
                text: "lock"
                fill: root.isCapsLock ? 1 : 0
                color: root.isCapsLock ? Theming.primaryOn : (root.buffer === "" ? Theming.surfaceVariantOn : root.dotColor)
                opacity: root.isAuthenticating ? 0 : 1
                scale: root.isAuthenticating ? 0.7 : 1

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }

                Behavior on opacity {
                    MatusAnim {
                        type: MatusAnim.FastEffects
                    }
                }

                Behavior on scale {
                    MatusAnim {
                        type: MatusAnim.FastSpatial
                    }
                }
            }

            MaterialLoadingIndicator {
                anchors.centerIn: parent
                implicitSize: Math.round(28 * Theming.paddingMultiplier)
                containerColor: "transparent"
                shapeColor: root.dotColor
                loading: root.isAuthenticating
                opacity: root.isAuthenticating ? 1 : 0
                scale: root.isAuthenticating ? 1 : 0.7

                Behavior on opacity {
                    MatusAnim {
                        type: MatusAnim.FastEffects
                    }
                }

                Behavior on scale {
                    MatusAnim {
                        type: MatusAnim.FastSpatial
                    }
                }
            }
        }

        // Center input field: placeholder and morphing character shapes
        Item {
            id: inputField

            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            transform: Translate {
                id: shakeTransform

                x: 0
            }

            MatusText {
                id: placeholderText

                anchors.centerIn: parent
                text: {
                    if (root.isAuthenticating)
                        return "Authenticating..."
                    if (root.isError)
                        return "Incorrect password"
                    return "Enter your password"
                }
                color: {
                    if (root.isError)
                        return Theming.error
                    if (root.isAuthenticating)
                        return Theming.secondary
                    return Theming.surfaceVariantOn
                }
                size: Theming.fontSizeNormal
                weight: MatusText.Weight.Medium
                opacity: root.buffer === "" ? 1 : 0

                Behavior on opacity {
                    MatusAnim {
                        type: MatusAnim.DefaultEffects
                    }
                }

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }

            ListView {
                id: charList

                readonly property real dotSize: Math.round(18 * Theming.paddingMultiplier)
                readonly property real totalWidth: count > 0 ? (count * dotSize + (count - 1) * spacing) : 0

                anchors.centerIn: parent

                implicitHeight: dotSize
                implicitWidth: totalWidth
                width: implicitWidth
                height: implicitHeight

                orientation: Qt.Horizontal
                spacing: Theming.spacing
                interactive: false

                model: ScriptModel {
                    values: root.buffer.split("")
                }

                delegate: CharItem {}

                Behavior on implicitWidth {
                    MatusAnim {
                        type: MatusAnim.FastSpatial
                    }
                }
            }
        }

        // Right submit button: M3 arrow morph
        Item {
            id: submitButton

            implicitWidth: Math.round(36 * Theming.paddingMultiplier)
            implicitHeight: Math.round(36 * Theming.paddingMultiplier)
            Layout.alignment: Qt.AlignVCenter

            MaterialShape {
                id: submitShape

                anchors.fill: parent
                color: root.buffer !== "" ? Theming.primary : Theming.withAlpha(Theming.surfaceVariant, 0.6)
                shape: root.buffer !== "" ? MaterialShape.Shape.Arrow : MaterialShape.Shape.Circle
                rotation: 90
                scale: root.buffer === "" ? 1 : submitMA.pressed ? 0.65 : submitMA.containsMouse ? 0.85 : 0.75
                animationDuration: MatusMotion.durationFastSpatial
                animationEasing.type: Easing.BezierSpline
                animationEasing.bezierCurve: MatusMotion.curveFastSpatial

                Behavior on scale {
                    MatusAnim {
                        type: MatusAnim.FastSpatial
                    }
                }

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.DefaultEffects
                    }
                }

                MouseArea {
                    id: submitMA

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: root.buffer !== "" ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        if (root.buffer !== "") {
                            root.submitted()
                            root.focusRequested()
                        }
                    }
                }
            }

            MatusIcon {
                id: submitIcon

                anchors.centerIn: parent
                text: "arrow_forward"
                font.pixelSize: Theming.iconSize
                color: Theming.surfaceVariantOn
                opacity: root.buffer !== "" ? 0 : 1

                Behavior on opacity {
                    MatusAnim {
                        type: MatusAnim.DefaultEffects
                    }
                }
            }
        }
    }

    // Shake on error
    SequentialAnimation {
        id: shakeAnim

        running: root.isError
        loops: 1

        NumberAnimation {
            target: shakeTransform
            property: "x"
            to: -Math.round(8 * Theming.paddingMultiplier)
            duration: MatusMotion.durationShort1
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveFastSpatial
        }

        NumberAnimation {
            target: shakeTransform
            property: "x"
            to: Math.round(8 * Theming.paddingMultiplier)
            duration: MatusMotion.durationShort1
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveFastSpatial
        }

        NumberAnimation {
            target: shakeTransform
            property: "x"
            to: -Math.round(6 * Theming.paddingMultiplier)
            duration: MatusMotion.durationShort1
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveFastSpatial
        }

        NumberAnimation {
            target: shakeTransform
            property: "x"
            to: Math.round(6 * Theming.paddingMultiplier)
            duration: MatusMotion.durationShort1
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveFastSpatial
        }

        NumberAnimation {
            target: shakeTransform
            property: "x"
            to: 0
            duration: MatusMotion.durationShort1
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveFastSpatial
        }
    }

    component CharItem: Item {
        id: charItem

        required property int index

        width: charList.dotSize
        height: charList.dotSize

        ListView.onRemove: {
            initAnim.stop()
            removeAnim.start()
        }

        SequentialAnimation {
            id: initAnim

            running: true

            ParallelAnimation {
                NumberAnimation {
                    target: charShape
                    property: "opacity"
                    from: 0
                    to: 1
                    duration: MatusMotion.durationFastEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveDefaultEffects
                }

                NumberAnimation {
                    target: charShape
                    property: "scale"
                    from: 0
                    to: 1
                    duration: MatusMotion.durationFastSpatial
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveFastSpatial
                }
            }

            PauseAnimation {
                duration: MatusMotion.durationShort4
            }

            PropertyAction {
                target: charShape
                property: "shape"
                value: MaterialShape.Shape.Circle
            }

            NumberAnimation {
                target: charShape
                property: "scale"
                to: 0.67
                duration: MatusMotion.durationFastSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveFastSpatial
            }
        }

        SequentialAnimation {
            id: removeAnim

            ScriptAction {
                script: charItem.ListView.delayRemove = true
            }

            ParallelAnimation {
                NumberAnimation {
                    target: charShape
                    property: "opacity"
                    to: 0
                    duration: MatusMotion.durationFastEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveDefaultEffects
                }

                NumberAnimation {
                    target: charShape
                    property: "scale"
                    to: 0.4
                    duration: MatusMotion.durationFastSpatial
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveFastSpatial
                }
            }

            ScriptAction {
                script: charItem.ListView.delayRemove = false
            }
        }

        MaterialShape {
            id: charShape

            anchors.centerIn: parent
            implicitSize: charList.dotSize * 1.35
            shape: root.shapeQueue[charItem.index % root.shapeQueue.length] ?? MaterialShape.Shape.Circle
            color: root.dotColor
            animationDuration: MatusMotion.durationFastSpatial
            animationEasing.type: Easing.BezierSpline
            animationEasing.bezierCurve: MatusMotion.curveFastSpatial

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.DefaultEffects
                }
            }

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }
    }
}
