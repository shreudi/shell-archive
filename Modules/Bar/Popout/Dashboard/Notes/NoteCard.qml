pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Bar.Components

// Expressive sticky-note card, M3 style: a fully tonal container tinted by
// the note colour (pinned cards sit one tier up), a hover/press state layer
// + ripple instead of recolouring, and a stable layout where every glyph
// keeps its slot — idle controls just dim, card hover brightens them.
Rectangle {
    id: root

    // --- Public API ---
    property var note: null

    // --- Local State ---
    readonly property bool hasBody: note !== null && note.body !== ""
    readonly property bool tinted: note !== null && note.color !== ""
    readonly property color tintColor: tinted ? Qt.color(note.color) : Theming.primary
    readonly property real stateOpacity: cardMa.containsPress ? Theming.opacityPress : hover.hovered ? Theming.opacityHover : 0

    signal openRequested(string id)
    signal pinRequested(string id)
    signal removeRequested(string id)
    signal moveRequested(string id, int offset)

    implicitHeight: cardColumn.implicitHeight + Theming.panelPadding * 2
    radius: Theming.radiusMd
    color: root.tinted ? Theming.withAlpha(root.tintColor, root.note.pinned ? 0.28 : 0.18) : Theming.withAlpha(root.note.pinned ? Theming.surfaceContainerHighest : Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)

    Behavior on color {
        MatusColorAnim {
            type: MatusAnim.FastEffects
        }
    }

    // Hover/press state layer — container tone never changes on hover
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: Theming.withAlpha(Theming.surfaceOn, root.stateOpacity)

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }
    }

    MatusRipple {
        id: cardRipple

        anchors.fill: parent
        cornerRadius: root.radius
    }

    HoverHandler {
        id: hover
    }

    MouseArea {
        id: cardMa

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => cardRipple.triggerRipple(mouse.x, mouse.y)
        onClicked: root.openRequested(root.note.id)
    }

    Column {
        id: cardColumn

        anchors.fill: parent
        anchors.margins: Theming.panelPadding
        spacing: Theming.spacingSm

        // Header: title + pin toggle (filled + tinted when pinned, always
        // in the same slot so nothing shifts between states)
        Item {
            width: parent.width
            height: Math.max(titleText.implicitHeight, pinBtn.height)

            MatusText {
                id: titleText

                anchors.left: parent.left
                anchors.right: pinBtn.left
                anchors.rightMargin: Theming.spacingSm
                anchors.verticalCenter: parent.verticalCenter
                text: root.note.title !== "" ? root.note.title : "Untitled"
                size: Theming.fontSizeNormal
                weight: MatusText.Weight.DemiBold
                renderType: Text.QtRendering
                elide: Text.ElideRight
            }

            CardGlyph {
                id: pinBtn

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                glyph: "push_pin"
                glyphFill: root.note.pinned ? 1 : 0
                glyphColor: root.note.pinned ? (root.tinted ? root.tintColor : Theming.primary) : Theming.surfaceOn
                // Pinned stays prominent; unpinned rests dimmed as affordance
                opacity: root.note.pinned ? 1.0 : Theming.opacityHint
                onClicked: root.pinRequested(root.note.id)

                Behavior on opacity {
                    MatusAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }
        }

        // Body preview
        MatusText {
            width: parent.width
            visible: root.hasBody
            text: root.note.body
            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
            size: Theming.fontSizeSmallie
            renderType: Text.QtRendering
            elide: Text.ElideRight
            wrapMode: Text.Wrap
            maximumLineCount: 4
            lineHeight: 1.2
        }

        // Footer: date pill left, reorder/delete cluster right — cluster
        // always occupies its space, dimming to rest and brightening on hover
        Item {
            width: parent.width
            height: Math.round(22 * Theming.paddingMultiplier)

            // Date pill
            Rectangle {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: dateRow.implicitWidth + Theming.spacingSm * 2
                implicitHeight: Math.round(20 * Theming.paddingMultiplier)
                radius: Theming.radiusPill
                color: Theming.withAlpha(Theming.surfaceOn, 0.07)

                Row {
                    id: dateRow

                    anchors.centerIn: parent
                    spacing: Theming.spacingXs

                    MatusIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "schedule"
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        font.pixelSize: Math.round(12 * Theming.fontMultiplier)
                    }

                    MatusText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Qt.formatDateTime(new Date(root.note.updatedAt), "d MMM, hh:mm")
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        size: Theming.fontSizeSmallest
                        weight: MatusText.Weight.Medium
                        renderType: Text.QtRendering
                    }
                }
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                opacity: hover.hovered ? 1.0 : Theming.opacityHint

                Behavior on opacity {
                    MatusAnim {
                        type: MatusAnim.FastEffects
                    }
                }

                CardGlyph {
                    glyph: "chevron_left"
                    glyphColor: Theming.surfaceOn
                    onClicked: root.moveRequested(root.note.id, -1)
                }

                CardGlyph {
                    glyph: "chevron_right"
                    glyphColor: Theming.surfaceOn
                    onClicked: root.moveRequested(root.note.id, 1)
                }

                CardGlyph {
                    glyph: "close"
                    glyphColor: Theming.error
                    onClicked: root.removeRequested(root.note.id)
                }
            }
        }
    }

    component CardGlyph: Item {
        property string glyph
        property color glyphColor
        property real glyphFill: 0

        signal clicked

        width: Math.round(20 * Theming.paddingMultiplier)
        height: width

        Rectangle {
            anchors.fill: parent
            radius: Theming.radiusPill
            color: glyphHover.containsMouse ? Theming.withAlpha(Theming.surfaceOn, 0.12) : "transparent"

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        MouseArea {
            id: glyphHover

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.clicked()
        }

        MatusIcon {
            anchors.centerIn: parent
            text: parent.glyph
            color: parent.glyphColor
            fill: parent.glyphFill
            font.pixelSize: Math.round(14 * Theming.fontMultiplier)
        }
    }
}
