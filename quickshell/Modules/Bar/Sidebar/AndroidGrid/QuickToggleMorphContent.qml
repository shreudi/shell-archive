pragma ComponentBehavior: Bound

import "ColorUtils.js" as ColorUtils
import "QuickToggleResize.js" as Resize
import QtQuick
import qs.Core
import qs.Components.Visual

// One icon surface and one label pair survive all generic grid sizes (ii-p3drovfx
// QuickToggleMorphContent, non-expressive subset). Geometry is driven by the live
// morph progresses, so resizing a tile continuously reflows its content.
Item {
    id: root

    // --- Public API ---
    required property var tile
    required property var button

    readonly property real wide: tile.morphWideProgress
    readonly property real tall: tile.morphTallProgress
    readonly property real pad: tile.scaled(12)
    readonly property real diameter: Resize.mix(tile.baseCellHeight - tile.scaled(12), tile.scaled(Resize.mix(54, 44, wide)), tall)
    readonly property real iconX: Resize.mix(Resize.mix((width - diameter) / 2, tile.scaled(6), wide), tile.scaled(12), tall)
    readonly property real iconY: Resize.mix((height - diameter) / 2, tile.scaled(12), tall)
    readonly property real labelX: Resize.mix(iconX + diameter + tile.scaled(10), Resize.mix(tile.scaled(8), tile.scaled(12), wide), tall)
    readonly property real labelWidth: Math.max(0, width - labelX - pad)
    readonly property real labelY: Resize.mix((height - labels.height) / 2, height - labels.height - tile.scaled(12), tall)

    // Icon circle: invisible on plain 1x1 tiles (glyph floats on the tile fill),
    // fades in on tall tiles where the state needs a home inside the tile.
    readonly property real circleReveal: Resize.mix(tile.toggled && tile.hasMenu ? wide : 0, 1, tall)

    // --- Shared icon surface ---
    // Transparent container sized/positioned by the morph math; the circle fill
    // and the glyph are siblings so the glyph stays visible on plain 1x1 tiles
    // where the circle is fully faded out (upstream structure).
    Item {
        id: iconButton

        x: root.iconX
        y: root.iconY
        width: root.diameter
        height: width

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            enabled: !tile.editMode && !tile.isOneByOne && tile.hasMenu
            onClicked: tile.iconClicked()
        }

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: tile.toggled ? Theming.primary : Theming.surfaceContainerHigh
            opacity: root.circleReveal
            visible: opacity > 0.001

            Behavior on opacity {
                NumberAnimation {
                    duration: MatusMotion.durationDefaultEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveDefaultEffects
                }
            }
        }

        QuickToggleMorphLayer {
            anchors.fill: parent
            directionX: tile.resizeDirectionX
            directionY: tile.resizeDirectionY
            travel: tile.scaled(8)

            MatusIcon {
                anchors.centerIn: parent
                text: tile.buttonIcon
                fill: tile.toggled ? 1 : 0
                color: tile.colIcon

                font.pixelSize: Math.round(Resize.mix(Resize.mix(tile.scaled(24), tile.scaled(22), root.wide), tile.scaled(Resize.mix(26, 24, root.wide)), root.tall) * Theming.fontMultiplier)

                Behavior on fill {
                    NumberAnimation {
                        duration: MatusMotion.durationDefaultEffects
                    }
                }

                Behavior on color {
                    ColorAnimation {
                        duration: MatusMotion.durationDefaultEffects
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: MatusMotion.curveDefaultEffects
                    }
                }
            }
        }
    }

    // --- Title + status labels (wide / tall tiles) ---
    QuickToggleMorphLayer {
        id: labels

        x: root.labelX
        y: root.labelY
        width: root.labelWidth
        height: nameLabel.implicitHeight + statusLabel.implicitHeight
        reveal: Resize.progress(Math.max(root.wide, root.tall), 0.2, 0.85)
        directionX: tile.resizeDirectionX
        directionY: tile.resizeDirectionY
        travel: tile.scaled(14)

        MatusText {
            id: nameLabel

            width: Math.min(implicitWidth, parent.width)
            text: tile.name
            size: Math.round(Resize.mix(tile.scaled(Theming.fontSizeSmallie), tile.scaled(Theming.fontSizeSmall), root.tall * root.wide))
            weight: MatusText.Weight.DemiBold
            color: tile.colText
            elide: Text.ElideRight
        }

        MatusText {
            id: statusLabel

            y: nameLabel.height
            width: Math.min(implicitWidth, parent.width)
            text: tile.statusText
            visible: text !== ""
            size: Math.round(tile.scaled(Theming.fontSizeSmaller))
            color: ColorUtils.transparentize(tile.colText, tile.expandedStatusTransparency * root.tall)
            elide: Text.ElideRight
        }
    }
}
