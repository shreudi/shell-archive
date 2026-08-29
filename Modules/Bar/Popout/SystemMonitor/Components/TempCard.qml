import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Visual

Rectangle {
    id: card

    // --- Public API ---
    property bool isOpen: false
    property string label: ""
    property real value: 0
    property string iconName: "thermostat"
    property bool isWarning: false

    // --- Local State ---
    property real shapeScale: 0.8
    property real shapeRotation: -15
    property real textOpacity: 0.0
    property real textScale: 0.9
    property real labelOpacity: 0.0

    function resetEntrance() {
        shapeAnim.stop();
        textAnim.stop();
        labelAnim.stop();

        shapeScale = 0.8;
        shapeRotation = -15;
        textOpacity = 0.0;
        textScale = 0.9;
        labelOpacity = 0.0;
    }

    function startEntrance() {
        shapeAnim.start();
        textAnim.start();
        labelAnim.start();
    }

    color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)
    radius: Theming.radiusLg

    Behavior on color {
        ColorAnimation {
            duration: Theming.motionDurationFastEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastEffects
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: Theming.panelPadding
        spacing: Theming.spacingMd

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 0

            Text {
                text: Math.round(card.value) + "°"
                color: card.isWarning ? Theming.error : Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Math.round(30 * Theming.fontMultiplier)
                font.variableAxes: ({ "wght": 900, "wdth": 100 })
                opacity: card.textOpacity
                scale: card.textScale
                horizontalAlignment: Text.AlignRight
                Layout.alignment: Qt.AlignRight
            }

            Text {
                text: card.label
                color: Theming.withAlpha(card.isWarning ? Theming.error : Theming.surfaceOn, 0.7)
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmaller
                font.variableAxes: ({ "wght": 900, "wdth": 100 })
                opacity: card.labelOpacity
                horizontalAlignment: Text.AlignRight
                Layout.alignment: Qt.AlignRight
            }
        }

        Item {
            Layout.preferredWidth: Math.round(52 * Theming.paddingMultiplier)
            Layout.preferredHeight: Math.round(52 * Theming.paddingMultiplier)
            Layout.alignment: Qt.AlignVCenter

            Item {
                anchors.fill: parent
                scale: card.shapeScale
                rotation: card.shapeRotation

                MatusCircularProgress {
                    anchors.fill: parent
                    value: card.value / 100
                    revealActive: card.isOpen
                    size: Math.round(52 * Theming.paddingMultiplier)
                    thickness: Math.max(3, Math.round(4 * Theming.paddingMultiplier))
                    indicatorColor: card.isWarning ? Theming.error : Theming.primary
                    trackColor: Theming.withAlpha(Theming.surfaceOn, 0.75)
                    showStopIndicator: false
                    iconName: card.iconName
                    iconColor: card.isWarning ? Theming.error : Theming.primary
                }
            }
        }
    }

    SequentialAnimation {
        id: shapeAnim

        PauseAnimation { duration: Math.max(1, Math.round(80 * MatusConfig.animSpeedScale / 100)) }

        ParallelAnimation {
            NumberAnimation { target: card; property: "shapeScale"; to: 1.0; duration: Math.max(1, Math.round(1120 * MatusConfig.animSpeedScale / 100)); easing.type: Easing.BezierSpline; easing.bezierCurve: Theming.motionCurveFastSpatial }
            NumberAnimation { target: card; property: "shapeRotation"; to: 0; duration: Math.max(1, Math.round(1120 * MatusConfig.animSpeedScale / 100)); easing.type: Easing.BezierSpline; easing.bezierCurve: Theming.plainEasingStandardDecel }
        }
    }

    SequentialAnimation {
        id: textAnim

        PauseAnimation { duration: Math.max(1, Math.round(160 * MatusConfig.animSpeedScale / 100)) }

        ParallelAnimation {
            NumberAnimation { target: card; property: "textOpacity"; to: 1.0; duration: Theming.motionDurationSlowEffects; easing.type: Easing.BezierSpline; easing.bezierCurve: Theming.motionCurveSlowEffects }
            NumberAnimation { target: card; property: "textScale"; to: 1.0; duration: Theming.motionDurationFastSpatial; easing.type: Easing.BezierSpline; easing.bezierCurve: Theming.motionCurveFastSpatial }
        }
    }

    SequentialAnimation {
        id: labelAnim

        PauseAnimation { duration: Math.max(1, Math.round(200 * MatusConfig.animSpeedScale / 100)) }

        NumberAnimation { target: card; property: "labelOpacity"; to: 1.0; duration: Theming.motionDurationSlowEffects; easing.type: Easing.BezierSpline; easing.bezierCurve: Theming.motionCurveSlowEffects }
    }
}
