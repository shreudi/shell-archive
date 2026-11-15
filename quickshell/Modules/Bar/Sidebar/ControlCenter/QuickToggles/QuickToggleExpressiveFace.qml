pragma ComponentBehavior: Bound

import "ColorUtils.js" as ColorUtils
import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// Material 3 Expressive faces for the footprints the standard faces don't
// cover as well, merged from ii-p3drovfx's ExpressiveQuickToggleContent:
//   type   2x1   the status line goes thin -> heavy; endpoint types add a
//              masked Cookie12Sided level filling behind the content
//   chip   3+x1  the state lives in a status chip that grows with its label
//   spine  1x3+  the name runs up the tile in slanted condensed type
//   poster 2x3+  the name (or the reading) set as a poster, re-dealt on toggle
// The icon is a PowerSpot (click = toggle); tiles with a dialog show a thin
// ring with an arrow_outward glyph that opens it.
Item {
    id: root

    // --- Public API ---
    required property var tile

    // --- Endpoint hero readout (from the tile; the delegate computes it) ---
    readonly property bool isOn: tile.toggled
    readonly property string activeVariant: tile ? tile.expressiveVariant : ""
    readonly property string heroValue: tile.heroValue
    readonly property string heroUnit: tile.heroUnit
    readonly property real heroLevel: tile.heroLevel
    readonly property bool hasHero: heroValue !== ""

    // --- Static axes. Only `type` interpolates, and only through blend() ---
    readonly property var axesCaption: ({
            "wght": 700,
            "wdth": 100,
            "ROND": 100
        })
    readonly property var axesWide: ({
            "wght": 640,
            "wdth": 122,
            "ROND": 100
        })
    readonly property var axesPoster: ({
            "wght": 820,
            "wdth": 28,
            "ROND": 40
        })
    readonly property var axesDigitsBold: ({
            "wght": 760,
            "wdth": 40,
            "ROND": 100
        })
    readonly property var axesSpine: ({
            "wght": 680,
            "wdth": 62,
            "ROND": 0,
            "slnt": -10
        })

    // --- Signals ---
    signal mainToggled
    signal altActivated

    // --- Functions ---
    function s(value) {
        return Math.round(tile.scaled(value))
    }

    function blend(low, high, progress) {
        return Math.round(low + (high - low) * progress)
    }

    opacity: tile.available || tile.editMode ? 1 : 0.45

    Component.onCompleted: MatusLogger.error("QTExp", "constructed variant=" + root.activeVariant + " direct=" + (tile ? tile.expressiveVariant : "null-tile") + " size=" + width + "x" + height + " hero=" + root.heroValue + " name=" + root.tile.name)

    // A new face arrives with a short fade instead of popping in.
    Loader {
        id: faceLoader

        anchors.fill: parent
        sourceComponent: {
            switch (root.activeVariant) {
            case "type":
                return typeFace
            case "chip":
                return chipFace
            case "spine":
                return spineFace
            case "poster":
                return posterFace
            default:
                return null
            }
        }

        onLoaded: {
            MatusLogger.error("QTExp", "face built: " + (item ? item.toString() : "NULL") + " size=" + (item ? item.width + "x" + item.height : "-") + " opacity=" + opacity + " children=" + (item ? item.children.length : -1))
            faceFade.restart()
        }
    }

    MatusAnim {
        id: faceFade

        type: MatusAnim.FastEffects
        target: faceLoader
        property: "opacity"
        from: 0
        to: 1
    }

    // --- Faces ---

    // 2x1: type carries the state.
    Component {
        id: typeFace

        Item {
            id: typeItem

            readonly property real pad: root.s(16)
            readonly property color ink: root.isOn ? Theming.primaryContainerOn : Theming.surfaceOn
            readonly property bool hasLevel: root.heroLevel >= 0
            readonly property real level: Math.max(0, Math.min(1, root.heroLevel))

            property real boldness: root.isOn ? 1 : 0

            x: 0
            y: 0
            width: parent.width
            height: parent.height

            Behavior on boldness {
                MatusAnim {
                    type: MatusAnim.DefaultEffects
                }
            }

            // Progress: a scalloped shape far bigger than the tile, cut by the tile's
            // outline, whose right edge stands at the level. It turns a quarter over
            // the whole range, so the scallops along the edge move with the value.
            Rectangle {
                id: typeMask

                anchors.fill: parent
                radius: root.tile.radius
                visible: false
                layer.enabled: true
            }

            // A full level is the whole tile anyway: the shape fades out instead of
            // drawing an edge that no longer marks anything.
            Item {
                anchors.fill: parent
                opacity: typeItem.level >= 0.995 ? 0 : 1
                visible: typeItem.hasLevel && opacity > 0
                layer.enabled: visible
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: typeMask
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1
                }

                MaterialShape {
                    readonly property real size: Math.round(Math.max(typeItem.width * 1.25, typeItem.height * 4))

                    property real shownLevel: typeItem.level

                    width: size
                    height: size
                    x: typeItem.width * shownLevel - size
                    y: (typeItem.height - size) / 2
                    rotation: shownLevel * 90
                    shapeString: "Cookie12Sided"
                    color: ColorUtils.transparentize(typeItem.ink, root.isOn ? 0.84 : 0.9)

                    Behavior on shownLevel {
                        MatusAnim {
                            type: MatusAnim.DefaultSpatial
                        }
                    }

                    Behavior on color {
                        MatusColorAnim {
                            type: MatusAnim.FastEffects
                        }
                    }
                }
            }

            PowerSpot {
                anchors.centerIn: typeIcon
                ink: typeItem.ink
            }

            MatusIcon {
                id: typeIcon

                x: typeItem.pad
                anchors.verticalCenter: parent.verticalCenter
                text: root.tile.buttonIcon
                font.pixelSize: root.s(24)
                fill: root.isOn ? 1 : 0
                color: typeItem.ink

                Behavior on fill {
                    NumberAnimation {
                        duration: MatusMotion.durationDefaultEffects
                    }
                }
            }

            Column {
                x: typeIcon.x + typeIcon.width + root.s(12)
                width: typeItem.width - x - typeItem.pad
                anchors.verticalCenter: parent.verticalCenter
                spacing: -root.s(2)

                MatusText {
                    width: parent.width
                    text: root.tile.name.toUpperCase()
                    elide: Text.ElideRight
                    size: root.s(Theming.fontSizeSmallest)
                    font.letterSpacing: 0.8
                    axes: root.axesCaption
                    color: typeItem.ink
                    opacity: 0.72
                }

                MatusText {
                    width: parent.width
                    text: root.hasHero ? root.heroValue + root.heroUnit : root.tile.statusText
                    elide: Text.ElideRight
                    size: root.s(Theming.fontSizeLarger)
                    axes: {
                        "wght": root.blend(300, 780, typeItem.boldness),
                        "wdth": root.blend(62, 100, typeItem.boldness),
                        "ROND": 100
                    }
                    color: typeItem.ink
                }
            }
        }
    }

    // 3+x1: the state lives in a status chip that grows with its label.
    Component {
        id: chipFace

        Item {
            id: chipItem

            readonly property real pad: root.s(8)

            x: 0
            y: 0
            width: parent.width
            height: parent.height

            Rectangle {
                id: chipBadge

                x: chipItem.pad
                width: chipItem.height - chipItem.pad * 2
                height: width
                anchors.verticalCenter: parent.verticalCenter
                radius: Theming.radius
                color: Theming.secondaryContainer

                PowerSpot {
                    anchors.fill: parent
                    ink: Theming.secondaryContainerOn
                }

                MatusIcon {
                    anchors.centerIn: parent
                    text: root.tile.buttonIcon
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
                    text: root.tile.name
                    elide: Text.ElideRight
                    size: root.s(Theming.fontSizeNormal)
                    axes: root.axesWide
                    color: Theming.surfaceOn
                }

                MatusText {
                    width: parent.width
                    visible: text !== "" && root.hasHero
                    text: root.tile.statusText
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

                readonly property string label: root.hasHero ? root.heroValue + root.heroUnit : (root.isOn ? (root.tile.statusText || "On") : "Off")
                readonly property real checkSpace: root.isOn ? root.s(16) + root.s(4) : 0

                width: Math.round(Math.min(chipMetrics.advanceWidth + checkSpace + root.s(24), chipItem.width * 0.5))
                height: root.s(32)
                x: chipItem.width - width - root.s(12)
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
    }

    // 1x3+: the name runs up the tile in slanted condensed type.
    Component {
        id: spineFace

        Item {
            id: spine

            readonly property real pad: root.s(10)
            readonly property real run: height - badge.y - badge.height - pad * 2
            readonly property var words: root.tile.name.split(/\s+/).filter(word => word.length > 0)
            readonly property int split: Math.ceil(words.length / 2)
            readonly property string lineA: words.length > 1 ? words.slice(0, split).join(" ") : root.tile.name
            readonly property string lineB: words.length > 1 ? words.slice(split).join(" ") : ""
            readonly property int lines: lineB === "" ? 1 : 2
            readonly property real across: width - pad * 2

            x: 0
            y: 0
            width: parent.width
            height: parent.height

            Rectangle {
                id: badge

                width: spine.width - spine.pad * 2
                height: width
                x: spine.pad
                y: spine.pad
                radius: width / 2
                color: root.isOn ? Theming.tertiary : Theming.surfaceContainerHigh

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }

                PowerSpot {
                    anchors.fill: parent
                    ink: root.isOn ? Theming.tertiaryOn : Theming.surfaceVariantOn
                }

                MatusIcon {
                    anchors.centerIn: parent
                    text: root.tile.buttonIcon
                    font.pixelSize: root.s(26)
                    fill: root.isOn ? 1 : 0
                    color: root.isOn ? Theming.tertiaryOn : Theming.surfaceVariantOn

                    Behavior on fill {
                        NumberAnimation {
                            duration: MatusMotion.durationDefaultEffects
                        }
                    }
                }
            }

            TextMetrics {
                id: spineMetricsA

                font.family: Theming.fontFamily
                font.pixelSize: 100
                font.variableAxes: root.axesSpine
                text: spine.lineA
            }

            TextMetrics {
                id: spineMetricsB

                font.family: Theming.fontFamily
                font.pixelSize: 100
                font.variableAxes: root.axesSpine
                text: spine.lineB
            }

            // Read bottom to top, sized so the longer line spans the free run.
            // Two rotated lines when the name has two words or more, so a long name
            // grows instead of shrinking to fit one line along a short run.
            MatusText {
                readonly property real longest: Math.max(spineMetricsA.advanceWidth, spine.lines > 1 ? spineMetricsB.advanceWidth : 0) / 100

                width: spine.run
                rotation: -90
                transformOrigin: Item.Center
                x: (spine.width - width) / 2
                y: badge.y + badge.height + spine.pad + (spine.run - height) / 2
                text: spine.lines > 1 ? spine.lineA + "\n" + spine.lineB : spine.lineA
                clip: true
                lineHeight: 0.86
                horizontalAlignment: Text.AlignLeft
                verticalAlignment: Text.AlignVCenter
                size: longest > 0 ? Math.max(10, Math.floor(Math.min(spine.run / longest, spine.across * 0.8 / (spine.lines * 0.86)))) : 10
                axes: root.axesSpine
                color: root.isOn ? Theming.tertiaryContainerOn : ColorUtils.transparentize(Theming.surfaceOn, 0.35)

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }
        }
    }

    // 2x3+: the name (or the reading) set as a poster, re-dealt on toggle.
    Component {
        id: posterFace

        Item {
            id: poster

            readonly property real pad: root.s(16)
            readonly property color ink: root.isOn ? Theming.primaryOn : Theming.surfaceOn
            readonly property var lines: root.hasHero ? [root.heroValue] : root.tile.name.toUpperCase().split(/\s+/).filter(word => word.length > 0).slice(0, 3)
            readonly property real stageTop: posterIcon.y + posterIcon.height + root.s(8)
            readonly property real stageHeight: posterFooter.y - stageTop - root.s(6)

            x: 0
            y: 0
            width: parent.width
            height: parent.height

            PowerSpot {
                anchors.centerIn: posterIcon
                size: root.s(38)
                ink: poster.ink
            }

            MatusIcon {
                id: posterIcon

                x: poster.pad
                y: poster.pad
                text: root.tile.buttonIcon
                font.pixelSize: root.s(22)
                fill: root.isOn ? 1 : 0
                color: poster.ink

                Behavior on fill {
                    NumberAnimation {
                        duration: MatusMotion.durationDefaultEffects
                    }
                }
            }

            DialogArrow {
                x: poster.width - width - poster.pad + root.s(4)
                y: poster.pad - root.s(4)
                contentColor: poster.ink
            }

            Column {
                x: poster.pad
                y: poster.stageTop
                width: poster.width - poster.pad * 2

                Repeater {
                    model: poster.lines

                    delegate: Item {
                        id: line

                        required property string modelData
                        required property int index

                        property real deal: 0

                        width: parent.width
                        height: Math.floor(poster.stageHeight / poster.lines.length)
                        clip: true

                        // On every toggle the lines re-deal from below, one after another.
                        Connections {
                            function onIsOnChanged() {
                                line.dealIn.restart()
                            }

                            target: root
                        }

                        SequentialAnimation {
                            id: dealIn

                            PropertyAction {
                                target: line
                                property: "deal"
                                value: 1
                            }

                            PauseAnimation {
                                duration: MatusMotion.scaledMs(60) * line.index
                            }

                            MatusAnim {
                                type: MatusAnim.DefaultSpatial
                                target: line
                                property: "deal"
                                to: 0
                            }
                        }

                        TextMetrics {
                            id: lineMetrics

                            font.family: Theming.fontFamily
                            font.pixelSize: 100
                            font.variableAxes: root.hasHero ? root.axesDigitsBold : root.axesPoster
                            text: line.modelData
                        }

                        MatusText {
                            readonly property real inkW: lineMetrics.tightBoundingRect.width / 100
                            readonly property real inkH: lineMetrics.tightBoundingRect.height / 100

                            x: -lineMetrics.tightBoundingRect.x / 100 * font.pixelSize
                            anchors.baseline: parent.bottom
                            transform: Translate {
                                y: line.deal * line.height * 0.6
                            }

                            opacity: 1 - line.deal * 0.8
                            text: line.modelData
                            size: inkW > 0 && inkH > 0 ? Math.max(10, Math.floor(Math.min(line.width / inkW, (line.height - root.s(4)) / inkH))) : 10
                            axes: root.hasHero ? root.axesDigitsBold : root.axesPoster
                            color: poster.ink

                            Behavior on color {
                                MatusColorAnim {
                                    type: MatusAnim.FastEffects
                                }
                            }
                        }
                    }
                }
            }

            Column {
                id: posterFooter

                x: poster.pad
                width: poster.width - poster.pad * 2
                anchors.bottom: parent.bottom
                anchors.bottomMargin: poster.pad

                MatusText {
                    width: parent.width
                    visible: root.hasHero
                    text: root.tile.name + (root.heroUnit !== "" ? " (" + root.heroUnit + ")" : "")
                    elide: Text.ElideRight
                    size: root.s(Theming.fontSizeNormal)
                    axes: root.axesWide
                    color: poster.ink
                }

                MatusText {
                    width: parent.width
                    visible: text !== ""
                    text: root.tile.statusText
                    elide: Text.ElideRight
                    size: root.s(Theming.fontSizeSmaller)
                    color: poster.ink
                    opacity: 0.72
                }
            }
        }
    }

    // --- Shared parts ---

    // Hover target on the icon that switches the toggle without opening the dialog.
    component PowerSpot: Item {
        id: spot

        property real size: root.s(40)
        property color ink: Theming.surfaceOn

        readonly property bool hovered: spotHover.hovered && !root.tile.editMode

        width: size
        height: size

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: ColorUtils.transparentize(spot.ink, spotArea.pressed ? 0.7 : 0.82)
            opacity: spot.hovered ? 1 : 0

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        HoverHandler {
            id: spotHover

            enabled: !root.tile.editMode
            cursorShape: Qt.PointingHandCursor
        }

        MouseArea {
            id: spotArea

            anchors.fill: parent
            enabled: !root.tile.editMode && root.tile.available
            cursorShape: Qt.PointingHandCursor
            onClicked: root.mainToggled()
        }
    }

    // Thin ring with an arrow that opens the tile's dialog.
    component DialogArrow: Item {
        id: arrow

        property color contentColor: Theming.surfaceOn

        readonly property bool hovered: arrowHover.hovered && !root.tile.editMode

        width: root.s(30)
        height: width
        visible: root.tile.hasMenu
        enabled: !root.tile.editMode

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: ColorUtils.transparentize(arrow.contentColor, 0.88)
            opacity: arrow.hovered ? 1 : 0

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: "transparent"
            border.width: 1
            border.color: ColorUtils.transparentize(arrow.contentColor, 0.45)
        }

        MatusIcon {
            anchors.centerIn: parent
            text: "arrow_outward"
            font.pixelSize: root.s(16)
            color: arrow.contentColor
        }

        HoverHandler {
            id: arrowHover

            enabled: !root.tile.editMode
            cursorShape: Qt.PointingHandCursor
        }

        MouseArea {
            anchors.fill: parent
            enabled: !root.tile.editMode
            cursorShape: Qt.PointingHandCursor
            onClicked: root.altActivated()
        }
    }
}
