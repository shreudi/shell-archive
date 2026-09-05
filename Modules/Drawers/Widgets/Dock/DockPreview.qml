pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Components.Visual

// Dock hover preview content: live window thumbnails for the hovered app's
// toplevels (cap 4). Transparent root — the card surface is drawn by
// DockPreviewBackground (z1, shared blur layer) from the geometry contract
// exported through DrawersContent; this item hosts only the interactive
// content (z4) plus the hover handle that keeps dock + preview alive while
// the cursor rests on the card. Click a thumbnail to activate its window,
// close button to close it.
Item {
    id: root

    // --- Public API ---
    property var app: null
    readonly property bool shown: app !== null && app.toplevelCount > 0
    readonly property bool hovered: previewHover.hovered

    // --- Layout & Geometry ---
    readonly property real cardPadding: 8 * Theming.paddingMultiplier
    readonly property real thumbWidth: 160 * Theming.paddingMultiplier
    readonly property real thumbHeight: 90 * Theming.paddingMultiplier
    readonly property int maxPreviews: 4

    implicitWidth: cardsRow.implicitWidth + 2 * cardPadding
    implicitHeight: cardsRow.implicitHeight + 2 * cardPadding
    opacity: shown ? 1 : 0
    visible: opacity > 0.01

    Behavior on opacity {
        NumberAnimation {
            duration: Theming.motionDurationFastEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastEffects
        }
    }

    HoverHandler {
        id: previewHover
    }

    // One card per toplevel: title + close on top, live thumbnail below.
    Row {
        id: cardsRow

        anchors.centerIn: parent
        spacing: root.cardPadding

        Repeater {
            model: root.shown ? Math.min(root.app.toplevelCount, root.maxPreviews) : 0

            delegate: Item {
                id: card

                required property int index

                readonly property var toplevel: root.app ? root.app.toplevels[index] : null

                width: root.thumbWidth
                height: cardColumn.implicitHeight

                // Activate the window; the close button consumes its own clicks first.
                MouseArea {
                    anchors.fill: parent

                    onClicked: {
                        if (card.toplevel)
                            card.toplevel.activate();
                    }
                }

                Column {
                    id: cardColumn

                    anchors.top: parent.top
                    width: parent.width
                    spacing: root.cardPadding

                    Item {
                        width: parent.width
                        height: Math.max(titleText.implicitHeight, closeButton.height)

                        Text {
                            id: titleText

                            anchors.left: parent.left
                            anchors.right: closeButton.left
                            anchors.verticalCenter: parent.verticalCenter
                            text: card.toplevel?.title ?? ""
                            elide: Text.ElideRight
                            font.pixelSize: Theming.fontSizeSmaller
                            color: Theming.surfaceOn
                        }

                        // Close glyph — plain hit area, no cookie/spring machinery.
                        MouseArea {
                            id: closeButton

                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            width: Theming.iconSizeMd
                            height: Theming.iconSizeMd

                            onClicked: {
                                if (card.toplevel)
                                    card.toplevel.close();
                            }

                            MatusIcon {
                                anchors.centerIn: parent
                                text: "close"
                                font.pixelSize: Theming.fontSizeSmall
                                color: closeButton.containsMouse ? Theming.primary : Theming.surfaceOn
                            }
                        }
                    }

                    // Thumbnail holder: fixed frame, capture aspect-fits inside.
                    // Capture runs only while the card is visible (null source
                    // stops the stream — the designed shutdown path).
                    Rectangle {
                        width: parent.width
                        height: root.thumbHeight
                        radius: Theming.radiusSm
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHover)
                        clip: true

                        ScreencopyView {
                            anchors.centerIn: parent
                            visible: card.toplevel !== null
                            captureSource: root.visible && card.toplevel ? card.toplevel : null
                            live: true
                            paintCursor: true
                            constraintSize: Qt.size(root.thumbWidth, root.thumbHeight)
                        }
                    }
                }
            }
        }
    }
}
