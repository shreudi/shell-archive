pragma ComponentBehavior: Bound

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

    readonly property real pad: root.s(8)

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
    function s(value) {
        const reference = 56
        const factor = root.baseCellHeight > 0 ? Math.max(1, Math.pow(root.baseCellHeight / reference, 0.65)) : 1
        return Math.round(value * factor)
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
            font.pixelSize: root.s(22)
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
        x: chipBadge.x + chipBadge.width + root.s(12)
        width: chip.x - x - root.s(10)
        anchors.verticalCenter: parent.verticalCenter

        MatusText {
            width: parent.width
            text: root.tileState.name
            elide: Text.ElideRight
            size: root.s(Theming.fontSizeNormal)
            axes: root.axesWide
            color: Theming.surfaceOn
        }

        MatusText {
            width: parent.width
            visible: text !== "" && root.hasHero
            text: root.tileState.statusText || ""
            elide: Text.ElideRight
            size: root.s(Theming.fontSizeSmaller)
            color: Theming.surfaceVariantOn
        }
    }

    TextMetrics {
        id: chipMetrics

        font.family: Theming.fontFamily
        font.pixelSize: root.s(Theming.fontSizeSmallie)
        font.weight: Font.DemiBold
        text: chip.label
    }

    Rectangle {
        id: chip

        readonly property string label: root.hasHero ? (root.heroValue + root.heroUnit) : (root.isOn ? (root.tileState.statusText || "On") : "Off")
        readonly property real checkSpace: root.isOn ? root.s(16) + root.s(4) : 0

        width: Math.round(Math.min(chipMetrics.advanceWidth + checkSpace + root.s(24), root.width * 0.5))
        height: root.s(32)
        x: root.width - width - root.s(12)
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
            x: root.s(12)
            anchors.verticalCenter: parent.verticalCenter
            text: "check"
            font.pixelSize: root.s(16)
            color: Theming.primaryOn
            opacity: root.isOn ? 1 : 0

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        MatusText {
            x: root.s(12) + chip.checkSpace
            width: chip.width - x - root.s(12)
            anchors.verticalCenter: parent.verticalCenter
            text: chip.label
            elide: Text.ElideRight
            size: root.s(Theming.fontSizeSmallie)
            weight: MatusText.Weight.DemiBold
            color: root.isOn ? Theming.primaryOn : Theming.surfaceVariantOn
        }
    }
}
