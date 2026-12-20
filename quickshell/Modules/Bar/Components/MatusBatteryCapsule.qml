pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Bar

// Shared rounded-capsule battery gauge with detached terminal cap and an
// external charging bolt on the tip side. Used by PowerProfileToggle and
// IslandBattery.
Item {
    id: root

    // --- Public API ---
    property int percentage: MatusBatteryService.percentage
    property bool isCharging: MatusBatteryService.isCharging
    property bool showPercentage: true
    property int orientation: BarGeometry.Orientation.Horizontal
    property real bodyWidth: Math.round(30 * Theming.paddingMultiplier)
    property real bodyHeight: Math.round(18 * Theming.paddingMultiplier)
    property color fillColor: (root.percentage < 20 && !root.isCharging) ? Theming.error : Theming.primary
    property color fillOnColor: Qt.colorEqual(root.fillColor, Theming.error) ? Theming.errorOn : Theming.primaryOn
    property color trackColor: Theming.withAlpha(Theming.surfaceVariant, 0.75)
    property color trackOnColor: Theming.surfaceVariantOn
    property color capColor: Theming.withAlpha(Theming.surfaceVariantOn, 0.5)
    property color boltColor: root.fillColor

    // --- Layout & Geometry ---
    readonly property bool v: root.orientation === BarGeometry.Orientation.Vertical
    readonly property real clampedPct: Math.max(0, Math.min(100, root.percentage))
    readonly property real capGap: Math.round(2 * Theming.paddingMultiplier)
    readonly property real capThickness: Math.max(2, Math.round(2.5 * Theming.paddingMultiplier))
    readonly property real capLength: Math.round(root.bodyHeight * 0.4)
    readonly property real boltGap: Math.round(2 * Theming.paddingMultiplier)
    readonly property real boltSize: Math.round(13 * Theming.paddingMultiplier)
    readonly property real tipSpan: root.capGap + root.capThickness + (root.isCharging ? root.boltGap + root.boltSize : 0)
    readonly property real longAxis: root.bodyWidth + root.tipSpan
    readonly property real shortAxis: root.bodyHeight
    readonly property real bodyY: root.v ? root.tipSpan : 0
    readonly property real bodyRadius: Math.round(root.bodyHeight * 0.3)

    Layout.alignment: root.v ? Qt.AlignHCenter : Qt.AlignVCenter
    implicitWidth: root.v ? root.shortAxis : root.longAxis
    implicitHeight: root.v ? root.longAxis : root.shortAxis
    width: implicitWidth
    height: implicitHeight

    // Rounded capsule track with crisp edge-to-edge fill
    ClippingRectangle {
        id: capsuleBody

        x: 0
        y: root.bodyY
        width: root.v ? root.bodyHeight : root.bodyWidth
        height: root.v ? root.bodyWidth : root.bodyHeight
        radius: root.bodyRadius
        color: root.trackColor

        Rectangle {
            id: fillRect

            x: 0
            y: root.v ? parent.height - height : 0
            width: root.v ? parent.width : parent.width * (root.clampedPct / 100)
            height: root.v ? parent.height * (root.clampedPct / 100) : parent.height
            color: root.fillColor

            Behavior on width {
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }

            Behavior on height {
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }

            Behavior on color {
                MatusBarColorAnimation {}
            }
        }
    }

    // Detached terminal cap (always visible)
    Rectangle {
        id: terminalCap

        x: root.v ? Math.round((parent.width - width) / 2) : capsuleBody.width + root.capGap
        y: root.v ? root.bodyY - root.capGap - height : Math.round((parent.height - height) / 2)
        width: root.v ? root.capLength : root.capThickness
        height: root.v ? root.capThickness : root.capLength
        radius: Math.min(width, height) / 2
        color: root.capColor
    }

    // Charging bolt — sits outside on the tip side, clear of the cap
    MatusIcon {
        id: boltIcon

        visible: root.isCharging
        x: root.v ? Math.round((parent.width - width) / 2) : terminalCap.x + terminalCap.width + root.boltGap
        y: root.v ? terminalCap.y - root.boltGap - height : Math.round((parent.height - height) / 2)
        width: root.boltSize
        height: root.boltSize
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: "bolt"
        fill: 1
        font.pixelSize: root.boltSize
        color: root.boltColor

        Behavior on color {
            MatusBarColorAnimation {}
        }
    }

    // Centered percentage — dual-color clipped at the exact fill edge
    Item {
        id: percentageText

        visible: root.showPercentage
        anchors.centerIn: capsuleBody
        width: percentageLabel.implicitWidth
        height: percentageLabel.implicitHeight

        MatusText {
            id: percentageLabel

            anchors.fill: parent
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: root.percentage
            color: root.trackOnColor
            size: Theming.fontSizeSmaller
            weight: MatusText.Weight.DemiBold
            features: ({
                    "tnum": 1
                })

            Behavior on color {
                MatusBarColorAnimation {}
            }
        }

        Item {
            readonly property real filledW: Math.max(0, Math.min(percentageText.width, fillRect.width - (capsuleBody.width - percentageText.width) / 2))
            readonly property real filledH: Math.max(0, Math.min(percentageText.height, fillRect.height - (capsuleBody.height - percentageText.height) / 2))

            x: 0
            y: root.v ? percentageText.height - filledH : 0
            width: root.v ? parent.width : filledW
            height: root.v ? filledH : parent.height
            clip: true

            MatusText {
                y: root.v ? -(percentageText.height - parent.height) : 0
                width: percentageText.width
                height: percentageText.height
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: percentageLabel.text
                color: root.fillOnColor
                size: Theming.fontSizeSmaller
                weight: MatusText.Weight.DemiBold
                features: ({
                        "tnum": 1
                    })

                Behavior on color {
                    MatusBarColorAnimation {}
                }
            }
        }
    }
}
