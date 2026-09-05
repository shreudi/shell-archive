pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Components.Visual

// Dock hover preview content: live window thumbnails for the hovered app's
// toplevels (horizontally scrollable when they overflow the dock-width cap).
// Transparent root — the card surface is drawn by
// DockPreviewBackground (z1, shared blur layer) from the geometry contract
// exported through DrawersContent; this item hosts only the interactive
// content (z4) plus the hover handle that keeps dock + preview alive while
// the cursor rests on the card. Click a thumbnail to activate its window,
// close button to close it.
Item {
    id: root

    // --- Public API ---
    property var app: null
    // Width cap — the host binds this to the dock width so the card never
    // grows wider than the dock; overflow scrolls horizontally.
    property real maxWidth: 0
    readonly property bool shown: app !== null && app.toplevelCount > 0
    readonly property bool hovered: previewHover.hovered

    // --- Local State ---
    property var displayApp: null

    // --- Layout & Geometry ---
    readonly property real cardPadding: 12 * Theming.paddingMultiplier
    readonly property real thumbWidth: 192 * Theming.paddingMultiplier
    readonly property real thumbHeight: 108 * Theming.paddingMultiplier

    onAppChanged: {
        // Swapped to another app mid-hover: restart the scroll at its first
        // window instead of inheriting the previous app's offset.
        cardsFlickable.contentX = 0;
        if (app !== null)
            displayApp = app;
    }

    implicitWidth: Math.min(cardsRow.implicitWidth + 2 * cardPadding, maxWidth)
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
    // Horizontal flick: wheel (or drag) scrolls when the row overflows the
    // dock-width cap; clicks below the drag threshold still reach the cards.
    Flickable {
        id: cardsFlickable

        anchors.fill: parent
        clip: true
        contentWidth: cardsRow.width
        contentHeight: height
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds

        // Flickable won't map a vertical mouse wheel onto HorizontalFlick —
        // translate wheel deltas into clamped contentX manually (y + x so
        // trackpad axes both pan; drag-flick stays native).
        WheelHandler {
            onWheel: event => {
                const max = cardsFlickable.contentWidth - cardsFlickable.width;
                cardsFlickable.contentX = Math.max(0, Math.min(cardsFlickable.contentX - (event.angleDelta.y + event.angleDelta.x), max));
                event.accepted = true;
            }
        }

        Row {
            id: cardsRow

            // Centered when it fits, left-aligned when it overflows
            // (scrollable). Explicit x/y — anchoring Flickable children
            // fights content management.
            x: Math.max(0, (cardsFlickable.width - width) / 2)
            y: Math.max(0, (cardsFlickable.height - height) / 2)
            spacing: root.cardPadding

            Repeater {
                // Gated on `visible` (not `shown`) so the delegates live through
                // the close fade and are only torn down once invisible.
                model: root.displayApp && root.visible ? root.displayApp.toplevelCount : 0

                delegate: Item {
                    id: card

                    required property int index

                    readonly property var toplevel: root.displayApp ? root.displayApp.toplevels[index] : null
                    readonly property bool cardHovered: cardHover.containsMouse
                    // Inside the scrolled viewport — off-screen cards stop
                    // their live capture streams (null source = shutdown path).
                    readonly property bool cardOnScreen: card.x + card.width > cardsFlickable.contentX && card.x < cardsFlickable.contentX + cardsFlickable.width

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
                        // Capture runs only while the card is visible and inside
                        // the scroll viewport (null source stops the stream — the
                        // designed shutdown path).
                        Rectangle {
                            width: parent.width
                            height: root.thumbHeight
                            radius: Theming.radiusSm
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHover)
                            clip: true

                            ScreencopyView {
                                anchors.centerIn: parent
                                visible: card.toplevel !== null
                                captureSource: root.visible && card.cardOnScreen && card.toplevel ? card.toplevel : null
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
}
