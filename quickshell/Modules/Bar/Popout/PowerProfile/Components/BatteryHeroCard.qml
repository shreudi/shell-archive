pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual

// Duotone battery hero card (expressive device card): a translucent accent
// wash on top and a live liquid wave band rising from the bottom — the
// battery percentage IS the fill level. Dark icon disc top-left, device
// model name, big percentage readout, status caption. No clipping nodes:
// the wave masks itself in-shader (no FBO, no flicker).
Rectangle {
    id: root

    // --- Public API ---
    property bool active: false

    // --- Battery State ---
    readonly property bool warning: MatusBatteryService.status === "Discharging" && MatusBatteryService.percentage < 20
    readonly property color container: root.warning ? Theming.errorContainer : MatusBatteryService.isFull ? Theming.tertiaryContainer : Theming.primaryContainer
    readonly property color containerOn: root.warning ? Theming.errorContainerOn : MatusBatteryService.isFull ? Theming.tertiaryContainerOn : Theming.primaryContainerOn
    readonly property bool showTime: MatusBatteryService.timeRemaining === "Charged" || (MatusBatteryService.timeRemaining !== "--" && MatusBatteryService.timeRemaining !== "")
    readonly property string caption: {
        if (MatusBatteryService.isFull)
            return "Fully charged";
        if (!root.showTime)
            return MatusBatteryService.status;
        return MatusBatteryService.status + " · " + MatusBatteryService.timeRemaining + (MatusBatteryService.isCharging ? " to full" : " left");
    }

    // --- Local State ---
    // Fill reveal — the liquid rises 0→level on open; no opacity on the card
    // root (group-opacity over the ShaderEffect child forces an offscreen
    // layer per frame → popout-wide flicker; SystemMonitor cards animate
    // inner items only)
    property real liquidReveal: 0

    // --- Public API ---
    function resetEntrance() {
        liquidRevealAnim.stop();
        root.liquidReveal = 0;
        discAnim.reset();
        nameAnim.reset();
        valueAnim.reset();
        captionAnim.reset();
    }

    function startEntrance() {
        liquidRevealAnim.restart();
        discAnim.start();
        nameAnim.start();
        valueAnim.start();
        captionAnim.start();
    }

    radius: Theming.radiusLg
    // Translucent accent wash — the lighter upper band of the duotone
    color: Theming.withAlpha(root.container, 0.45)

    Behavior on color {
        MatusColorAnim {
            type: MatusAnim.FastEffects
        }
    }

    // Liquid wave band — rises with the battery percentage
    LiquidBand {
        anchors.fill: parent
        fillLevel: (MatusBatteryService.percentage / 100) * root.liquidReveal
        waveColor: root.container
        cornerRadius: root.radius
        active: root.active

        Behavior on waveColor {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }
    }

    NumberAnimation {
        id: liquidRevealAnim

        target: root
        property: "liquidReveal"
        from: 0
        to: 1
        duration: MatusMotion.durationLong2
        easing.type: Easing.BezierSpline
        easing.bezierCurve: MatusMotion.curveStandard
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theming.panelPadding
        spacing: Theming.spacingSm

        // Device disc — inverted container circle
        Rectangle {
            id: iconDisc

            Layout.preferredWidth: Math.round(44 * Theming.paddingMultiplier)
            Layout.preferredHeight: Math.round(44 * Theming.paddingMultiplier)
            radius: height / 2
            color: root.containerOn

            MatusIcon {
                anchors.centerIn: parent
                text: "laptop"
                font.pixelSize: Theming.iconSizeLg
                color: root.container
            }

            PopAnim {
                id: discAnim

                target: iconDisc
                delayBase: 120
            }
        }

        MatusText {
            text: MatusBatteryService.modelName
            color: root.containerOn
            size: Theming.fontSizeNormal
            weight: MatusText.Weight.DemiBold
            elide: Text.ElideRight
            Layout.fillWidth: true

            PopAnim {
                id: nameAnim

                target: parent
                delayBase: 160
            }
        }

        // Big battery readout
        MatusText {
            text: MatusBatteryService.percentage + "%"
            color: root.containerOn
            size: Theming.fontSizeDisplay
            axes: ({
                    "wght": 900,
                    "wdth": 100
                })

            PopAnim {
                id: valueAnim

                target: parent
                delayBase: 200
            }
        }

        MatusText {
            text: root.caption
            color: Theming.withAlpha(root.containerOn, Theming.opacitySecondary)
            size: Theming.fontSizeSmall

            FadeAnim {
                id: captionAnim

                target: parent
                delayBase: 280
            }
        }
    }
}
