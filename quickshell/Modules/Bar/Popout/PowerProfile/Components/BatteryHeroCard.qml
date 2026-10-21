pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Components.Visual

// Duotone battery hero card (expressive device card): a translucent accent
// wash on top and a live liquid wave band rising from the bottom — the
// battery percentage IS the fill level. Dark icon disc top-left, device
// model name, big percentage readout, status caption. No clipping nodes:
// the wave masks itself in-shader (no FBO, no flicker). The card surface
// stays static — only inner elements reveal on open (SystemMonitor text
// entrance language: charge shape slides, readout pops, secondary text
// fades). The charge glyph tracks the live battery level (bolt while
// charging, battery_android_N buckets otherwise). The shape morphs via
// M3Shapes' built-in 350ms morph — from a resting circle on reveal, then
// live across states: Sunny while charging, Boom on low battery, SoftBurst
// when normal.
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
        if (!MatusBatteryService.isPresent)
            return "Running on AC Power";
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
    // Morph gate — hold the resting circle until the reveal has landed, then
    // morph into the status shape so the change is actually readable
    property bool morphed: false

    // --- Functions ---
    function chargeGlyph(pct) {
        if (!MatusBatteryService.isPresent)
            return "cable";
        if (MatusBatteryService.isCharging)
            return "bolt";
        if (MatusBatteryService.isFull)
            return "battery_android_full";
        return "battery_android_" + Math.max(0, Math.min(6, Math.floor(pct * 7 / 100)));
    }

    onActiveChanged: {
        if (!root.active)
            root.morphed = false;
    }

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

        // Charge badge — display-only icon button (UserSection pattern):
        // rests as a Circle, then a beat after the reveal the morphed edge
        // flips active — firing the leap spin and morphing into the status
        // shape; later status flips (plug in, drop low) morph it in place
        MatusIconButton {
            id: chargeBadge

            buttonSize: Math.round(44 * Theming.paddingMultiplier)
            iconName: root.chargeGlyph(MatusBatteryService.percentage)
            iconSize: Theming.iconSizeLg
            clickable: false
            active: root.morphed
            restShape: MaterialShape.Shape.Circle
            morphShape: root.warning ? MaterialShape.Shape.Boom : MatusBatteryService.isCharging ? MaterialShape.Shape.SoftBurst : MaterialShape.Shape.Cookie7Sided
            bgColor: root.containerOn
            iconColor: root.container
            opacity: 0.0

            transform: Translate {
                id: shapeSlide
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

        MatusText {
            id: percentText

            text: MatusBatteryService.isPresent ? (MatusBatteryService.percentage + "%") : "AC"
            color: root.containerOn
            size: Math.round(36 * Theming.fontMultiplier)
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
            weight: MatusText.Weight.Medium
            opacity: 0.0
        }
    }

    RevealAnim {
        target: chargeBadge
        trigger: root.active
        slide: shapeSlide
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

    // Leap/morph fires a beat into the reveal, same cadence as the
    // UserSection button reveal timers
    Timer {
        interval: MatusMotion.scaledMs(260)
        running: root.active
        onTriggered: root.morphed = true
    }
}
