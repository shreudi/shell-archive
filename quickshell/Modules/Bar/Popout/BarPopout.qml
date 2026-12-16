pragma ComponentBehavior: Bound

import "../../../Components/Animations/BlobJelly.js" as BlobJelly
import QtQuick
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Modules.Bar

// Bar popout host: renders bar popout panels
Item {
    id: root

    enum PositionMode {
        Anchored,
        Sectioned,
        Centered,
        EdgeAnchoredTop,
        SideOpen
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
    property real floatHeroHeight: 0
    property bool floatScaleSync: false
    property bool connectedMode: MatusConfig.appearance.popoutMode === "connected"
    property alias contentRect: contentRect
    default property alias contentData: contentSlot.data
    readonly property real effectiveFloatHeroHeight: root.floatHeroHeight > 0 ? Math.min(root.contentHeight, root.floatHeroHeight) : Math.min(root.contentHeight, Math.round(root.contentHeight * 0.45))
    readonly property real floatOffsetX: root.isSideOpen ? (root.barEdge === BarGeometry.Edge.Start ? -root._floatSlideDist : root._floatSlideDist) : 0
    readonly property real floatOffsetY: root.isSideOpen ? 0 : (root._isBottomBar ? root._floatSlideDist : -root._floatSlideDist)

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
            if (root.barOrientation === BarGeometry.Orientation.Vertical && root.toggleWidgetId !== "" && root.bar)
                return bar.getSectionForWidget(toggleWidgetId)
            return "middle"
        }
        return root.anchorSection
    }
    readonly property bool isHugging: bar ? bar.geometry.isHugging : false
    // Bar edge as geometry Orientation/Edge.
    // MatusConfig fallback keeps the null-bar edge cases working.
    readonly property int barOrientation: bar && bar.geometry ? bar.geometry.orientation : ((MatusConfig.bar.position === "left" || MatusConfig.bar.position === "right") ? BarGeometry.Orientation.Vertical : BarGeometry.Orientation.Horizontal)
    readonly property int barEdge: bar && bar.geometry ? bar.geometry.edge : ((MatusConfig.bar.position === "bottom" || MatusConfig.bar.position === "right") ? BarGeometry.Edge.End : BarGeometry.Edge.Start)
    // Canonical positionMode projections (like geometry.isVertical for orientation): vertical bars are side-open by default.
    readonly property bool isEdgeAnchored: positionMode === BarPopout.PositionMode.EdgeAnchoredTop
    readonly property bool isSideOpen: positionMode === BarPopout.PositionMode.SideOpen || (barOrientation === BarGeometry.Orientation.Vertical && !isEdgeAnchored)
    // Resolved blob growth edge — the docked edge the popout pins to. Derived
    // here so the background geometry and the resize matrix share one source.
    readonly property int growthEdge: isSideOpen ? ((barOrientation === BarGeometry.Orientation.Vertical && barEdge === BarGeometry.Edge.Start) ? BarGeometry.Edge.Start : BarGeometry.Edge.End) : ((barOrientation === BarGeometry.Orientation.Horizontal && barEdge === BarGeometry.Edge.End) ? BarGeometry.Edge.End : BarGeometry.Edge.Start)
    readonly property bool isDockedLeft: !isSideOpen && isHugging && isConnected && (isAnchored ? (popoutHost.x <= (bar && bar.geometry ? bar.geometry.frameInset : 0) - shadowMargin) : effectiveAnchorSection === "left")
    readonly property bool isDockedRight: !isSideOpen && isHugging && isConnected && (isAnchored ? (bar && bar.screen && popoutHost.x >= bar.screen.width - bar.geometry.frameInset - shadowMargin - popupWidth - roundedCornerRadius) : effectiveAnchorSection === "right")
    readonly property bool isDockedTop: isSideOpen && isHugging && isConnected && (isAnchored ? (popoutHost.y <= (bar && bar.geometry ? bar.geometry.frameInset : 0) - shadowMargin) : effectiveAnchorSection === "left")
    readonly property bool isDockedBottom: isSideOpen && isHugging && isConnected && (isAnchored ? (bar && bar.screen && popoutHost.y >= bar.screen.height - bar.geometry.frameInset - shadowMargin - contentHeight - roundedCornerRadius) : effectiveAnchorSection === "right")

    readonly property bool isRight: isHugging && !isDockedLeft && (isDockedRight || (!isAnchored && effectiveAnchorSection === "right"))
    readonly property bool isLeft: isHugging && (isDockedLeft || (!isAnchored && effectiveAnchorSection === "left"))
    readonly property bool isMiddle: !isLeft && !isRight
    readonly property bool isConnected: connectedMode && !(bar && bar.geometry.isIsolated && !isEdgeAnchored)
    readonly property int roundedCornerRadius: Theming.bulgeSize
    readonly property bool doubleRoundedCorners: root.isConnected && (!root.isHugging || (!root.isLeft && !root.isRight && !root.isDockedTop && !root.isDockedBottom))
    readonly property int connectionPadding: isConnected ? (doubleRoundedCorners ? root.roundedCornerRadius * 2 : root.roundedCornerRadius) : 0
    readonly property bool hasBottomCorner: isHugging && isConnected && (isRight || isLeft)
    readonly property int bottomCornerSize: hasBottomCorner ? roundedCornerRadius : 0
    readonly property bool hasSideCorner: isSideOpen && isHugging && isConnected && (isDockedTop || isDockedBottom || (!isAnchored && (effectiveAnchorSection === "left" || effectiveAnchorSection === "right")))
    readonly property int sideCornerSize: hasSideCorner ? roundedCornerRadius : 0

    readonly property int overshootBuffer: (root.isConnected && MatusConfig.animation.overshootEnabled) ? MatusMotion.panelOvershootBuffer : 0
    readonly property int shadowMargin: 20

    // Per-axis resize wobble: the Behaviour-driven width/height changes
    // (dashboard views, tray menus) ride their own springs. Springs live
    // per-popout, so switching popouts or closed-state snaps never show one.
    readonly property var _resizeMatrix: {
        if (resizeWidthJelly.stretch === 1 && resizeHeightJelly.stretch === 1)
            return Qt.matrix4x4()
        const atStart = root.growthEdge === BarGeometry.Edge.Start
        return resizeHeightJelly.matrixFor(root.popupWidth, root.popupHeight, true, atStart, root.isSideOpen).times(resizeWidthJelly.matrixFor(root.popupWidth, root.popupHeight, false, atStart))
    }
    property real contentSpatialProgress: 0
    property var contentDuration: MatusMotion.durationDefaultSpatial
    property var _contentCurve: MatusMotion.curveDefaultSpatial
    readonly property bool compressJelly: !root.isSideOpen && root.growthEdge === BarGeometry.Edge.Start
    // Jelly outputs: blobJelly drives the waterdrop-style reveal/hide squash &
    // stretch; closeSurface drives the frame/bar dent slap on close.
    readonly property real _acrossExtent: root.isConnected ? root.acrossExtentFor(root.isSideOpen ? root.popupWidth : root.contentHeight) : 0
    readonly property real stretch: blobJelly.stretch
    readonly property var dent: closeSurface.dent
    readonly property var deformMatrix: {
        if (!root.isConnected)
            return root.isOpen ? root._resizeMatrix : Qt.matrix4x4()
        if (root.stretch !== 1)
            return blobJelly.matrixFor(root.popupWidth, root.contentHeight, !root.isSideOpen, root.growthEdge === BarGeometry.Edge.Start, root.compressJelly)
        // Resize wobble rides while open; identity when closed or at rest.
        return root.isOpen ? root._resizeMatrix : Qt.matrix4x4()
    }

    property bool isPendingBarReveal: false
    property bool popupRegistered: false

    // Background geometry, consumed by the unified shell background.
    // Field geometry meets the bar and frame exactly; the SDF union handles their join.
    readonly property real bgX: isSideOpen ? ((root.barOrientation === BarGeometry.Orientation.Vertical && root.barEdge === BarGeometry.Edge.Start) ? (popoutHost.x + root.shadowMargin) : (popoutHost.x + root.shadowMargin + popupWidth - bgWidth)) : (popoutHost.x + root.shadowMargin + (!root.isConnected && (!root.isOpen || root.floatScaleSync) ? (root.popupWidth - root.bgWidth) / 2 : 0))
    readonly property real bgY: isSideOpen ? (popoutHost.y + root.shadowMargin) : ((root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End) ? (bar ? (root.isConnected ? (bar.geometry.startPos - bgHeight) : (bar.geometry.startPos - Theming.barPadding - bgHeight)) : 0) : (popoutHost.y + (isConnected ? 0 : root.shadowMargin)))
    readonly property real bgWidth: !root.isConnected ? (root.isOpen ? (root.floatScaleSync ? root.popupWidth * root._floatOpenScale : root.popupWidth) : root.popupWidth * root._floatCloseScale) : (isSideOpen ? (popupWidth + sideCornerSize) * contentSpatialProgress : (popupWidth + connectionPadding))
    readonly property real bgHeight: !root.isConnected ? (root.isOpen ? (root.floatScaleSync ? root.contentHeight * root._floatOpenScale : (root.effectiveFloatHeroHeight + (root.contentHeight - root.effectiveFloatHeroHeight) * root.contentSpatialProgress)) : (root.contentHeight * root.contentSpatialProgress)) : (isSideOpen ? (contentHeight + connectionPadding) : (contentHeight + bottomCornerSize) * contentSpatialProgress)

    // Parallax pan contract
    property bool fixedMiddlePan: positionMode === BarPopout.PositionMode.Centered
    readonly property real parallaxPanX: {
        if (fixedMiddlePan && bar)
            return bar.width / 2
        return bgX + bgWidth / 2
    }

    property bool _teardownPending: false
    readonly property real _floatSlideDist: 35 * Theming.paddingMultiplier * (1 - root.contentSpatialProgress)
    readonly property bool _isBottomBar: !root.isEdgeAnchored && !root.isSideOpen && root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End
    readonly property real _floatOpenRamp: Math.max(0, Math.min(1, (root.contentSpatialProgress - 0.35) / 0.65))
    readonly property real _floatOpenScale: 0.94 + 0.06 * root._floatOpenRamp
    readonly property real _floatOpenInwardSettle: 16 * Theming.paddingMultiplier * (1 - root._floatOpenRamp)
    readonly property real _floatCloseScale: Math.max(0, Math.min(1, root.bgHeight / Math.max(1, root.contentHeight)))
    readonly property real _floatOriginX: root.isSideOpen ? (root.barEdge === BarGeometry.Edge.Start ? 0 : contentSlot.width) : contentSlot.width / 2
    readonly property real _floatOriginY: root.isSideOpen ? 0 : ((root._isBottomBar && !(root.isOpen && root.floatScaleSync)) ? contentSlot.height : 0)

    signal closeRequested
    signal closeFinished

    function acrossExtentFor(extent) {
        return root.isOpen ? BlobJelly.jellyExtent(extent, root.roundedCornerRadius, root.contentSpatialProgress) : extent * Math.max(0, root.contentSpatialProgress)
    }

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
        // Never open during edit mode or over an active Polkit prompt: the auth input
        // owns the keyboard grab; a popout appearing mid-auth would steal keystrokes.
        if (MatusEditMode.presented || MatusPolkitService.isActive || !bar || isOpen || isPendingBarReveal)
            return
        // Edge-anchored surfaces (vertical dashboard) anchor top-center on
        // their own
        if (!isEdgeAnchored && bar.state.effectiveAutoHide && bar.state.revealProgress < 1) {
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
    // Unified anchoring. Along axis runs parallel to the bar (X horizontal,
    // Y side-open); across axis runs perpendicular to it. An explicit mode
    // replaces the orientation derivation from Phase 5.
    // The margin semantics below are copied from the former twin functions
    // and must not change without a visual regression test.
    function panelAlongSize() {
        return isSideOpen ? contentHeight : popupWidth
    }

    function barAlongSize() {
        return isSideOpen ? bar.geometry.barRect.height : bar.geometry.barRect.width
    }

    function windowAlongSize() {
        return isSideOpen ? bar.screen.height : bar.screen.width
    }

    function targetMargin() {
        const isIsolated = bar.geometry.isIsolated
        const barStart = !bar.geometry.isHugging ? ((windowAlongSize() - barAlongSize()) / 2) : bar.geometry.frameInset
        const sideMargin = isIsolated ? (bar.geometry.frameInset + bar.geometry.sectionIslandSideMargin + (bar.geometry.isConnectedIsolated ? Theming.barPadding : 0)) : (barStart + Theming.barPadding)
        const safeFloatMargin = isIsolated ? (bar.geometry.frameInset + bar.geometry.sectionIslandSideMargin + MatusConfig.bar.floatRadius) : (barStart + (bar.geometry.isWaterdrop ? bar.geometry.thickness / 2 : MatusConfig.bar.floatRadius))
        return root.isConnected ? (bar.geometry.isHugging ? barStart : safeFloatMargin) : (sideMargin - root.overshootBuffer)
    }

    // Along-axis position. Widget-anchored clamps to targetMargin; section
    // fallback uses the unified geometry anchor (no X/Y twins).
    function targetAlong() {
        const screen = bar.screen
        if (isEdgeAnchored)
            return Math.round((screen.width - (popupWidth + connectionPadding + 2 * root.shadowMargin)) / 2)

        const limit = targetMargin()
        if (root.isAnchored && root.effectiveAnchorWidget && root.effectiveAnchorWidget.QsWindow) {
            const widget = root.effectiveAnchorWidget
            const pos = widget.QsWindow.mapFromItem(widget, 0, 0)
            const center = isSideOpen ? (pos.y + widget.height / 2) : (pos.x + widget.width / 2)
            const offset = root.shadowMargin + (root.isConnected ? root.roundedCornerRadius : 0) + panelAlongSize() / 2
            const calculated = center - offset

            if (root.isHugging && root.isConnected) {
                const maxDocked = windowAlongSize() - limit - root.shadowMargin - panelAlongSize() - root.roundedCornerRadius
                const maxUndocked = windowAlongSize() - limit - root.shadowMargin - panelAlongSize() - 2 * root.roundedCornerRadius
                if (calculated >= maxUndocked)
                    return maxDocked
                return Math.max(limit - root.shadowMargin, calculated)
            }

            const padding = root.isConnected ? root.connectionPadding : 0
            return Math.max(limit - root.shadowMargin, Math.min(calculated, windowAlongSize() - limit - root.shadowMargin - panelAlongSize() - padding))
        }

        if (root.positionMode === BarPopout.PositionMode.Centered || root.effectiveAnchorSection === "middle") {
            // getSectionAnchorX was a 1-line anchorFor wrapper; both branches are anchorFor now.
            const anchored = bar.geometry.anchorFor("middle", panelAlongSize(), root.isConnected ? root.roundedCornerRadius : root.overshootBuffer)
            return anchored - root.shadowMargin
        }

        if (root.effectiveAnchorSection === "left")
            return limit - root.shadowMargin
        if (root.effectiveAnchorSection === "right")
            return windowAlongSize() - (panelAlongSize() + root.connectionPadding + 2 * root.shadowMargin) - (limit - root.shadowMargin)

        const fallback = bar.geometry.anchorFor("middle", panelAlongSize(), root.isConnected ? root.roundedCornerRadius : root.overshootBuffer)
        return fallback - root.shadowMargin
    }

    // Across-axis position. Side-open pins the bar edge; horizontal uses the
    // bar's top/bottom edge Y.
    function targetAcross() {
        if (isSideOpen) {
            const edge = (root.barOrientation === BarGeometry.Orientation.Vertical && root.barEdge === BarGeometry.Edge.Start) ? bar.geometry.endPos : bar.geometry.startPos
            return Math.round((root.barOrientation === BarGeometry.Orientation.Vertical && root.barEdge === BarGeometry.Edge.Start) ? (isConnected ? (edge - root.shadowMargin) : (edge + Theming.barPadding - root.shadowMargin)) : (edge - popupWidth - (isConnected ? root.shadowMargin : (root.shadowMargin + Theming.barPadding))))
        }
        if (isEdgeAnchored)
            return Math.round(isConnected ? bar.geometry.frameInset : (bar.geometry.frameInset + Theming.barPadding - root.shadowMargin))
        return Math.round((root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End) ? (root.isConnected ? (bar.geometry.startPos - root.contentHeight) : (bar.geometry.startPos - Theming.barPadding - root.contentHeight - root.shadowMargin)) : (root.isConnected ? bar.geometry.endPos : (bar.geometry.endPos + Theming.barPadding - root.shadowMargin)))
    }

    function computeTargetX() {
        if (!bar)
            return popoutHost.x
        return isSideOpen ? targetAcross() : targetAlong()
    }

    function computeTargetY() {
        if (!bar)
            return popoutHost.y
        return isSideOpen ? targetAlong() : targetAcross()
    }

    function reanchor() {
        if (isOpen && popoutHost.visible && bar) {
            popoutHost.x = Math.round(computeTargetX())
            popoutHost.y = Math.round(computeTargetY())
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

        popoutHost.x = Math.round(computeTargetX())
        popoutHost.y = Math.round(computeTargetY())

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
        if (!isOpen)
            return
        MatusSoundService.playPanel(false)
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
        root._teardownPending = true
        root.completeCloseTeardown()
    }

    function completeCloseTeardown() {
        if (!root._teardownPending || closeSurface.active)
            return
        MatusOverlays.removeVisibleOverlay(root)
        if (MatusOverlays.activeOverlay === root) {
            MatusOverlays.activeOverlay = null
        }
        root._teardownPending = false
        root.closeFinished()
    }

    Component.onDestruction: {
        if (isPendingBarReveal)
            MatusOverlays.pendingBarReveals = Math.max(0, MatusOverlays.pendingBarReveals - 1)
        unregisterPopup()
        MatusOverlays.removeVisibleOverlay(root)
        if (MatusOverlays.activeOverlay === root)
            MatusOverlays.activeOverlay = null
    }

    anchors.fill: parent

    onAnchorWidgetChanged: root.reanchor()
    onPopupWidthChanged: root.reanchor()
    onPopupHeightChanged: root.reanchor()
    onContentHeightChanged: root.reanchor()

    onIsOpenChanged: {
        if (isOpen) {
            root._teardownPending = false
            MatusOverlays.addVisibleOverlay(root)
            // Restores the default the close path overrode with durationFastSpatial
            root.contentDuration = root.isConnected ? MatusMotion.durationDefaultSpatial : MatusMotion.durationMedium4
            root._contentCurve = root.isConnected ? MatusMotion.curveDefaultSpatial : MatusMotion.curveEmphasizedDecel
            root.contentSpatialProgress = 1
            // Mutual exclusion: only one overlay open at a time. The outgoing
            // overlay animates closed while this one opens.
            if (MatusOverlays.activeOverlay && MatusOverlays.activeOverlay !== root)
                MatusOverlays.activeOverlay.close()
            MatusOverlays.activeOverlay = root
        } else {
            // Connected close matches the bar waterdrop hide tokens; float closes with Medium3.
            root.contentDuration = root.isConnected ? MatusMotion.durationDefaultSpatial : MatusMotion.durationMedium3
            root._contentCurve = root.isConnected ? MatusMotion.curveDefaultSpatial : MatusMotion.curveEmphasizedAccel
            root.contentSpatialProgress = 0
        }
    }

    // Bar position flips re-anchor an open popout;
    // geometry owns orientation/edge so the bar bools are gone.
    Connections {
        function onOrientationChanged() {
            root.reanchor()
        }

        function onEdgeChanged() {
            root.reanchor()
        }

        target: root.bar && root.bar.geometry ? root.bar.geometry : null
    }

    Connections {
        function onRevealProgressChanged() {
            if (root.isPendingBarReveal && root.bar.state.revealProgress >= 1) {
                root.isPendingBarReveal = false
                MatusOverlays.pendingBarReveals = Math.max(0, MatusOverlays.pendingBarReveals - 1)
                root.performOpen()
            }
        }

        target: root.bar && root.bar.state ? root.bar.state : null
    }

    // Blob reveal/hide spring: matches BarFieldShapes.pillJelly (waterdrop recipe).
    MatusNotchJelly {
        id: blobJelly

        source: root._acrossExtent
    }

    // Close slap: driven over the final 15% of the close and gated until the
    // popout finishes collapsing (_acrossExtent <= 0), matching DrawerBackground.
    MatusJellySurface {
        id: closeSurface

        source: BlobJelly.closeDrive(root.isOpen, root.contentSpatialProgress)
        driveGated: true
        // Top-edge popouts only slap a real frame band; there is no float pill to dent.
        dentEnabled: root.isConnected && !root.isOpen && root._acrossExtent <= 0 && (MatusConfig.bar.mode === "connected" || (!root.isEdgeAnchored && root.bar && root.bar.geometry && root.bar.geometry.isFloatFree))
        dentX: root.isSideOpen ? (root.barEdge === BarGeometry.Edge.Start ? root.bgX : root.bgX + root.bgWidth) : root.bgX + root.bgWidth / 2
        dentY: root.isSideOpen ? root.bgY + root.bgHeight / 2 : (root.growthEdge === BarGeometry.Edge.Start ? root.bgY : root.bgY + root.bgHeight)
        dentReach: root.isSideOpen ? root.contentHeight / 2 : root.popupWidth / 2
        dentThickness: MatusConfig.bar.connectedFrameThickness * ((root.bar && root.bar.geometry ? root.bar.geometry.isWaterdrop : false) ? 2 : 1)
        separateDentSpring: true

        onActiveChanged: {
            if (root._teardownPending && !closeSurface.active)
                root.completeCloseTeardown()
        }
    }

    // Resize springs: gentle preview-class gain — the sizes animate via the
    // Behaviour tweens, the springs only add the settle wobble on top.
    MatusJelly {
        id: resizeWidthJelly

        source: root.popupWidth
        gain: 0.01
    }

    MatusJelly {
        id: resizeHeightJelly

        source: root.popupHeight
        gain: 0.01
    }

    // Background scrim: for click-outside catcher
    Item {
        id: clickScrim

        visible: false
        anchors.fill: parent
        anchors.topMargin: root.isSideOpen ? 0 : (!(root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End) && root.bar && !root.isEdgeAnchored ? root.bar.geometry.endPos : 0)
        anchors.bottomMargin: root.isSideOpen ? 0 : ((root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End) && root.bar && root.bar.screen ? (root.bar.screen.height - root.bar.geometry.startPos) : 0)
        anchors.leftMargin: root.isSideOpen && (root.barOrientation === BarGeometry.Orientation.Vertical && root.barEdge === BarGeometry.Edge.Start) && root.bar ? root.bar.geometry.endPos : 0
        anchors.rightMargin: root.isSideOpen && (root.barOrientation === BarGeometry.Orientation.Vertical && root.barEdge === BarGeometry.Edge.End) && root.bar && root.bar.screen ? (root.bar.screen.width - root.bar.geometry.startPos) : 0

        MouseArea {
            anchors.fill: parent
            onClicked: root.closeRequested()
        }
    }

    Item {
        id: popoutHost

        visible: false
        width: root.popupWidth + root.connectionPadding + 2 * root.shadowMargin
        height: ((root.isSideOpen || (root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End)) ? root.contentHeight : root.popupHeight) + 2 * root.shadowMargin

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

                x: !root.isConnected ? (root.floatScaleSync && root.isOpen && !root.isSideOpen ? (root.shadowMargin + (root.popupWidth - root.bgWidth) / 2) : root.shadowMargin) : (root.isSideOpen ? ((root.barOrientation === BarGeometry.Orientation.Vertical && root.barEdge === BarGeometry.Edge.Start) ? root.shadowMargin : (root.shadowMargin + root.popupWidth * (1 - root.contentSpatialProgress))) : root.shadowMargin)
                y: !root.isConnected ? (root._isBottomBar ? (root.shadowMargin + Math.max(0, root.contentHeight - root.bgHeight)) : root.shadowMargin) : (root.isSideOpen ? root.shadowMargin : ((root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End) ? ((root.isConnected ? 0 : root.shadowMargin) + root.contentHeight * (1 - root.contentSpatialProgress)) : (root.isConnected ? 0 : root.shadowMargin)))
                width: !root.isConnected ? root.popupWidth : (root.isSideOpen ? Math.max(0, root.popupWidth * root.contentSpatialProgress) : root.popupWidth + root.connectionPadding)
                height: !root.isConnected ? Math.max(0, root.bgHeight) : (root.isSideOpen ? Math.max(0, root.contentHeight + root.connectionPadding) : Math.max(0, root.contentHeight * root.contentSpatialProgress))

                transform: Translate {
                    x: root.isConnected ? 0 : root.floatOffsetX
                    y: root.isConnected ? 0 : root.floatOffsetY
                }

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
                    width: !root.isConnected ? root.popupWidth : (root.isSideOpen ? Math.max(0, root.popupWidth * root.contentSpatialProgress) : root.popupWidth)
                    height: !root.isConnected ? Math.max(0, root.bgHeight) : (root.isSideOpen ? root.contentHeight : Math.max(0, root.contentHeight * root.contentSpatialProgress))
                    clip: root.isConnected || (!root.isOpen && root.contentSpatialProgress < 1)

                    // Sliding content host, frosted mid-slide (arrives
                    // frosted and sharpens on open, frosts out on close)
                    FrostMorph {
                        id: contentSlot

                        transform: [
                            Matrix4x4 {
                                matrix: root.deformMatrix
                            },
                            Scale {
                                origin.x: (root.floatScaleSync && root.isOpen && !root.isSideOpen) ? 0 : root._floatOriginX
                                origin.y: root._floatOriginY
                                xScale: root.isConnected ? 1 : (root.isOpen ? root._floatOpenScale : root._floatCloseScale)
                                yScale: root.isConnected ? 1 : (root.isOpen ? root._floatOpenScale : root._floatCloseScale)
                            },
                            Translate {
                                x: (!root.isConnected && root.isOpen && !root.floatScaleSync && root.isSideOpen) ? (root.barEdge === BarGeometry.Edge.Start ? -root._floatOpenInwardSettle : root._floatOpenInwardSettle) : 0
                                y: (!root.isConnected && root.isOpen && !root.floatScaleSync && !root.isSideOpen) ? (root._isBottomBar ? root._floatOpenInwardSettle : -root._floatOpenInwardSettle) : 0
                            }
                        ]

                        progress: root.isConnected ? root.contentSpatialProgress : 1
                        blurMax: 12

                        width: root.popupWidth
                        height: root.contentHeight
                        x: root.isConnected ? (root.isSideOpen ? ((root.barOrientation === BarGeometry.Orientation.Vertical && root.barEdge === BarGeometry.Edge.Start) ? (-root.popupWidth * (1 - root.contentSpatialProgress)) : 0) : 0) : 0
                        y: root.isConnected ? ((root.isSideOpen || (root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End)) ? 0 : (-root.contentHeight * (1 - root.contentSpatialProgress))) : 0
                        opacity: root.isConnected ? (root.isOpen ? 1 : root.contentSpatialProgress) : (root.isOpen ? root._floatOpenRamp : root._floatCloseScale * root.contentSpatialProgress)
                        visible: opacity > 0
                    }
                }
            }

            MouseArea {
                anchors.top: animatedWrapper.bottom
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                visible: !(root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End) && !root.isSideOpen
                onClicked: root.closeRequested()
            }

            MouseArea {
                visible: root.isSideOpen
                x: (root.barOrientation === BarGeometry.Orientation.Vertical && root.barEdge === BarGeometry.Edge.Start) ? (animatedWrapper.x + animatedWrapper.width) : 0
                width: (root.barOrientation === BarGeometry.Orientation.Vertical && root.barEdge === BarGeometry.Edge.Start) ? (parent.width - animatedWrapper.x - animatedWrapper.width) : animatedWrapper.x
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
            duration: MatusMotion.durationDefaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveDefaultSpatial
        }
    }

    Behavior on contentSpatialProgress {
        // dont use MatusAnim here
        NumberAnimation {
            duration: root.contentDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root._contentCurve
            onRunningChanged: {
                if (!running) {
                    root.finishSlide()
                }
            }
        }
    }
}
