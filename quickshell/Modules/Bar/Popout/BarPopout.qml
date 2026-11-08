pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Animations

// Bar popout host: renders bar popout panels
Item {
    id: root

    // --- Public API ---
    enum PositionMode {
        Anchored,
        Sectioned,
        Centered,
        EdgeAnchoredTop
    }

    property int positionMode: BarPopout.PositionMode.Anchored
    property Item anchorWidget: null
    property var bar: MatusOverlays.barContent
    property string toggleWidgetId: ""
    property bool isOpen: false
    // Registry marker: MatusOverlays.activeOverlay consumers
    readonly property bool isPopout: true
    property int popupWidth: 380
    property int popupHeight: 500
    property int contentHeight: 400
    property bool connectedMode: MatusConfig.appearance.popoutMode === "connected"
    property bool fastOpen: false
    property alias contentRect: contentRect
    default property alias contentData: contentSlot.data

    // --- Anchoring & Layout State ---
    property string anchorSection: "right"
    readonly property Item effectiveAnchorWidget: {
        if (root.anchorWidget !== null)
            return root.anchorWidget
        if (root.positionMode === BarPopout.PositionMode.Anchored && root.toggleWidgetId !== "" && root.bar)
            return root.bar.getWidgetItem(root.toggleWidgetId)
        return null
    }
    readonly property bool isAnchored: root.effectiveAnchorWidget !== null
    readonly property string effectiveAnchorSection: {
        if (root.positionMode === BarPopout.PositionMode.Centered || root.isEdgeAnchored)
            return "middle"
        if (root.isAnchored) {
            if (root.isVertical && root.toggleWidgetId !== "" && root.bar)
                return bar.getSectionForWidget(toggleWidgetId)
            return "middle"
        }
        return root.anchorSection
    }
    readonly property bool isHugging: bar ? bar.isHugging : false
    readonly property bool isBottom: bar ? bar.isBottom : (MatusConfig.bar.position === "bottom")
    readonly property bool isVertical: bar ? bar.isVertical : false
    readonly property bool isLeftBar: bar ? bar.isLeftBar : false
    readonly property bool isRightBar: bar ? bar.isRightBar : false
    readonly property bool isEdgeAnchored: positionMode === BarPopout.PositionMode.EdgeAnchoredTop
    readonly property bool isSideOpen: isVertical && !isEdgeAnchored
    readonly property bool isDockedLeft: !isSideOpen && isHugging && isConnected && (isAnchored ? (popoutHost.x <= (bar ? bar.frameInset : 0) - shadowMargin + 1) : effectiveAnchorSection === "left")
    readonly property bool isDockedRight: !isSideOpen && isHugging && isConnected && (isAnchored ? (bar && bar.screen && popoutHost.x >= bar.screen.width - bar.frameInset - shadowMargin - popupWidth - roundedCornerRadius - 1) : effectiveAnchorSection === "right")
    readonly property bool isDockedTop: isSideOpen && isHugging && isConnected && (isAnchored ? (popoutHost.y <= (bar ? bar.frameInset : 0) - shadowMargin + 1) : effectiveAnchorSection === "left")
    readonly property bool isDockedBottom: isSideOpen && isHugging && isConnected && (isAnchored ? (bar && bar.screen && popoutHost.y >= bar.screen.height - bar.frameInset - shadowMargin - contentHeight - roundedCornerRadius - 1) : effectiveAnchorSection === "right")

    readonly property bool isRight: isHugging && !isDockedLeft && (isDockedRight || (!isAnchored && effectiveAnchorSection === "right"))
    readonly property bool isLeft: isHugging && (isDockedLeft || (!isAnchored && effectiveAnchorSection === "left"))
    readonly property bool isMiddle: !isLeft && !isRight
    readonly property bool isConnected: connectedMode && !(bar && bar.isIsolated && !isEdgeAnchored)
    readonly property int roundedCornerRadius: Theming.bulgeSize
    readonly property bool doubleRoundedCorners: root.isConnected && (!root.isHugging || (!root.isLeft && !root.isRight && !root.isDockedTop && !root.isDockedBottom))
    readonly property int connectionPadding: isConnected ? (doubleRoundedCorners ? root.roundedCornerRadius * 2 : root.roundedCornerRadius) : 0
    readonly property bool hasBottomCorner: isHugging && isConnected && (isRight || isLeft)
    readonly property int bottomCornerSize: hasBottomCorner ? roundedCornerRadius : 0
    readonly property bool hasSideCorner: isSideOpen && isHugging && isConnected && (isDockedTop || isDockedBottom || (!isAnchored && (effectiveAnchorSection === "left" || effectiveAnchorSection === "right")))
    readonly property int sideCornerSize: hasSideCorner ? roundedCornerRadius : 0

    // Frame tuck: exact-edge adjacency leaves both AA'd
    // So we tuck the popout 1px into the frame to avoid a 1px gap
    readonly property bool tuckLeft: hasBottomCorner && isLeft
    readonly property bool tuckRight: hasBottomCorner && isRight
    readonly property bool tuckTop: hasSideCorner && isDockedTop
    readonly property bool tuckBottom: hasSideCorner && isDockedBottom
    readonly property int overshootBuffer: (root.isConnected && MatusConfig.animation.overshootEnabled) ? MatusMotion.panelOvershootBuffer : 0
    readonly property int shadowMargin: 20

    // --- Animation State ---
    property real contentSpatialProgress: 0
    property var contentDuration: MatusMotion.durationDefaultSpatial

    // --- Local State ---
    property bool isPendingBarReveal: false
    property bool popupRegistered: false

    // --- Background Geometry (exposed for unified shellBackground) ---
    // Connected mode applies the 1px tuck: bg slides under the bar's edge
    // and, for hugging side sections, under the frame ring's inner edge.
    // Side-open pins the bar edge so the bg curtain grows from the bar on both sides
    readonly property real bgX: isSideOpen ? (isLeftBar ? (popoutHost.x + root.shadowMargin - (isConnected ? 1 : 0)) : (popoutHost.x + root.shadowMargin + popupWidth + (isConnected ? 1 : 0) - bgWidth)) : (popoutHost.x + root.shadowMargin - (tuckLeft ? 1 : 0))
    readonly property real bgY: isSideOpen ? (popoutHost.y + root.shadowMargin - (tuckTop ? 1 : 0)) : (root.isBottom ? (bar ? (root.isConnected ? (bar.barTopY + 1 - bgHeight) : (bar.barTopY - Theming.barPadding - bgHeight)) : 0) : (popoutHost.y + (isConnected ? -1 : root.shadowMargin)))
    readonly property real bgWidth: isSideOpen ? (Math.max(0, (popupWidth + sideCornerSize) * contentSpatialProgress) + (isConnected ? 1 : 0)) : (popupWidth + connectionPadding + ((tuckLeft || tuckRight) ? 1 : 0))
    readonly property real bgHeight: isSideOpen ? (contentHeight + connectionPadding + ((tuckTop || tuckBottom) ? 1 : 0)) : (Math.max(0, (contentHeight + bottomCornerSize) * contentSpatialProgress) + (isConnected ? 1 : 0))

    // Parallax pan contract
    property bool fixedMiddlePan: positionMode === BarPopout.PositionMode.Centered
    readonly property real parallaxPanX: {
        if (fixedMiddlePan && bar)
            return bar.width / 2
        return bgX + bgWidth / 2
    }

    signal closeRequested
    signal closeFinished

    // --- Functions ---
    function registerPopup() {
        if (!popupRegistered) {
            popupRegistered = true
            MatusOverlays.activePopups++
        }
    }

    function unregisterPopup() {
        if (popupRegistered) {
            popupRegistered = false
            MatusOverlays.activePopups = Math.max(0, MatusOverlays.activePopups - 1)
        }
    }

    function open() {
        // Never open over an active Polkit prompt: the auth input owns the
        // keyboard grab; a popout appearing mid-auth would steal keystrokes.
        if (MatusPolkitService.isActive || !bar || isOpen || isPendingBarReveal)
            return
        // Edge-anchored surfaces (vertical dashboard) anchor top-center on
        // their own
        if (!isEdgeAnchored && bar.effectiveAutoHide && bar.revealProgress < 1) {
            isPendingBarReveal = true
            MatusOverlays.pendingBarReveals++
            registerPopup()
            return
        }

        performOpen()
    }

    // Horizontal anchor math shared by performOpen and dynamic-width
    // re-anchoring. Resolves the popout's x from the bar silhouette, the
    // anchor section/widget, and the *current* popupWidth — safe to call
    // mid-resize-animation (used to keep a growing popout anchored and
    // clamped to the screen while its width morphs).
    function computeTargetX() {
        const screen = bar.screen
        if (!screen)
            return popoutHost.x
        if (isEdgeAnchored)
            return Math.round((screen.width - (popupWidth + connectionPadding + 2 * root.shadowMargin)) / 2)

        // Horizontal anchoring differs by bar silhouette:
        // - Hugging: the bar spans edge-to-edge, so popout is directly next to the frame inset
        // - Isolated float: panels align with the section islands
        // - Float free and waterdrop: the bar is centered, and the popout is centered abit to the left/right
        // to give more space as they now have two rounded corners next to the ClippingRectangle
        const isIsolated = bar.isIsolated
        const barLeft = !bar.isHugging ? ((bar.width - bar.barWidth) / 2) : bar.frameInset
        const sideMargin = isIsolated ? (bar.frameInset + bar.islandSideMargin + (bar.isConnectedIsolated ? Theming.barPadding : 0)) : (barLeft + Theming.barPadding)
        const safeFloatMargin = isIsolated ? (bar.frameInset + bar.islandSideMargin + MatusConfig.bar.floatRadius) : (barLeft + (bar.isWaterdrop ? bar.contentHeight / 2 : MatusConfig.bar.floatRadius))

        const targetMargin = root.isConnected ? (bar.isHugging ? barLeft : safeFloatMargin) : (sideMargin - root.overshootBuffer)

        if (root.isAnchored && root.effectiveAnchorWidget && root.effectiveAnchorWidget.QsWindow) {
            const widget = root.effectiveAnchorWidget
            const pos = widget.QsWindow.mapFromItem(widget, 0, 0)
            const widgetCenterX = pos.x + widget.width / 2
            const centerOffset = root.shadowMargin + (root.isConnected ? root.roundedCornerRadius : 0) + root.popupWidth / 2

            const calculatedLeft = widgetCenterX - centerOffset
            const limitLeft = targetMargin

            if (root.isHugging && root.isConnected) {
                const maxRightDocked = screen.width - limitLeft - root.shadowMargin - root.popupWidth - root.roundedCornerRadius
                const maxRightUndocked = screen.width - limitLeft - root.shadowMargin - root.popupWidth - 2 * root.roundedCornerRadius
                if (calculatedLeft >= maxRightUndocked)
                    return maxRightDocked
                return Math.max(limitLeft - root.shadowMargin, calculatedLeft)
            }

            const padding = root.isConnected ? root.connectionPadding : 0
            return Math.max(limitLeft - root.shadowMargin, Math.min(calculatedLeft, screen.width - limitLeft - root.shadowMargin - root.popupWidth - padding))
        }

        if (root.positionMode === BarPopout.PositionMode.Centered || root.effectiveAnchorSection === "middle") {
            const middleAnchor = bar.getSectionAnchorX("middle", root.popupWidth, root.isConnected ? root.roundedCornerRadius : root.overshootBuffer)
            return middleAnchor - root.shadowMargin
        }

        if (root.effectiveAnchorSection === "left")
            return targetMargin - root.shadowMargin
        if (root.effectiveAnchorSection === "right")
            return screen.width - (root.popupWidth + root.connectionPadding + 2 * root.shadowMargin) - (targetMargin - root.shadowMargin)

        const fallbackMiddle = bar.getSectionAnchorX("middle", root.popupWidth, root.isConnected ? root.roundedCornerRadius : root.overshootBuffer)
        return fallbackMiddle - root.shadowMargin
    }

    function computeTargetY() {
        if (!bar)
            return popoutHost.y
        if (isEdgeAnchored)
            return Math.round(isConnected ? bar.frameInset : (bar.frameInset + Theming.barPadding - root.shadowMargin))
        return Math.round(root.isBottom ? (root.isConnected ? (bar.barTopY - root.contentHeight) : (bar.barTopY - Theming.barPadding - root.contentHeight - root.shadowMargin)) : (root.isConnected ? bar.barBottomY : (bar.barBottomY + Theming.barPadding - root.shadowMargin)))
    }

    // Lateral twins of computeTargetX/Y: fixed X at the bar edge, section/wide Y along it.
    function computeTargetXVertical() {
        const screen = bar.screen
        if (!screen)
            return popoutHost.x
        const edge = isLeftBar ? bar.barRightX : bar.barLeftX
        return Math.round(isLeftBar ? (isConnected ? (edge - root.shadowMargin) : (edge + Theming.barPadding - root.shadowMargin)) : (edge - root.popupWidth - (isConnected ? root.shadowMargin : (root.shadowMargin + Theming.barPadding))))
    }

    function computeTargetYVertical() {
        const screen = bar.screen
        if (!screen)
            return popoutHost.y
        const isIsolated = bar.isIsolated
        const barTop = !bar.isHugging ? ((bar.height - bar.barLength) / 2) : bar.frameInset
        const sideMargin = isIsolated ? (bar.frameInset + bar.islandSideMargin + (bar.isConnectedIsolated ? Theming.barPadding : 0)) : (barTop + Theming.barPadding)
        const safeFloatMargin = isIsolated ? (bar.frameInset + bar.islandSideMargin + MatusConfig.bar.floatRadius) : (barTop + (bar.isWaterdrop ? bar.contentWidth / 2 : MatusConfig.bar.floatRadius))
        const targetMargin = root.isConnected ? (bar.isHugging ? barTop : safeFloatMargin) : (sideMargin - root.overshootBuffer)
        if (root.isAnchored && root.effectiveAnchorWidget && root.effectiveAnchorWidget.QsWindow) {
            const widget = root.effectiveAnchorWidget
            const pos = widget.QsWindow.mapFromItem(widget, 0, 0)
            const widgetCenterY = pos.y + widget.height / 2
            const centerOffset = root.shadowMargin + (root.isConnected ? root.roundedCornerRadius : 0) + root.contentHeight / 2
            const calculatedTop = widgetCenterY - centerOffset
            const limitTop = targetMargin
            if (root.isHugging && root.isConnected) {
                const maxBottomDocked = screen.height - limitTop - root.shadowMargin - root.contentHeight - root.roundedCornerRadius
                const maxBottomUndocked = screen.height - limitTop - root.shadowMargin - root.contentHeight - 2 * root.roundedCornerRadius
                if (calculatedTop >= maxBottomUndocked)
                    return maxBottomDocked
                return Math.max(limitTop - root.shadowMargin, calculatedTop)
            }
            const padding = root.isConnected ? root.connectionPadding : 0
            return Math.max(limitTop - root.shadowMargin, Math.min(calculatedTop, screen.height - limitTop - root.shadowMargin - root.contentHeight - padding))
        }
        if (root.positionMode === BarPopout.PositionMode.Centered || root.effectiveAnchorSection === "middle") {
            const middleAnchor = bar.getSectionAnchorY("middle", root.contentHeight, root.isConnected ? root.roundedCornerRadius : root.overshootBuffer)
            return middleAnchor - root.shadowMargin
        }
        if (root.effectiveAnchorSection === "left")
            return targetMargin - root.shadowMargin
        if (root.effectiveAnchorSection === "right")
            return screen.height - (root.contentHeight + root.connectionPadding + 2 * root.shadowMargin) - (targetMargin - root.shadowMargin)
        const fallbackMiddle = bar.getSectionAnchorY("middle", root.contentHeight, root.isConnected ? root.roundedCornerRadius : root.overshootBuffer)
        return fallbackMiddle - root.shadowMargin
    }

    function reanchor() {
        if (isOpen && popoutHost.visible && bar) {
            if (isSideOpen) {
                popoutHost.x = Math.round(computeTargetXVertical())
                popoutHost.y = Math.round(computeTargetYVertical())
            } else {
                popoutHost.x = Math.round(computeTargetX())
                popoutHost.y = computeTargetY()
            }
        }
    }

    function performOpen() {
        const screen = bar.screen
        if (!screen)
            return
        if (root.positionMode === BarPopout.PositionMode.Centered) {
            anchorSection = "middle"
        } else if (!root.isAnchored && toggleWidgetId !== "") {
            anchorSection = bar.getSectionForWidget(toggleWidgetId)
        }

        if (root.isSideOpen) {
            popoutHost.x = Math.round(computeTargetXVertical())
            popoutHost.y = Math.round(computeTargetYVertical())
        } else {
            popoutHost.x = Math.round(computeTargetX())
            popoutHost.y = computeTargetY()
        }

        registerPopup()

        clickScrim.visible = true
        popoutHost.visible = true
        isOpen = true

        Qt.callLater(() => {
            if (contentSlot.children.length > 0)
                contentSlot.children[0].forceActiveFocus()
            else
                contentHost.forceActiveFocus()
        })
    }

    function close() {
        if (isPendingBarReveal) {
            isPendingBarReveal = false
            MatusOverlays.pendingBarReveals = Math.max(0, MatusOverlays.pendingBarReveals - 1)
            unregisterPopup()
            return
        }
        isOpen = false
    }

    function toggle() {
        if (isPendingBarReveal) {
            close()
            return
        }
        isOpen ? close() : open()
    }

    // Called when the open/close slide animation finishes and completes teardown
    // if the popout ended closed.
    function finishSlide() {
        if (isOpen)
            return
        if (popoutHost.visible) {
            popoutHost.visible = false
            clickScrim.visible = false
            unregisterPopup()
        }
        if (MatusOverlays.activeOverlay === root) {
            MatusOverlays.activeOverlay = null
        }
        root.closeFinished()
    }

    Component.onDestruction: {
        if (isPendingBarReveal)
            MatusOverlays.pendingBarReveals = Math.max(0, MatusOverlays.pendingBarReveals - 1)
        unregisterPopup()
        if (MatusOverlays.activeOverlay === root)
            MatusOverlays.activeOverlay = null
    }

    anchors.fill: parent

    onPopupWidthChanged: root.reanchor()
    onPopupHeightChanged: root.reanchor()
    onContentHeightChanged: root.reanchor()
    onIsBottomChanged: root.reanchor()
    onIsVerticalChanged: root.reanchor()

    onIsOpenChanged: {
        if (isOpen) {
            // Anchored panels (tray popup, power profile) use faster duration open
            root.contentDuration = root.fastOpen ? MatusMotion.durationFastSpatial : MatusMotion.durationDefaultSpatial
            root.contentSpatialProgress = 1
            // Mutual exclusion: only one overlay open at a time. The outgoing
            // overlay animates closed while this one opens.
            if (MatusOverlays.activeOverlay && MatusOverlays.activeOverlay !== root)
                MatusOverlays.activeOverlay.close()
            MatusOverlays.activeOverlay = root
        } else {
            // Close is faster
            root.contentDuration = MatusMotion.durationFastSpatial
            root.contentSpatialProgress = 0
        }
    }

    Connections {
        function onRevealProgressChanged() {
            if (root.isPendingBarReveal && root.bar.revealProgress >= 1) {
                root.isPendingBarReveal = false
                MatusOverlays.pendingBarReveals = Math.max(0, MatusOverlays.pendingBarReveals - 1)
                root.performOpen()
            }
        }

        target: root.bar
        ignoreUnknownSignals: true
    }

    // --- Child Objects ---

    // Background scrim: for click-outside catcher
    Item {
        id: clickScrim

        visible: false
        anchors.fill: parent
        anchors.topMargin: root.isSideOpen ? 0 : (!root.isBottom && root.bar && !root.isEdgeAnchored ? root.bar.barBottomY : 0)
        anchors.bottomMargin: root.isSideOpen ? 0 : (root.isBottom && root.bar && root.bar.screen ? (root.bar.screen.height - root.bar.barTopY) : 0)
        anchors.leftMargin: root.isSideOpen && root.isLeftBar && root.bar ? root.bar.barRightX : 0
        anchors.rightMargin: root.isSideOpen && root.isRightBar && root.bar && root.bar.screen ? (root.bar.screen.width - root.bar.barLeftX) : 0

        MouseArea {
            anchors.fill: parent
            onClicked: root.closeRequested()
        }
    }

    Item {
        id: popoutHost

        visible: false
        width: root.popupWidth + root.connectionPadding + 2 * root.shadowMargin
        height: (root.isVertical ? root.popupHeight : (root.isBottom ? root.contentHeight : root.popupHeight)) + 2 * root.shadowMargin

        Item {
            id: contentHost

            anchors.fill: parent
            focus: true

            Keys.onEscapePressed: event => {
                root.closeRequested()
                event.accepted = true
            }

            Item {
                id: animatedWrapper

                x: root.isSideOpen ? (root.isLeftBar ? root.shadowMargin : (root.shadowMargin + root.popupWidth * (1 - root.contentSpatialProgress))) : root.shadowMargin
                y: root.isSideOpen ? root.shadowMargin : (root.isBottom ? ((root.isConnected ? 0 : root.shadowMargin) + root.contentHeight * (1 - root.contentSpatialProgress)) : (root.isConnected ? 0 : root.shadowMargin))
                width: root.isSideOpen ? Math.max(0, root.popupWidth * root.contentSpatialProgress) : root.popupWidth + root.connectionPadding
                height: root.isSideOpen ? Math.max(0, root.contentHeight + root.connectionPadding) : Math.max(0, root.contentHeight * root.contentSpatialProgress)

                // Consume clicks inside the card and return focus to the wrapper.
                // hoverEnabled turns this into a full-card hover sink: every hover
                // pass inside the popout then finds a hoverable leaf, keeping the
                // delivery agent's hoveredLeafItemFound true. Without it, detail
                // rows appearing under a stationary cursor (cursor resting on the
                // expand chevron) trigger MouseArea's ItemVisibleHasChanged hover
                // synthesis, which stamps an epoch-SECONDS timestamp and
                // permanently poisons the pointing device's velocity tracker —
                // killing flick momentum shell-wide until restart.
                // See .agents/docs/constraints/gotchas.md §14
                // CRAZY QT BUG WHO WOULDA THOUGHT :>>
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true // DONT REMOVE THIS, SEE COMMENT ABOVE
                    onClicked: function (event) {
                        contentHost.forceActiveFocus()
                        event.accepted = true
                    }
                }

                Item {
                    id: contentRect

                    visible: false
                }

                Item {
                    id: contentClip

                    x: root.isSideOpen ? 0 : (root.isConnected && (root.isRight || root.doubleRoundedCorners) ? root.roundedCornerRadius : 0)
                    y: root.isSideOpen ? (root.isConnected && (root.isDockedBottom || root.doubleRoundedCorners) ? root.roundedCornerRadius : 0) : 0
                    width: root.isSideOpen ? Math.max(0, root.popupWidth * root.contentSpatialProgress) : root.popupWidth
                    height: root.isSideOpen ? root.contentHeight : Math.max(0, root.contentHeight * root.contentSpatialProgress)
                    clip: true

                    // Sliding content host, frosted mid-slide (arrives
                    // frosted and sharpens on open, frosts out on close)
                    FrostMorph {
                        id: contentSlot

                        progress: root.contentSpatialProgress
                        blurMax: 12

                        width: root.popupWidth
                        height: root.contentHeight
                        x: root.isSideOpen ? (root.isLeftBar ? (-root.popupWidth * (1 - root.contentSpatialProgress)) : 0) : 0
                        y: (root.isSideOpen || root.isBottom) ? 0 : (-root.contentHeight * (1 - root.contentSpatialProgress))
                        opacity: root.isOpen ? 1 : root.contentSpatialProgress
                        visible: opacity > 0
                    }
                }
            }

            MouseArea {
                anchors.top: animatedWrapper.bottom
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                visible: !root.isBottom && !root.isSideOpen
                onClicked: root.closeRequested()
            }

            MouseArea {
                visible: root.isSideOpen
                x: root.isLeftBar ? (animatedWrapper.x + animatedWrapper.width) : 0
                width: root.isLeftBar ? (parent.width - animatedWrapper.x - animatedWrapper.width) : animatedWrapper.x
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                onClicked: root.closeRequested()
            }
        }
    }

    // Dynamic outer size: popouts may rebind popupWidth/popupHeight while open
    // (e.g. dashboard view switches) — the host morphs around the new size
    // contentHeight is deliberately NOT animated: consumers with dynamic
    // content height (ControlCenter details) already animate from inside and
    // the values bubble up through plain bindings (motion doc §3.1 — single
    // animation source). Stays enabled while open or while the close fade is
    // still running (contentSpatialProgress > 0) so a mid-morph close settles
    // under the fade instead of snapping; fully-closed changes snap and
    // performOpen anchors against a settled width.

    // These uses MatusMotion directly because of conditional
    Behavior on popupWidth {
        enabled: root.isOpen || root.contentSpatialProgress > 0

        NumberAnimation {
            duration: MatusMotion.durationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveStandard
        }
    }

    Behavior on popupHeight {
        enabled: root.isOpen || root.contentSpatialProgress > 0

        NumberAnimation {
            duration: MatusMotion.durationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveStandard
        }
    }

    Behavior on contentSpatialProgress {
        // dont use MatusAnim here
        NumberAnimation {
            duration: root.contentDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveDefaultSpatial
            onRunningChanged: {
                if (!running) {
                    root.finishSlide()
                }
            }
        }
    }
}
