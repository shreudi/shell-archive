pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Wayland
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

// Scrollable horizontal strip of live window preview cards for an app.
Item {
    id: root

    property var app: null
    property bool active: true
    property real cardPadding: 8 * Theming.paddingMultiplier
    property real thumbWidth: 244 * Theming.paddingMultiplier
    property real thumbHeight: 138 * Theming.paddingMultiplier

    function resetScroll() {
        cardsFlickable.contentX = 0
    }

    implicitWidth: cardsRow.implicitWidth
    implicitHeight: cardsRow.implicitHeight

    Flickable {
        id: cardsFlickable

        anchors.fill: parent
        clip: false
        contentWidth: cardsRow.width
        contentHeight: height
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds

        // Maps vertical wheel/trackpad scrolling to the horizontal axis
        WheelHandler {
            onWheel: event => {
                const max = cardsFlickable.contentWidth - cardsFlickable.width
                cardsFlickable.contentX = Math.max(0, Math.min(cardsFlickable.contentX - (event.angleDelta.y + event.angleDelta.x), max))
                event.accepted = true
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
                // Model by toplevel object so a card keeps its own window when the list shifts
                model: root.app && root.active ? root.app.toplevels : []

                delegate: Item {
                    id: card

                    required property var modelData

                    readonly property var toplevel: modelData ?? null
                    property bool _closing: false
                    readonly property bool cardHovered: cardHover.containsMouse
                    readonly property bool cardOnScreen: card.x + card.width > cardsFlickable.contentX && card.x < cardsFlickable.contentX + cardsFlickable.width

                    width: root.thumbWidth
                    height: cardColumn.implicitHeight

                    // Deferred close: lets the screencopy teardown reach the compositor first
                    Timer {
                        id: closeTimer

                        interval: MatusMotion.durationShort2
                        onTriggered: {
                            if (card.toplevel)
                                card.toplevel.close()
                        }
                    }

                    // Hover background
                    Rectangle {
                        anchors.fill: parent
                        radius: Theming.radiusMd
                        color: card.cardHovered ? Theming.withAlpha(Theming.surfaceOn, Theming.opacityHover) : "transparent"

                        Behavior on color {
                            MatusColorAnim {
                                type: MatusAnim.FastEffects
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
                                card.toplevel.activate()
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

                            // Window title
                            MatusText {
                                id: titleText

                                anchors.left: parent.left
                                anchors.right: closeButton.left
                                anchors.leftMargin: Theming.spacingMd
                                anchors.rightMargin: Theming.spacingMd
                                anchors.verticalCenter: parent.verticalCenter
                                text: card.toplevel?.title ?? ""
                                elide: Text.ElideRight
                                size: Theming.fontSizeSmall
                            }

                            // Close button
                            MouseArea {
                                id: closeButton

                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                width: Theming.iconSizeLg
                                height: Theming.iconSizeLg
                                hoverEnabled: true

                                onClicked: {
                                    if (!card.toplevel || card._closing)
                                        return
                                    card._closing = true
                                    closeTimer.start()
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
                        // the scroll viewport.
                        Rectangle {
                            width: parent.width
                            height: root.thumbHeight
                            radius: Theming.radiusSm
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHover)
                            clip: true

                            ScreencopyView {
                                anchors.centerIn: parent
                                visible: card.toplevel !== null
                                captureSource: root.active && card.cardOnScreen && card.toplevel && !card._closing ? card.toplevel : null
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
