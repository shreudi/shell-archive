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
// the wave masks itself in-shader (no FBO, no flicker). The card surface
// stays static — only inner elements reveal on open (SystemMonitor text
// entrance language: disc slides, readout pops, secondary text fades).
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
    // Liquid reveal — the wave rises 0→level on open (slider-style gate on
    // active). Inner items only: no opacity on the card root (group-opacity
    // over the ShaderEffect child forces an offscreen layer per frame →
    // popout-wide flicker)
    property real liquidReveal: root.active ? 1.0 : 0.0

    radius: Theming.radiusLg
    // Translucent accent wash — the lighter upper band of the duotone
    color: Theming.withAlpha(root.container, 0.45)

    Behavior on liquidReveal {
        MatusAnim {
            type: MatusAnim.DefaultSpatial
        }
    }

    Behavior on color {
        MatusColorAnim {
            type: MatusAnim.FastEffects
        }
    }

    // Liquid wave band — rises with the battery percentage, climbs from
    // zero on open (starts immediately — the hero leads, the health pill
    // follows a beat later)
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

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theming.panelPadding
        spacing: Theming.spacingSm

        // Device disc — inverted container circle, slides up on open
        Rectangle {
            id: iconDisc

            Layout.preferredWidth: Math.round(44 * Theming.paddingMultiplier)
            Layout.preferredHeight: Math.round(44 * Theming.paddingMultiplier)
            radius: height / 2
            color: root.containerOn
            opacity: 0.0

            transform: Translate {
                id: discSlide
            }

            MatusIcon {
                anchors.centerIn: parent
                text: "laptop"
                font.pixelSize: Theming.iconSizeLg
                color: root.container
            }
        }

        MatusText {
            id: modelText

            text: MatusBatteryService.modelName
            color: root.containerOn
            size: Theming.fontSizeNormal
            weight: MatusText.Weight.DemiBold
            elide: Text.ElideRight
            opacity: 0.0
            Layout.fillWidth: true
        }

        // Big battery readout — pops in like the monitor value texts
        MatusText {
            id: percentText

            text: MatusBatteryService.percentage + "%"
            color: root.containerOn
            size: Theming.fontSizeDisplay
            axes: ({
                    "wght": 900,
                    "wdth": 100
                })
            opacity: 0.0
            scale: 0.9
        }

        MatusText {
            id: captionText

            text: root.caption
            color: Theming.withAlpha(root.containerOn, Theming.opacitySecondary)
            size: Theming.fontSizeSmall
            opacity: 0.0
        }
    }

    RevealAnim {
        target: iconDisc
        trigger: root.active
        slide: discSlide
        vertical: true
        offset: Math.round(18 * Theming.paddingMultiplier)
        delayBase: 80
    }

    RevealAnim {
        target: modelText
        trigger: root.active
        delayBase: 160
    }

    RevealAnim {
        target: percentText
        trigger: root.active
        fromScale: 0.9
        delayBase: 160
    }

    RevealAnim {
        target: captionText
        trigger: root.active
        delayBase: 200
    }
}
