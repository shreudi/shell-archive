pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Shapes
import qs.Components.Sliders
import qs.Components.Visual

// Illustrator for M3 expressive motion tokens featuring shapes, sliders, switches, and buttons
MatusConnectedRect {
    id: root

    property var tone: null
    property int _currentShapeIdx: 0
    property real _shapeScale: 1.0
    property real _shapeRotation: 0.0
    property real _demoSliderValue: 0.65
    property bool _demoToggleState: true
    property bool _demoButtonActive: false
    property int _sliderStepIdx: 0

    readonly property var effTone: root.tone ?? QsWindow.window?.currentTone ?? null
    readonly property var _hubTone: effTone
    readonly property color wellColor: effTone ? effTone.well : Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)
    readonly property color accColor: effTone ? effTone.acc : Theming.primary
    readonly property color accOnColor: effTone ? effTone.accOn : Theming.primaryOn
    readonly property color textColor: effTone ? effTone.on : Theming.surfaceOn
    readonly property color textVariantColor: effTone ? (effTone.onVariant ?? effTone.on) : Theming.surfaceVariantOn
    readonly property var previewShapes: [MaterialShape.Shape.Cookie9Sided, MaterialShape.Shape.Sunny, MaterialShape.Shape.Clover8Leaf, MaterialShape.Shape.SoftBurst, MaterialShape.Shape.Flower, MaterialShape.Shape.Cookie4Sided, MaterialShape.Shape.Arch, MaterialShape.Shape.Circle]
    readonly property var sliderTargetValues: [0.75, 0.30, 0.85, 0.40, 0.65, 0.20]

    readonly property int activeShapeEnum: previewShapes[_currentShapeIdx]
    readonly property int effectiveDuration: MatusMotion.durationFastSpatial
    readonly property var effectiveCurve: MatusMotion.curveFastSpatial

    function triggerCycle() {
        root._currentShapeIdx = (root._currentShapeIdx + 1) % root.previewShapes.length
        root._demoToggleState = !root._demoToggleState
        root._demoButtonActive = !root._demoButtonActive
        root._sliderStepIdx = (root._sliderStepIdx + 1) % root.sliderTargetValues.length

        // Animate shape bounce
        leapAnim.stop()
        scaleAnim.duration = root.effectiveDuration
        scaleAnim.easing.bezierCurve = root.effectiveCurve
        rotAnim.duration = root.effectiveDuration
        rotAnim.easing.bezierCurve = root.effectiveCurve

        const overshoot = MatusConfig.animation.overshootEnabled ? (MatusConfig.animation.overshootStrength / 100.0) : 0.0
        scaleAnim.from = Math.max(0.70, 0.88 - 0.08 * overshoot)
        scaleAnim.to = 1.0
        rotAnim.from = overshoot > 0 ? (28 * overshoot) : 0
        rotAnim.to = 0
        leapAnim.start()

        // Animate slider glide
        sliderAnim.stop()
        sliderAnim.from = root._demoSliderValue
        sliderAnim.to = root.sliderTargetValues[root._sliderStepIdx]
        sliderAnim.duration = root.effectiveDuration
        sliderAnim.easing.bezierCurve = root.effectiveCurve
        sliderAnim.start()
    }

    implicitWidth: parent ? parent.width : 0
    implicitHeight: Math.round(236 * Theming.paddingMultiplier)
    radius: Math.round(18 * Theming.radiusMultiplier)
    color: root.wellColor
    Layout.fillWidth: true

    // Continuous animation cycle throttled to visible open window
    Timer {
        id: cycleTimer

        interval: 1300
        running: root.enabled && root.visible && Boolean(QsWindow.window?.isOpen ?? false)
        repeat: true
        triggeredOnStart: true
        onTriggered: root.triggerCycle()
    }

    // Shape spatial bounce animation
    ParallelAnimation {
        id: leapAnim

        NumberAnimation {
            id: scaleAnim

            target: root
            property: "_shapeScale"
            easing.type: Easing.BezierSpline
        }

        NumberAnimation {
            id: rotAnim

            target: root
            property: "_shapeRotation"
            easing.type: Easing.BezierSpline
        }
    }

    // Slider glide animation
    NumberAnimation {
        id: sliderAnim

        target: root
        property: "_demoSliderValue"
        easing.type: Easing.BezierSpline
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Math.round(14 * Theming.paddingMultiplier)

        // Taller Interactive Showcase Stage
        Rectangle {
            id: stageFrame

            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Math.round(14 * Theming.radiusMultiplier)
            color: Theming.withAlpha(Theming.surfaceContainerLowest, 0.60)

            // Clipped stage container
            ClippingRectangle {
                anchors.fill: parent
                anchors.margins: 2
                radius: Math.round(12 * Theming.radiusMultiplier)
                color: "transparent"

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: Math.round(14 * Theming.paddingMultiplier)
                    spacing: Math.round(20 * Theming.spacingMultiplier)

                    // Left Column: MaterialShape Morphing Centerpiece
                    Item {
                        Layout.preferredWidth: Math.round(130 * Theming.paddingMultiplier)
                        Layout.fillHeight: true

                        Rectangle {
                            anchors.centerIn: parent
                            width: Math.round(100 * Theming.paddingMultiplier)
                            height: width
                            radius: width / 2
                            color: Theming.withAlpha(root.accColor, 0.08)
                        }

                        MaterialShape {
                            id: morphShapeItem

                            anchors.centerIn: parent
                            implicitSize: Math.round(76 * Theming.paddingMultiplier)
                            shape: root.activeShapeEnum
                            color: root.effTone ? root.effTone.acc : Theming.primary
                            scale: root._shapeScale
                            rotation: root._shapeRotation
                        }

                        MatusText {
                            anchors.bottom: parent.bottom
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "Tap to morph"
                            size: Theming.fontSizeSmallest
                            weight: MatusText.Weight.Regular
                            color: root.textVariantColor
                            opacity: 0.60
                        }

                        TapHandler {
                            onTapped: {
                                cycleTimer.restart()
                                root.triggerCycle()
                            }
                        }
                    }

                    // Right Column: Interactive Animated M3 Suite
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: Math.round(12 * Theming.spacingMultiplier)

                        // 1. Interactive Button + Toggle Switch
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Math.round(10 * Theming.spacingMultiplier)

                            MatusButton {
                                text: "Button"
                                textAlignment: Text.AlignHCenter
                                size: MatusButton.Size.XS
                                active: root._demoButtonActive
                                tone: root.effTone
                                onClicked: {
                                    cycleTimer.restart()
                                    root.triggerCycle()
                                }
                            }

                            RowLayout {
                                spacing: Math.round(8 * Theming.spacingMultiplier)

                                MatusToggleSwitch {
                                    checked: root._demoToggleState
                                    tone: root.effTone
                                    onToggled: {
                                        cycleTimer.restart()
                                        root._demoToggleState = !root._demoToggleState
                                    }
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: Math.round(4 * Theming.spacingMultiplier)

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Math.round(8 * Theming.spacingMultiplier)

                                MatusSlider {
                                    Layout.fillWidth: true
                                    value: root._demoSliderValue
                                    from: 0.0
                                    to: 1.0
                                    variant: MatusSlider.Variant.M
                                    tone: root.effTone
                                    onMoved: {
                                        cycleTimer.restart()
                                        sliderAnim.stop()
                                        root._demoSliderValue = value
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
