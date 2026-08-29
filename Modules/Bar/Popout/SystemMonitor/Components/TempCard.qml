import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

Rectangle {
    id: card

    // --- Public API ---
    property bool isOpen: false
    property string label: ""
    property real value: 0
    property string iconName: "thermostat"
    property bool isWarning: false

    function resetEntrance() {
        textAnim.reset();
        labelAnim.reset();
    }

    function startEntrance() {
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
                id: valueText

                text: Math.round(card.value) + "°"
                color: card.isWarning ? Theming.error : Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Math.round(30 * Theming.fontMultiplier)
                font.variableAxes: ({
                        "wght": 900,
                        "wdth": 100
                    })
                opacity: 0.0
                scale: 0.9
                horizontalAlignment: Text.AlignRight
                Layout.alignment: Qt.AlignRight
            }

            Text {
                id: labelText

                text: card.label
                color: Theming.withAlpha(card.isWarning ? Theming.error : Theming.surfaceOn, 0.7)
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmaller
                font.variableAxes: ({
                        "wght": 900,
                        "wdth": 100
                    })
                opacity: 0.0
                horizontalAlignment: Text.AlignRight
                Layout.alignment: Qt.AlignRight
            }
        }

        // Metric ring — sweeps in from zero via its own reveal, delayed past
        // the popout's open so the panel is visibly on screen first
        Item {
            Layout.preferredWidth: Math.round(52 * Theming.paddingMultiplier)
            Layout.preferredHeight: Math.round(52 * Theming.paddingMultiplier)
            Layout.alignment: Qt.AlignVCenter

            MatusCircularProgress {
                anchors.fill: parent
                value: card.value / 100
                revealActive: card.isOpen
                revealDelay: 160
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

    PopAnim {
        id: textAnim

        target: valueText
        delayBase: 160
    }

    FadeAnim {
        id: labelAnim

        target: labelText
        delayBase: 200
    }
}
