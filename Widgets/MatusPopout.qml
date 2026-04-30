import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Common
import qs.Widgets

Item {
    id: root

    property alias content: contentLoader.sourceComponent
    property real popupWidth: 400
    property real popupHeight: 300
    property real triggerX: 0
    property real triggerY: 0
    property real triggerWidth: 40
    property string triggerSection: ""
    property string positioning: "center"
    property int animationDuration: Theme.expressiveDurations.expressiveDefaultSpatial
    property real animationScaleCollapsed: 0.96
    property real animationOffset: Theme.spacingL
    property list<real> animationEnterCurve: Theme.expressiveCurves.expressiveDefaultSpatial
    property list<real> animationExitCurve: Theme.expressiveCurves.emphasized
    property bool shouldBeVisible: false
    property bool backgroundInteractive: true
    property bool fullHeightSurface: false
    property bool _primeContent: false
    property real _surfaceMarginLeft: 0
    property real _surfaceW: 0
    property real storedBarThickness: Theme.barHeight
    property real storedBarSpacing: Theme.barSpacing
    property int barPosition: Theme.Position.Top
    property var screen: null

    readonly property real dpr: screen ? screen.devicePixelRatio : 1
    readonly property real screenWidth: screen ? screen.width : 0
    readonly property real screenHeight: screen ? screen.height : 0

    readonly property real shadowBuffer: 16
    readonly property real alignedWidth: Math.round(popupWidth)
    readonly property real alignedHeight: Math.round(popupHeight)

    readonly property real alignedX: {
        const popupGap = Math.max(4, storedBarSpacing)
        switch (barPosition) {
        case Theme.Position.Left:
            return Math.max(popupGap, Math.min(screenWidth - popupWidth - popupGap, triggerX))
        case Theme.Position.Right:
            return Math.max(popupGap, Math.min(screenWidth - popupWidth - popupGap, triggerX - popupWidth))
        default:
            const rawX = triggerX + (triggerWidth / 2) - (popupWidth / 2)
            return Math.max(popupGap, Math.min(screenWidth - popupWidth - popupGap, rawX))
        }
    }

    readonly property real alignedY: {
        const popupGap = Math.max(4, storedBarSpacing)
        switch (barPosition) {
        case Theme.Position.Bottom:
            return Math.max(popupGap, Math.min(screenHeight - popupHeight - popupGap, triggerY - popupHeight))
        case Theme.Position.Top:
        default:
            return Math.max(popupGap, Math.min(screenHeight - popupHeight - popupGap, triggerY))
        }
    }

    readonly property real maskX: barPosition === Theme.Position.Left ? storedBarThickness + storedBarSpacing : 0
    readonly property real maskY: barPosition === Theme.Position.Top ? storedBarThickness + storedBarSpacing : 0
    readonly property real maskWidth: Math.max(100, screenWidth - maskX - (barPosition === Theme.Position.Right ? storedBarThickness + storedBarSpacing : 0))
    readonly property real maskHeight: Math.max(100, screenHeight - maskY - (barPosition === Theme.Position.Bottom ? storedBarThickness + storedBarSpacing : 0))

    signal opened
    signal popoutClosed
    signal backgroundClicked

    property var _lastOpenedScreen: null
    property real _frozenMaskX: 0
    property real _frozenMaskY: 0
    property real _frozenMaskWidth: 0
    property real _frozenMaskHeight: 0

    function setTriggerPosition(x, y, width, section, targetScreen) {
        triggerX = x
        triggerY = y
        triggerWidth = width
        triggerSection = section
        screen = targetScreen
    }

    function primeContent() {
        _primeContent = true
    }

    function clearPrimedContent() {
        _primeContent = false
    }

    function open() {
        if (!screen) return
        closeTimer.stop()

        _frozenMaskX = maskX
        _frozenMaskY = maskY
        _frozenMaskWidth = maskWidth
        _frozenMaskHeight = maskHeight

        if (_lastOpenedScreen !== null && _lastOpenedScreen !== screen) {
            contentWindow.visible = false
            backgroundWindow.visible = false
        }
        _lastOpenedScreen = screen

        shouldBeVisible = true
        _surfaceMarginLeft = alignedX - shadowBuffer
        _surfaceW = alignedWidth + shadowBuffer * 2

        Qt.callLater(() => {
            if (shouldBeVisible && screen) {
                backgroundWindow.visible = true
                contentWindow.visible = true
                opened()
            }
        })
    }

    function close() {
        shouldBeVisible = false
        _primeContent = false
        closeTimer.restart()
    }

    function toggle() {
        shouldBeVisible ? close() : open()
    }

    Connections {
        target: Quickshell
        function onScreensChanged() {
            if (!shouldBeVisible || !screen) return
            let screenStillExists = false
            for (let i = 0; i < Quickshell.screens.length; i++) {
                if (Quickshell.screens[i].name === screen.name) {
                    screenStillExists = true
                    break
                }
            }
            if (!screenStillExists) close()
        }
    }

    Timer {
        id: closeTimer
        interval: animationDuration
        onTriggered: {
            if (!shouldBeVisible) {
                contentWindow.visible = false
                backgroundWindow.visible = false
                popoutClosed()
            }
        }
    }

    PanelWindow {
        id: backgroundWindow
        screen: root.screen
        visible: false
        color: "transparent"

        WlrLayershell.namespace: "matushell:popout:background"
        WlrLayershell.layer: WlrLayershell.Top
        WlrLayershell.exclusiveZone: -1
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        anchors {
            top: true
            left: true
            right: true
            bottom: true
        }

        mask: Region {
            item: maskRect
        }

        Rectangle {
            id: maskRect
            visible: false
            color: "transparent"
            x: root._frozenMaskX
            y: root._frozenMaskY
            width: (shouldBeVisible && backgroundInteractive) ? root._frozenMaskWidth : 0
            height: (shouldBeVisible && backgroundInteractive) ? root._frozenMaskHeight : 0
        }

        MouseArea {
            x: root._frozenMaskX
            y: root._frozenMaskY
            width: root._frozenMaskWidth
            height: root._frozenMaskHeight
            hoverEnabled: false
            enabled: shouldBeVisible && backgroundInteractive
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onClicked: mouse => {
                const clickX = mouse.x + root._frozenMaskX
                const clickY = mouse.y + root._frozenMaskY
                const outsideContent = clickX < root.alignedX || clickX > root.alignedX + root.alignedWidth || clickY < root.alignedY || clickY > root.alignedY + root.alignedHeight
                if (!outsideContent) return
                backgroundClicked()
            }
        }
    }

    PanelWindow {
        id: contentWindow
        screen: root.screen
        visible: false
        color: "transparent"

        WlrLayershell.namespace: "matushell:popout"
        WlrLayershell.layer: WlrLayershell.Top
        WlrLayershell.exclusiveZone: -1
        WlrLayershell.keyboardFocus: {
            if (!shouldBeVisible) return WlrKeyboardFocus.None
            return WlrKeyboardFocus.Exclusive
        }

        anchors {
            left: true
            top: true
        }

        WlrLayershell.margins {
            left: root._surfaceMarginLeft
            top: root.alignedY - shadowBuffer
        }

        implicitWidth: root._surfaceW
        implicitHeight: root.alignedHeight + shadowBuffer * 2

        mask: Region {
            item: contentMaskRect
        }

        Item {
            id: contentMaskRect
            visible: false
            x: contentContainer.x
            y: contentContainer.y
            width: shouldBeVisible ? root.alignedWidth : 0
            height: shouldBeVisible ? root.alignedHeight : 0
        }

        Item {
            id: contentContainer
            x: shadowBuffer
            y: shadowBuffer
            width: root.alignedWidth
            height: root.alignedHeight

            readonly property bool barTop: root.barPosition === Theme.Position.Top
            readonly property bool barBottom: root.barPosition === Theme.Position.Bottom
            readonly property bool barLeft: root.barPosition === Theme.Position.Left
            readonly property bool barRight: root.barPosition === Theme.Position.Right
            readonly property real offsetX: barLeft ? root.animationOffset : (barRight ? -root.animationOffset : 0)
            readonly property real offsetY: barBottom ? -root.animationOffset : (barTop ? root.animationOffset : 0)

            property real animX: 0
            property real animY: 0
            property real scaleValue: root.animationScaleCollapsed

            onOffsetXChanged: animX = root.shouldBeVisible ? 0 : offsetX
            onOffsetYChanged: animY = root.shouldBeVisible ? 0 : offsetY

            Connections {
                target: root
                function onShouldBeVisibleChanged() {
                    contentContainer.animX = root.shouldBeVisible ? 0 : contentContainer.offsetX
                    contentContainer.animY = root.shouldBeVisible ? 0 : contentContainer.offsetY
                    contentContainer.scaleValue = root.shouldBeVisible ? 1.0 : root.animationScaleCollapsed
                }
            }

            Behavior on animX {
                MatusAnim {
                    duration: root.animationDuration
                    easing.bezierCurve: root.shouldBeVisible ? root.animationEnterCurve : root.animationExitCurve
                }
            }

            Behavior on animY {
                MatusAnim {
                    duration: root.animationDuration
                    easing.bezierCurve: root.shouldBeVisible ? root.animationEnterCurve : root.animationExitCurve
                }
            }

            Behavior on scaleValue {
                MatusAnim {
                    duration: root.animationDuration
                    easing.bezierCurve: root.shouldBeVisible ? root.animationEnterCurve : root.animationExitCurve
                }
            }

            MatusElevation {
                id: shadowSource
                width: parent.width
                height: parent.height
                opacity: contentWrapper.opacity
                scale: contentWrapper.scale
                x: contentWrapper.x
                y: contentWrapper.y
                targetRadius: Theme.cornerRadius
                targetColor: Theme.surfaceContainer
            }

            Item {
                id: contentWrapper
                anchors.centerIn: parent
                width: parent.width
                height: parent.height
                opacity: shouldBeVisible ? 1 : 0
                visible: opacity > 0
                scale: contentContainer.scaleValue
                x: contentContainer.animX + (parent.width - width) * (1 - contentContainer.scaleValue) * 0.5
                y: contentContainer.animY + (parent.height - height) * (1 - contentContainer.scaleValue) * 0.5

                Behavior on opacity {
                    MatusAnim {
                        duration: root.animationDuration
                        easing.bezierCurve: root.shouldBeVisible ? root.animationEnterCurve : root.animationExitCurve
                    }
                }

                Loader {
                    id: contentLoader
                    anchors.fill: parent
                    active: root._primeContent || shouldBeVisible || contentWindow.visible
                    asynchronous: false
                }
            }

            Rectangle {
                width: parent.width
                height: parent.height
                x: contentWrapper.x
                y: contentWrapper.y
                opacity: contentWrapper.opacity
                scale: contentWrapper.scale
                visible: contentWrapper.visible
                radius: Theme.cornerRadius
                antialiasing: true
                color: "transparent"
                border.color: Theme.outline
                border.width: 1
                z: 100
            }
        }

        Item {
            id: focusHelper
            parent: contentContainer
            anchors.fill: parent
            focus: true
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape) {
                    root.close()
                    event.accepted = true
                }
            }
        }
    }
}
