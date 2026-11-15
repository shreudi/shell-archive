pragma ComponentBehavior: Bound

import "../QuickToggleResize.js" as Resize
import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

// Chip face (3+x1): wide banner where state lives in an animated status chip
// that expands with its text content and checkmark indicator.
Item {
    id: root

    // --- Public API ---
    required property var tileState

    property real baseCellHeight: 56
    property bool editMode: false

    readonly property bool isOn: Boolean(tileState.toggled)
    readonly property string heroValue: tileState.heroValue || ""
    readonly property string heroUnit: tileState.heroUnit || ""
    readonly property bool hasHero: heroValue !== ""

    readonly property real pad: root.scaled(8)

    // --- Static Axes ---
    readonly property var axesWide: ({
            "wght": 640,
            "wdth": 122,
            "ROND": 100
        })

    // --- Signals ---
    signal mainToggled
    signal altActivated

    // --- Functions ---
    function scaled(value) {
        return Resize.scaleForCell(value, root.baseCellHeight)
    }

    Rectangle {
        id: chipBadge

        x: root.pad
        width: root.height - root.pad * 2
        height: width
        anchors.verticalCenter: parent.verticalCenter
        radius: Theming.radius
        color: Theming.secondaryContainer

        PowerSpot {
            anchors.fill: parent
            size: parent.width
            ink: Theming.secondaryContainerOn
            editMode: root.editMode
            available: root.tileState.available !== false
            onClicked: root.mainToggled()
        }

        MatusIcon {
            anchors.centerIn: parent
            text: root.tileState.icon
            font.pixelSize: Math.round(root.scaled(22) * Theming.fontMultiplier)
            fill: root.isOn ? 1 : 0
            color: Theming.secondaryContainerOn

            Behavior on fill {
                NumberAnimation {
                    duration: MatusMotion.durationDefaultEffects
                }
            }
        }
    }

    Column {
        x: chipBadge.x + chipBadge.width + root.scaled(12)
        width: chip.x - x - root.scaled(10)
        anchors.verticalCenter: parent.verticalCenter

        MatusText {
            width: parent.width
            text: root.tileState.name
            elide: Text.ElideRight
            size: Math.round(root.scaled(14) * Theming.fontMultiplier)
            axes: root.axesWide
            color: Theming.surfaceOn
        }

        MatusText {
            width: parent.width
            visible: text !== "" && root.hasHero
            text: root.tileState.statusText || ""
            elide: Text.ElideRight
            size: Math.round(root.scaled(12) * Theming.fontMultiplier)
            color: Theming.surfaceVariantOn
        }
    }

    TextMetrics {
        id: chipMetrics

        font.family: Theming.fontFamily
        font.pixelSize: Math.round(root.scaled(11) * Theming.fontMultiplier)
        font.weight: Font.DemiBold
        text: chip.label
    }

    Rectangle {
        id: chip

        readonly property string label: root.hasHero ? (root.heroValue + root.heroUnit) : (root.isOn ? (root.tileState.statusText || "On") : "Off")
        readonly property real checkSpace: root.isOn ? root.scaled(16) + root.scaled(4) : 0

        width: Math.round(Math.min(chipMetrics.advanceWidth + checkSpace + root.scaled(24), root.width * 0.5))
        height: root.scaled(32)
        x: root.width - width - root.scaled(12)
        anchors.verticalCenter: parent.verticalCenter
        radius: height / 2
        color: root.isOn ? Theming.primary : Theming.surfaceContainerHigh

        Behavior on width {
            MatusAnim {
                type: MatusAnim.FastSpatial
            }
        }

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        MatusIcon {
            x: root.scaled(12)
            anchors.verticalCenter: parent.verticalCenter
            text: "check"
            font.pixelSize: Math.round(root.scaled(16) * Theming.fontMultiplier)
            color: Theming.primaryOn
            opacity: root.isOn ? 1 : 0

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        MatusText {
            x: root.scaled(12) + chip.checkSpace
            width: chip.width - x - root.scaled(12)
            anchors.verticalCenter: parent.verticalCenter
            text: chip.label
            elide: Text.ElideRight
            size: Math.round(root.scaled(11) * Theming.fontMultiplier)
            weight: MatusText.Weight.DemiBold
            color: root.isOn ? Theming.primaryOn : Theming.surfaceVariantOn
        }
    }
}
