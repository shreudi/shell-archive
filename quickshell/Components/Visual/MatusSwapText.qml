pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations

// Expressive text label with animated vertical slide + fade transition on text swap.
// Wraps MatusText and swaps content via standard M3 motion curves.
Item {
    id: root

    // --- Public API ---
    property string text: ""
    property color color: Theming.surfaceOn
    property int weight: MatusText.Weight.Regular
    property int size: Theming.fontSizeSmall
    property string family: Theming.fontFamily
    property var axes: null
    property var features: ({})
    property int elide: Text.ElideNone
    property int horizontalAlignment: Text.AlignLeft
    property int verticalAlignment: Text.AlignVCenter
    property int renderType: -1
    property real swapShift: Math.round(6 * Theming.paddingMultiplier)
    property bool animated: true

    // True while this text or any ancestor is scaled or rotated
    readonly property bool transformed: {
        for (var p = root; p; p = p.parent) {
            if (Math.abs(p.scale - 1.0) > 0.001 || p.rotation % 360 !== 0)
                return true
        }
        return false
    }

    // --- Local State ---
    property string shownText: ""

    function beginSwap() {
        if (root.text === root.shownText)
            return
        if (!root.animated || !root.visible || root.shownText === "") {
            swapAnim.stop()
            swapSlide.y = 0
            label.opacity = 1
            root.shownText = root.text
            return
        }
        swapAnim.restart()
    }

    onTextChanged: root.beginSwap()

    implicitWidth: Math.min(Layout.maximumWidth > 0 ? Layout.maximumWidth : Infinity, label.implicitWidth)
    implicitHeight: label.implicitHeight
    clip: true

    Component.onCompleted: {
        root.shownText = root.text
    }

    MatusText {
        id: label

        anchors.fill: parent
        text: root.shownText
        color: root.color
        weight: root.weight
        size: root.size
        family: root.family
        axes: root.axes
        features: root.features
        elide: root.elide
        horizontalAlignment: root.horizontalAlignment
        verticalAlignment: root.verticalAlignment
        renderType: root.renderType >= 0 ? root.renderType : (root.transformed ? Text.QtRendering : Text.NativeRendering)
        transform: Translate {
            id: swapSlide
        }
    }

    SequentialAnimation {
        id: swapAnim

        // Exit — old text slides upward and fades out
        ParallelAnimation {
            NumberAnimation {
                target: swapSlide
                property: "y"
                to: -root.swapShift
                duration: MatusMotion.durationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveStandardAccel
            }

            NumberAnimation {
                target: label
                property: "opacity"
                to: 0
                duration: MatusMotion.durationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveStandardAccel
            }
        }

        ScriptAction {
            script: {
                root.shownText = root.text
            }
        }

        // Enter — new text slides in from below and fades in
        ParallelAnimation {
            NumberAnimation {
                target: swapSlide
                property: "y"
                from: root.swapShift
                to: 0
                duration: MatusMotion.durationDefaultEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveStandardDecel
            }

            NumberAnimation {
                target: label
                property: "opacity"
                to: 1
                duration: MatusMotion.durationDefaultEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveStandardDecel
            }
        }
    }
}
