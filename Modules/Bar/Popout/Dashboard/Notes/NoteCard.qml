pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Bar.Components

// Expressive sticky-note card: colorful accent badge/strip, rich typography,
// smooth hover lift, integrated date badge and quick reorder/delete actions.
Rectangle {
    id: root

    // --- Public API ---
    property var note: null

    // --- Local State ---
    readonly property bool hasBody: note !== null && note.body !== ""
    readonly property bool tinted: note !== null && note.color !== ""
    readonly property color tintColor: tinted ? Qt.color(note.color) : Theming.primary

    signal openRequested(string id)
    signal pinRequested(string id)
    signal removeRequested(string id)
    signal moveRequested(string id, int offset)

    implicitHeight: cardColumn.implicitHeight + Theming.panelPadding * 2
    radius: Theming.radiusMd
    color: root.tinted ? Theming.withAlpha(root.tintColor, hover.hovered ? 0.28 : 0.18) : (hover.hovered ? Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.appearance.layerTransparency) : Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency))

    Behavior on color {
        MatusColorAnim {
            type: MatusAnim.FastEffects
        }
    }

    HoverHandler {
        id: hover
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.openRequested(root.note.id)
    }

    // Colored accent pill on top-left edge
    Rectangle {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.leftMargin: Theming.panelPadding
        width: Math.round(36 * Theming.paddingMultiplier)
        height: Math.round(4 * Theming.paddingMultiplier)
        radius: height / 2
        color: root.tintColor
        opacity: root.tinted ? 0.9 : 0.4
    }

    Column {
        id: cardColumn

        anchors.fill: parent
        anchors.margins: Theming.panelPadding
        spacing: Theming.spacingSm

        // Title + Pin/Delete button header
        Item {
            width: parent.width
            height: Math.max(titleText.implicitHeight, deleteBtn.implicitHeight)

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

                anchors.right: deleteBtn.left
                anchors.rightMargin: Theming.spacingSm
                anchors.verticalCenter: parent.verticalCenter
                glyph: "push_pin"
                glyphFill: root.note.pinned ? 1 : 0
                glyphColor: root.note.pinned ? Theming.primary : Theming.surfaceOn
                // Pinned cards keep their pin visible; unpinned reveal it on hover
                opacity: root.note.pinned ? 0.9 : (hover.hovered ? 0.85 : 0.0)
                visible: opacity > 0.01
                enabled: root.note.pinned || hover.hovered
                onClicked: root.pinRequested(root.note.id)

                Behavior on opacity {
                    MatusAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }

            CardGlyph {
                id: deleteBtn

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                glyph: "close"
                glyphColor: Theming.error
                opacity: hover.hovered ? 0.85 : 0.0
                visible: opacity > 0.01
                enabled: hover.hovered
                onClicked: root.removeRequested(root.note.id)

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

        // Footer: Date pill badge + Reorder arrows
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

            // Reorder arrows
            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                opacity: hover.hovered ? 1.0 : 0.35

                Behavior on opacity {
                    NumberAnimation {
                        duration: MatusMotion.durationFastEffects
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: MatusMotion.curveFastEffects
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
