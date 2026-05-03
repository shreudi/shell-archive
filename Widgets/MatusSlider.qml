import QtQuick
import qs.Common
import qs.Widgets

Item {
    id: slider

    property int value: 50
    property int minimum: 0
    property int maximum: 100
    property int step: 1
    property string leftIcon: ""
    property string rightIcon: ""
    property string unit: "%"
    property bool showValue: true
    property bool isDragging: false
    property bool wheelEnabled: true
    property bool centerMinimum: false
    readonly property bool containsMouse: sliderMouseArea.containsMouse

    signal sliderValueChanged(int newValue)
    readonly property int _fillGap: sliderHandle.width / 2 + 1

    signal sliderDragFinished(int finalValue)

    height: 48

    function updateValueFromPosition(x) {
        let ratio = Math.max(0, Math.min(1, (x - sliderHandle.width / 2) / (sliderTrack.width - sliderHandle.width)))
        if (centerMinimum)
            ratio = Math.max(0, (ratio - 0.5) * 2)
        let rawValue = minimum + ratio * (maximum - minimum)
        let newValue = step > 1 ? Math.round(rawValue / step) * step : Math.round(rawValue)
        newValue = Math.max(minimum, Math.min(maximum, newValue))
        if (newValue !== value) {
            value = newValue
            sliderValueChanged(newValue)
        }
    }

    Row {
        anchors.centerIn: parent
        width: parent.width
        spacing: Theme.spacingM

        MatusIcon {
            iconName: slider.leftIcon
            iconSize: 20
            color: slider.enabled ? Theme.textPrimary : Theme.withAlpha(Theme.textPrimary, 0.38)
            anchors.verticalCenter: parent.verticalCenter
            visible: slider.leftIcon.length > 0
        }

        StyledRect {
            id: sliderTrack

            property int leftIconWidth: slider.leftIcon.length > 0 ? 20 : 0
            property int rightIconWidth: slider.rightIcon.length > 0 ? 20 : 0

            width: parent.width - (leftIconWidth + rightIconWidth + (slider.leftIcon.length > 0 ? Theme.spacingM : 0) + (slider.rightIcon.length > 0 ? Theme.spacingM : 0))
            height: 12
            radius: Theme.cornerRadius
            color: Theme.withAlpha(Theme.outline, 0.3)
            anchors.verticalCenter: parent.verticalCenter
            clip: false

            StyledRect {
                id: sliderFill
                height: parent.height
                radius: Theme.cornerRadius
                width: {
                    const range = slider.maximum - slider.minimum
                    const rawRatio = range === 0 ? 0 : (slider.value - slider.minimum) / range
                    const ratio = slider.centerMinimum ? (0.5 + rawRatio * 0.5) : rawRatio
                    const travel = sliderTrack.width - sliderHandle.width
                    const handleLeft = travel * ratio
                    const endPoint = handleLeft - slider._fillGap
                    return Math.max(0, Math.min(sliderTrack.width, endPoint))
                }
                color: slider.enabled ? Theme.primary : Theme.withAlpha(Theme.textPrimary, 0.12)
            }

            StyledRect {
                id: sliderHandle

                property bool active: sliderMouseArea.containsMouse || sliderMouseArea.pressed || slider.isDragging

                width: 4
                height: 20
                radius: Theme.cornerRadius
                x: {
                    const range = slider.maximum - slider.minimum
                    const rawRatio = range === 0 ? 0 : (slider.value - slider.minimum) / range
                    const ratio = slider.centerMinimum ? (0.5 + rawRatio * 0.5) : rawRatio
                    const travel = sliderTrack.width - width
                    return Math.max(0, Math.min(travel, travel * ratio))
                }
                anchors.verticalCenter: parent.verticalCenter
                color: slider.enabled ? Theme.primary : Theme.withAlpha(Theme.textPrimary, 0.12)

                StyledRect {
                    anchors.fill: parent
                    radius: Theme.cornerRadius
                    color: Theme.primaryOn
                    opacity: slider.enabled ? (sliderMouseArea.pressed ? 0.16 : (sliderMouseArea.containsMouse ? 0.08 : 0)) : 0
                    visible: opacity > 0
                }

                Rectangle {
                    id: ripple
                    anchors.centerIn: parent
                    width: 0
                    height: 0
                    radius: width / 2
                    color: Theme.primaryOn
                    opacity: 0

                    function start() {
                        opacity = 0.16
                        width = 0
                        height = 0
                        rippleAnimation.start()
                    }

                    SequentialAnimation {
                        id: rippleAnimation
                        MatusAnim {
                            target: ripple
                            properties: "width,height"
                            to: 28
                            duration: Theme.expressiveDurations.expressiveEffects
                            easing.bezierCurve: Theme.expressiveCurves.expressiveEffects
                        }
                        MatusAnim {
                            target: ripple
                            property: "opacity"
                            to: 0
                            duration: Theme.expressiveDurations.fast
                            easing.bezierCurve: Theme.expressiveCurves.standardDecel
                        }
                    }
                }

                TapHandler {
                    acceptedButtons: Qt.LeftButton
                    onPressedChanged: {
                        if (pressed && slider.enabled) {
                            ripple.start()
                        }
                    }
                }

                scale: active ? 1.05 : 1.0

                Behavior on scale {
                    MatusAnim {
                        duration: Theme.shortDuration
                        easing.bezierCurve: Theme.expressiveCurves.standard
                    }
                }
            }

            Item {
                id: sliderContainer
                anchors.fill: parent

                MouseArea {
                    id: sliderMouseArea

                    property bool isDragging: false

                    anchors.fill: parent
                    anchors.topMargin: -10
                    anchors.bottomMargin: -10
                    hoverEnabled: true
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    enabled: slider.enabled
                    preventStealing: true
                    acceptedButtons: Qt.LeftButton
                    onWheel: wheelEvent => {
                        if (!slider.wheelEnabled) {
                            wheelEvent.accepted = false
                            return
                        }
                        let wheelStep = slider.step > 1 ? slider.step : Math.max(1, (maximum - minimum) / 100)
                        let newValue = wheelEvent.angleDelta.y > 0 ? Math.min(maximum, value + wheelStep) : Math.max(minimum, value - wheelStep)
                        if (slider.step > 1)
                            newValue = Math.round(newValue / slider.step) * slider.step
                        newValue = Math.round(newValue)
                        if (newValue !== value) {
                            value = newValue
                            sliderValueChanged(newValue)
                        }
                        wheelEvent.accepted = true
                    }
                    onPressed: mouse => {
                        if (slider.enabled) {
                            slider.isDragging = true
                            sliderMouseArea.isDragging = true
                            updateValueFromPosition(mouse.x)
                        }
                    }
                    onReleased: {
                        if (slider.enabled) {
                            slider.isDragging = false
                            sliderMouseArea.isDragging = false
                            slider.sliderDragFinished(slider.value)
                        }
                    }
                    onPositionChanged: mouse => {
                        if (pressed && slider.isDragging && slider.enabled) {
                            updateValueFromPosition(mouse.x)
                        }
                    }
                    onClicked: mouse => {
                        if (slider.enabled && !slider.isDragging) {
                            updateValueFromPosition(mouse.x)
                        }
                    }
                }
            }

            StyledRect {
                id: valueTooltip

                property int tooltipValue: slider.value

                width: tooltipText.implicitWidth + Theme.spacingS * 2
                height: tooltipText.implicitHeight + Theme.spacingXS * 2
                radius: Theme.cornerRadius
                color: Theme.surfaceContainer
                border.color: Theme.outline
                border.width: 1
                anchors.bottom: parent.top
                anchors.bottomMargin: Theme.spacingM
                x: Math.max(0, Math.min(parent.width - width, sliderHandle.x + sliderHandle.width / 2 - width / 2))
                visible: ((sliderMouseArea.containsMouse && slider.showValue) || (slider.isDragging && slider.showValue))
                opacity: visible ? 1 : 0

                Text {
                    id: tooltipText
                    text: slider.value + slider.unit
                    font.pixelSize: Theme.fontSizeSmall
                    font.family: Theme.monoFontFamily
                    font.weight: Font.Medium
                    color: Theme.textPrimary
                    anchors.centerIn: parent
                }

                Behavior on opacity {
                    MatusAnim {
                        duration: Theme.shortDuration
                        easing.bezierCurve: Theme.expressiveCurves.standard
                    }
                }
            }
        }

        MatusIcon {
            iconName: slider.rightIcon
            iconSize: 20
            color: slider.enabled ? Theme.textPrimary : Theme.withAlpha(Theme.textPrimary, 0.38)
            anchors.verticalCenter: parent.verticalCenter
            visible: slider.rightIcon.length > 0
        }
    }
}
