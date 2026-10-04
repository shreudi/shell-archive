pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual

// Health pill (expressive fill card): a primary pill spans the card with
// the battery health percentage — the label rides inside the fill and
// the battery state glyph sits at the right edge (bolt while charging).
// The fill grows from zero like a slider track reveal, gated until the
// popout has landed (delayed like the monitor rings); the label and glyph
// fade in behind it. The card surface itself stays static.
Rectangle {
    id: root

    // --- Public API ---
    property bool active: false

    // --- Local State ---
    readonly property string glyph: MatusBatteryService.isCharging ? "bolt" : "battery_android_full"
    // Slider-style reveal gate — fill grows from zero once active has held
    property bool revealed: false
    property real revealProgress: root.revealed ? 1.0 : 0.0

    onActiveChanged: {
        if (!root.active)
            root.revealed = false;
    }

    radius: Theming.radiusLg
    color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

    Behavior on revealProgress {
        MatusAnim {
            type: MatusAnim.DefaultSpatial
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: Theming.panelPadding
        spacing: Theming.spacingMd

        // Fill track — the pill fill width IS the health percentage
        Item {
            id: track

            Layout.fillWidth: true
            Layout.fillHeight: true

            Rectangle {
                id: fill

                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                width: parent.width * root.revealProgress * (MatusBatteryService.healthPercentage / 100)
                radius: height / 2
                color: Theming.primary

                MatusText {
                    id: fillText

                    anchors.left: parent.left
                    anchors.leftMargin: Theming.spacingMd
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(0, parent.width - Theming.spacingMd * 2)
                    text: "Health " + MatusBatteryService.healthPercentage + "%"
                    color: Theming.primaryOn
                    size: Theming.fontSizeNormal
                    weight: MatusText.Weight.DemiBold
                    elide: Text.ElideRight
                    opacity: 0.0
                }
            }
        }

        // Battery state glyph
        MatusIcon {
            id: glyphIcon

            text: root.glyph
            font.pixelSize: Theming.iconSizeMd
            color: Theming.outline
            opacity: 0.0
        }
    }

    // Reveal gate fires after the popout is visibly on screen (same 160ms
    // stagger as the monitor rings), so the growth plays against a settled card
    Timer {
        interval: MatusMotion.scaledMs(160)
        running: root.active
        onTriggered: root.revealed = true
    }

    RevealAnim {
        target: fillText
        trigger: root.active
        delayBase: 240
    }

    RevealAnim {
        target: glyphIcon
        trigger: root.active
        delayBase: 240
    }
}
