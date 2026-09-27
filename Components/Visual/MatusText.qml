pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Standardized styled text primitive for all UI labels across Matushell.
// Encapsulates Google Sans Flex variable font axes (wght/wdth), default colors,
// auto-scaling font size tokens, number font optimizations, and optional text-change animations.
Text {
    id: root

    // --- Public API ---
    enum Weight {
        Light,
        Regular,
        Medium,
        DemiBold,
        Bold
    }

    property int weight: MatusText.Weight.Regular
    property alias size: root.font.pixelSize
    property var axes: null
    property bool autoNumberFont: true
    property bool animateChange: false
    property real animationDistanceX: 0
    property real animationDistanceY: 6

    // --- Local State ---
    readonly property bool isNumberOnly: autoNumberFont && /^\d+$/.test(text)

    // --- Helper Functions ---
    function resolvedAxes() {
        if (axes !== null)
            return axes;

        if (isNumberOnly) {
            return ({
                    "wght": resolvedWghtValue()
                });
        }

        switch (weight) {
        case MatusText.Weight.Light:
            return Theming.fontAxesLight;
        case MatusText.Weight.Regular:
            return Theming.fontAxesRegular;
        case MatusText.Weight.Medium:
            return Theming.fontAxesMedium;
        case MatusText.Weight.DemiBold:
            return Theming.fontAxesDemiBold;
        case MatusText.Weight.Bold:
            return Theming.fontAxesBold;
        default:
            return Theming.fontAxesRegular;
        }
    }

    function resolvedWghtValue() {
        switch (weight) {
        case MatusText.Weight.Light:
            return 300;
        case MatusText.Weight.Regular:
            return 450;
        case MatusText.Weight.Medium:
            return 500;
        case MatusText.Weight.DemiBold:
            return 550;
        case MatusText.Weight.Bold:
            return 700;
        default:
            return 450;
        }
    }

    function resolvedWeight() {
        switch (weight) {
        case MatusText.Weight.Light:
            return Theming.fontWeightLight;
        case MatusText.Weight.Regular:
            return Theming.fontWeightNormal;
        case MatusText.Weight.Medium:
            return Theming.fontWeightMedium;
        case MatusText.Weight.DemiBold:
            return Theming.fontWeightDemiBold;
        case MatusText.Weight.Bold:
            return Theming.fontWeightBold;
        default:
            return Theming.fontWeightNormal;
        }
    }

    // --- Layout & Styling ---
    renderType: Text.NativeRendering
    verticalAlignment: Text.AlignVCenter
    font.family: Theming.fontFamily
    font.pixelSize: Theming.fontSizeSmall
    font.variableAxes: resolvedAxes()
    font.weight: resolvedWeight()
    color: Theming.surfaceOn
    linkColor: Theming.primary

    // --- Transform ---
    transform: Translate {
        id: slideTranslate
    }

    // --- Text Transition ---
    Behavior on text {
        enabled: root.animateChange

        SequentialAnimation {
            alwaysRunToEnd: true

            ParallelAnimation {
                NumberAnimation {
                    target: slideTranslate
                    property: "x"
                    to: -root.animationDistanceX
                    duration: MatusMotion.durationFastEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveFastEffects
                }

                NumberAnimation {
                    target: slideTranslate
                    property: "y"
                    to: -root.animationDistanceY
                    duration: MatusMotion.durationFastEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveFastEffects
                }

                NumberAnimation {
                    target: root
                    property: "opacity"
                    to: 0.0
                    duration: MatusMotion.durationFastEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveFastEffects
                }
            }

            PropertyAction {}

            PropertyAction {
                target: slideTranslate
                property: "x"
                value: root.animationDistanceX
            }

            PropertyAction {
                target: slideTranslate
                property: "y"
                value: root.animationDistanceY
            }

            ParallelAnimation {
                NumberAnimation {
                    target: slideTranslate
                    property: "x"
                    to: 0
                    duration: MatusMotion.durationDefaultEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveFastEffects
                }

                NumberAnimation {
                    target: slideTranslate
                    property: "y"
                    to: 0
                    duration: MatusMotion.durationDefaultEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveFastEffects
                }

                NumberAnimation {
                    target: root
                    property: "opacity"
                    to: 1.0
                    duration: MatusMotion.durationDefaultEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveFastEffects
                }
            }
        }
    }
}
