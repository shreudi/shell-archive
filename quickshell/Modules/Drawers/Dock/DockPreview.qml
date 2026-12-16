pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Wayland
import Quickshell.Widgets
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

// Dock hover preview content
Item {
    id: root

    property var app: null
    property real maxWidth: 0
    property bool dockAtTop: false
    readonly property bool shown: app !== null && app.toplevelCount > 0
    readonly property bool hovered: previewHover.hovered

    readonly property real cardPadding: 8 * Theming.paddingMultiplier
    readonly property real thumbWidth: 244 * Theming.paddingMultiplier
    readonly property real thumbHeight: 138 * Theming.paddingMultiplier

    readonly property bool bgVisible: root.shown || root._spatialProgress > 0
    readonly property real bgWidth: root.shown ? root.width : root.width * root._floatCloseScale
    readonly property real bgHeight: root.shown ? (root._floatHeroHeight + (root.height - root._floatHeroHeight) * root._spatialProgress) : (root.height * root._spatialProgress)
    readonly property real bgX: root.x + (!root.shown ? (root.width - root.bgWidth) / 2 : 0)
    readonly property real bgY: root.dockAtTop ? root.y : (root.y + Math.max(0, root.height - root.bgHeight))
    readonly property real floatOffsetY: root.dockAtTop ? -root._floatSlideDist : root._floatSlideDist

    property var _displayApp: null
    property real _spatialProgress: 0
    property int _animDuration: MatusMotion.durationMedium4
    property var _animCurve: MatusMotion.curveEmphasizedDecel
    readonly property real _floatHeroHeight: Math.min(root.height, Math.round(root.height * 0.45))
    readonly property real _floatSlideDist: 35 * Theming.paddingMultiplier * (1 - root._spatialProgress)
    readonly property real _floatOpenRamp: Math.max(0, Math.min(1, (root._spatialProgress - 0.35) / 0.65))
    readonly property real _floatOpenScale: 0.94 + 0.06 * root._floatOpenRamp
    readonly property real _floatOpenInwardSettle: 16 * Theming.paddingMultiplier * (1 - root._floatOpenRamp)
    readonly property real _floatCloseScale: Math.max(0, Math.min(1, root.bgHeight / Math.max(1, root.height)))

    onAppChanged: {
        // Swapped to another app mid-hover: restart the scroll at its first
        // window instead of inheriting the previous app's offset.
        cardsFlickable.contentX = 0
        if (app !== null)
            _displayApp = app
    }

    onShownChanged: {
        if (shown) {
            _animDuration = MatusMotion.durationMedium4
            _animCurve = MatusMotion.curveEmphasizedDecel
            _spatialProgress = 1
        } else {
            _animDuration = MatusMotion.durationMedium3
            _animCurve = MatusMotion.curveEmphasizedAccel
            _spatialProgress = 0
        }
    }

    implicitWidth: Math.min(cardsRow.implicitWidth + 2 * cardPadding, maxWidth)
    implicitHeight: cardsRow.implicitHeight + 2 * cardPadding
    visible: root.bgVisible

    Behavior on _spatialProgress {
        NumberAnimation {
            duration: root._animDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root._animCurve
        }
    }

    // Morph size smoothly only when swapping apps while already open; snap when closed.
    Behavior on implicitWidth {
        enabled: root.shown || root._spatialProgress > 0

        NumberAnimation {
            duration: MatusMotion.durationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveStandard
        }
    }

    Behavior on implicitHeight {
        enabled: root.shown || root._spatialProgress > 0

        NumberAnimation {
            duration: MatusMotion.durationDefaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveDefaultSpatial
        }
    }

    HoverHandler {
        id: previewHover
    }

    // Floating popout motion wrapper matching BarPopout
    Item {
        id: animatedWrapper

        x: 0
        y: root.dockAtTop ? 0 : Math.max(0, root.height - root.bgHeight)
        width: root.width
        height: Math.max(0, root.bgHeight)

        transform: Translate {
            y: root.floatOffsetY
        }

        Item {
            id: contentClip

            width: root.width
            height: Math.max(0, root.bgHeight)
            clip: !root.shown && root._spatialProgress < 1

            Item {
                id: contentSlot

                width: root.width
                height: root.height
                opacity: root.shown ? root._floatOpenRamp : root._floatCloseScale * root._spatialProgress
                visible: opacity > 0

                transform: [
                    Scale {
                        origin.x: contentSlot.width / 2
                        origin.y: root.dockAtTop ? 0 : contentSlot.height
                        xScale: root.shown ? root._floatOpenScale : root._floatCloseScale
                        yScale: root.shown ? root._floatOpenScale : root._floatCloseScale
                    },
                    Translate {
                        y: root.shown ? (root.dockAtTop ? -root._floatOpenInwardSettle : root._floatOpenInwardSettle) : 0
                    }
                ]

                // Clips scrolling cards to the rounded card silhouette
                ClippingRectangle {
                    id: clipContainer

                    anchors.fill: parent
                    color: "transparent"
                    radius: MatusConfig.dock.floatRadius

                    // uses flickable for each of the cards
                    // so can scroll through the cards if there are more than 1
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
                                // only torn down the preview delegate once its fully closed
                                // Model by toplevel object so a card keeps its own window when the list shifts
                                model: root._displayApp && root.visible ? root._displayApp.toplevels : []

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

                                    // hover effect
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

                                            // Title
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
                                        // the scroll viewport
                                        Rectangle {
                                            width: parent.width
                                            height: root.thumbHeight
                                            radius: Theming.radiusSm
                                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHover)
                                            clip: true

                                            ScreencopyView {
                                                anchors.centerIn: parent
                                                visible: card.toplevel !== null
                                                captureSource: root.visible && card.cardOnScreen && card.toplevel && !card._closing ? card.toplevel : null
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
            }
        }
    }
}
