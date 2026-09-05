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

    // --- Local State ---
    property var displayApp: null

    // --- Layout & Geometry ---
    readonly property real cardPadding: 12 * Theming.paddingMultiplier
    readonly property real thumbWidth: 192 * Theming.paddingMultiplier
    readonly property real thumbHeight: 108 * Theming.paddingMultiplier
    readonly property int maxPreviews: 4

    onAppChanged: {
        if (app !== null)
            displayApp = app;
    }

    implicitWidth: cardsRow.implicitWidth + 2 * cardPadding
    implicitHeight: cardsRow.implicitHeight + 2 * cardPadding
    opacity: shown ? 1 : 0
    clip: true
    visible: opacity > 0.01

    Behavior on opacity {
        NumberAnimation {
            duration: Theming.motionDurationFastEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastEffects
        }
    }

    // Blob morph: animate the implicit size changes of the preview on open
    Behavior on implicitWidth {
        NumberAnimation {
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }
    }

    // slower
    Behavior on implicitHeight {
        NumberAnimation {
            duration: Theming.motionDurationDefaultEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveDefaultEffects // no need for overshoot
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
            // Gated on `visible` (not `shown`) so the delegates live through
            // the close fade and are only torn down once invisible.
            model: root.displayApp && root.visible ? Math.min(root.displayApp.toplevelCount, root.maxPreviews) : 0

            delegate: Item {
                id: card

                required property int index

                readonly property var toplevel: root.displayApp ? root.displayApp.toplevels[index] : null
                readonly property bool cardHovered: cardHover.containsMouse

                width: root.thumbWidth
                height: cardColumn.implicitHeight

                // Hover tint — needs hoverEnabled on the MouseArea below,
                // without it containsMouse never fires and this stays invisible.
                Rectangle {
                    anchors.fill: parent
                    radius: Theming.radiusMd
                    color: card.cardHovered ? Theming.withAlpha(Theming.surfaceOn, Theming.opacityHover) : "transparent"

                    Behavior on color {
                        ColorAnimation {
                            duration: Theming.motionDurationFastEffects
                        }
                    }
                }

                // Activate the window; the close button consumes its own clicks first.
                MouseArea {
                    id: cardHover

                    anchors.fill: parent
                    hoverEnabled: true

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
                            anchors.leftMargin: Theming.spacingMd
                            anchors.rightMargin: Theming.spacingMd
                            anchors.verticalCenter: parent.verticalCenter
                            text: card.toplevel?.title ?? ""
                            elide: Text.ElideRight
                            font.pixelSize: Theming.fontSizeSmall
                            color: Theming.surfaceOn
                        }

                        // Close glyph — plain hit area, no cookie/spring machinery.
                        MouseArea {
                            id: closeButton

                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            width: Theming.iconSizeLg
                            height: Theming.iconSizeLg
                            hoverEnabled: true

                            onClicked: {
                                if (card.toplevel)
                                    card.toplevel.close();
                            }

                            MatusIcon {
                                anchors.centerIn: parent
                                text: "close"
                                font.pixelSize: Theming.fontSizeLarge
                                color: closeButton.containsMouse ? Theming.error : Theming.surfaceOn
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
