import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Shapes

Rectangle {
    id: card

    // --- Public API ---
    property bool isOpen: false
    property string label: ""
    property string valueText: ""
    property real fillLevel: 0
    property string iconName: ""
    property int shapePreset: MaterialShape.Shape.Gem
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

    color: card.isWarning ? Theming.errorContainer : Theming.primaryContainer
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

        Item {
            Layout.preferredWidth: Math.round(52 * Theming.paddingMultiplier)
            Layout.preferredHeight: Math.round(52 * Theming.paddingMultiplier)
            Layout.alignment: Qt.AlignVCenter

            Item {
                anchors.fill: parent
                scale: card.shapeScale
                rotation: card.shapeRotation

                LiquidShape {
                    anchors.fill: parent
                    fillLevel: card.fillLevel
                    shape: card.shapePreset
                    iconName: card.iconName
                    accent: card.isWarning ? Theming.error : Theming.primary // The cookie color for icon
                    accentOn: card.isWarning ? Theming.errorOn : Theming.primaryOn
                    waveColor: card.isWarning ? Theming.error : Theming.primary
                    backdropColor: Theming.withAlpha(Theming.surfaceContainerLowest, 0.4)
                    active: card.isOpen
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 0

            Text {
                text: card.valueText
                color: card.isWarning ? Theming.errorContainerOn : Theming.primaryContainerOn
                font.family: Theming.fontFamily
                font.pixelSize: Math.round(30 * Theming.fontMultiplier)
                font.variableAxes: ({
                        "wght": 900,
                        "wdth": 100
                    })
                opacity: card.textOpacity
                scale: card.textScale
                horizontalAlignment: Text.AlignLeft
                Layout.alignment: Qt.AlignLeft
            }

            Text {
                text: card.label
                color: Theming.withAlpha(card.isWarning ? Theming.errorContainerOn : Theming.primaryContainerOn, 0.7)
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmaller
                font.variableAxes: ({
                        "wght": 900,
                        "wdth": 100
                    })
                opacity: card.labelOpacity
                horizontalAlignment: Text.AlignLeft
                Layout.alignment: Qt.AlignLeft
            }
        }
    }

    SequentialAnimation {
        id: shapeAnim

        PauseAnimation {
            duration: Math.max(1, Math.round(80 * MatusConfig.animSpeedScale / 100))
        }

        ParallelAnimation {
            NumberAnimation {
                target: card
                property: "shapeScale"
                to: 1.0
                duration: Math.max(1, Math.round(1120 * MatusConfig.animSpeedScale / 100))
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastSpatial
            }
            NumberAnimation {
                target: card
                property: "shapeRotation"
                to: 0
                duration: Math.max(1, Math.round(1120 * MatusConfig.animSpeedScale / 100))
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.plainEasingStandardDecel
            }
        }
    }

    SequentialAnimation {
        id: textAnim

        PauseAnimation {
            duration: Math.max(1, Math.round(160 * MatusConfig.animSpeedScale / 100))
        }

        ParallelAnimation {
            NumberAnimation {
                target: card
                property: "textOpacity"
                to: 1.0
                duration: Theming.motionDurationSlowEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveSlowEffects
            }
            NumberAnimation {
                target: card
                property: "textScale"
                to: 1.0
                duration: Theming.motionDurationFastSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastSpatial
            }
        }
    }

    SequentialAnimation {
        id: labelAnim

        PauseAnimation {
            duration: Math.max(1, Math.round(200 * MatusConfig.animSpeedScale / 100))
        }

        NumberAnimation {
            target: card
            property: "labelOpacity"
            to: 1.0
            duration: Theming.motionDurationSlowEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveSlowEffects
        }
    }
}
