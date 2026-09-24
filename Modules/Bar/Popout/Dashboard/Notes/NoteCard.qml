pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Visual
import qs.Modules.Bar.Components

// Sticky-note card in the notes flow: title, body preview and a compact
// last-edited date. Click opens the editor; reorder/delete glyphs sit in
// fixed slots so cards never reflow. Tinted cards keep the theme text
// color by design.
Rectangle {
    id: root

    // --- Public API ---
    property var note: null

    // --- Local State ---
    readonly property bool hasBody: note !== null && note.body !== ""
    readonly property bool tinted: note !== null && note.color !== ""
    readonly property color tintColor: tinted ? Qt.color(note.color) : "transparent"

    signal openRequested(string id)
    signal removeRequested(string id)
    signal moveRequested(string id, int offset)

    implicitHeight: cardColumn.implicitHeight + Theming.spacingMd * 2
    radius: Theming.radius
    color: root.tinted ? Theming.withAlpha(root.tintColor, MatusConfig.appearance.layerTransparency) : (hover.hovered ? Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.appearance.layerTransparency) : Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency))

    Behavior on color {
        MatusBarColorAnimation {}
    }

    HoverHandler {
        id: hover
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.openRequested(root.note.id)
    }

    Column {
        id: cardColumn

        anchors.fill: parent
        anchors.margins: Theming.spacingMd
        spacing: Theming.spacingSm

        Text {
            width: parent.width
            text: root.note.title !== "" ? root.note.title : "Untitled"
            color: Theming.surfaceOn
            font.family: Theming.fontFamily
            font.variableAxes: Theming.fontAxesMedium
            font.pixelSize: Theming.fontSizeNormal
            elide: Text.ElideRight
        }

        Text {
            width: parent.width
            visible: root.hasBody
            text: root.note.body
            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeSmallie
            elide: Text.ElideRight
            wrapMode: Text.Wrap
            maximumLineCount: 5
        }

        Item {
            width: parent.width
            height: cardFooter.implicitHeight

            // Reorder + date — fixed left slot so cards never reflow
            Row {
                id: cardFooter

                spacing: Theming.spacingSm

                CardGlyph {
                    anchors.verticalCenter: parent.verticalCenter
                    glyph: "chevron_left"
                    glyphColor: Theming.surfaceOn
                    onClicked: root.moveRequested(root.note.id, -1)
                }

                CardGlyph {
                    anchors.verticalCenter: parent.verticalCenter
                    glyph: "chevron_right"
                    glyphColor: Theming.surfaceOn
                    onClicked: root.moveRequested(root.note.id, 1)
                }

                MatusIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "schedule"
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    font.pixelSize: Theming.iconSizeSm
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Qt.formatDateTime(new Date(root.note.updatedAt), "d MMM, hh:mm")
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmallest
                }
            }

            // Remove — fixed right slot
            CardGlyph {
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: parent.right
                glyph: "close"
                glyphColor: Theming.error
                onClicked: root.removeRequested(root.note.id)
            }
        }
    }

    component CardGlyph: Item {
        // --- Public API ---
        property string glyph
        property color glyphColor

        signal clicked

        width: Theming.iconSizeSm + Theming.spacingSm * 2
        height: width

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
            font.pixelSize: Theming.iconSizeSm
            opacity: glyphHover.containsMouse ? 1 : 0.55

            Behavior on opacity {
                NumberAnimation {
                    duration: MatusMotion.durationFastEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveFastEffects
                }
            }
        }
    }
}
