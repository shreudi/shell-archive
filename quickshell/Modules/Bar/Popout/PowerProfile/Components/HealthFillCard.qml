pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual

// Health pill (expressive fill card): a primary pill grows over a recessed
// unfilled track — the fill width IS the battery health percentage, and the
// "Health N% · Condition" label rides inside the fill. The fill grows from
// zero like a slider track reveal, gated halfway through the popout's open
// (same contentSpatialProgress gate as the CC slider rows) so the growth
// plays against the arriving card; the label fades in behind it.
Rectangle {
    id: root

    // --- Public API ---
    property bool active: false

    // --- Local State ---
    // No battery device (AC-powered desktop) — the fill reports the power
    // source instead of health, padded to 98% so the pill still reads as a fill
    readonly property bool onAc: !MatusBatteryService.isPresent
    readonly property bool healthSupported: MatusBatteryService.isPresent && MatusBatteryService.healthSupported
    readonly property string condition: !root.healthSupported ? "Good" : (MatusBatteryService.healthPercentage >= 80 ? "Good" : MatusBatteryService.healthPercentage >= 60 ? "Fair" : "Poor")
    readonly property real fillRatio: root.onAc ? 0.98 : (!root.healthSupported ? 0.98 : MatusBatteryService.healthPercentage / 100)
    // Slider-style reveal — active is gated halfway through the popout open
    // by the host (CC SliderRow pattern)
    property real revealProgress: root.active ? 1.0 : 0.0

    radius: Theming.radiusLg
    color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

    Behavior on revealProgress {
        MatusAnim {
            type: MatusAnim.DefaultSpatial
        }
    }

    // Fill track — recessed unfilled pill, the primary fill width IS the
    // health percentage
    Item {
        id: track

        anchors.fill: parent
        anchors.margins: Theming.panelPadding

        Rectangle {
            id: unfilled

            anchors.fill: parent
            radius: height / 2
            color: Theming.withAlpha(Theming.secondaryContainer, MatusConfig.appearance.layerTransparency)
        }

        Rectangle {
            id: fill

            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            width: parent.width * root.revealProgress * root.fillRatio
            radius: height / 2
            color: Theming.primary

            MatusText {
                id: fillText

                anchors.left: parent.left
                anchors.leftMargin: Theming.spacingMd
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(0, parent.width - Theming.spacingMd * 2)
                text: root.onAc ? "Running on AC Power" : (!root.healthSupported ? "Battery Health · Normal" : "Health " + MatusBatteryService.healthPercentage + "% · " + root.condition)
                color: Theming.primaryOn
                size: Theming.fontSizeNormal
                weight: MatusText.Weight.DemiBold
                elide: Text.ElideRight
                opacity: 0.0
            }
        }
    }

    RevealAnim {
        target: fillText
        trigger: root.active
        delayBase: 240
    }
}
