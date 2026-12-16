pragma ComponentBehavior: Bound

import "../UnifiedShell/BlobFieldShapes.js" as BlobFieldShapes
import "../../Components/Animations/BlobJelly.js" as BlobJelly
import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Components.Animations

Item {
    id: root

    property var drawers: null
    property bool frameActive: false

    readonly property bool isBottom: drawers ? drawers.isBottom : (MatusConfig.bar.position === "bottom")
    readonly property bool dockAtTop: isBottom
    readonly property int frameInset: drawers ? drawers.frameInset : 0
    readonly property real roundedCornerRadius: drawers ? drawers.roundedCornerRadius : MatusConfig.dock.roundCornerRadius
    readonly property real drawerRadius: Theming.radiusLg
    readonly property real floatRadius: MatusConfig.dock.floatRadius
    readonly property bool isFloat: MatusConfig.dock.mode === "float"
    // Motion comes from DrawerMotion (latched at open); shape stays config-driven.
    readonly property bool isSlide: drawers ? drawers.isSlide : false
    readonly property real panelShapeHeight: Math.max(drawerRadius + roundedCornerRadius, panelHeight)
    property real panelWidth: drawers ? drawers.panelWidth : 0
    property real panelHeight: drawers ? drawers.panelHeight : 0
    property real panelRevealProgress: drawers ? drawers.revealProgress : 0
    property real _lastOpenWidth: 0
    property real _revealJellyHeight: 0
    // Deform source: close squash takes priority; the reveal spring only deforms
    // the active reveal (kept through spatial overshoot via revealAnimating).
    readonly property var _revealSurface: root.drawers && root.drawers.reveal && root.drawers.revealAnimating ? drawerRevealJelly : null
    readonly property var _deformSurface: closeSurface.stretch !== 1 ? closeSurface : _revealSurface
    readonly property real _blobStretch: _deformSurface ? _deformSurface.stretch : 1
    // Jelly across extent in px, shared by the field shapes.
    readonly property real _across: (!root.isFloat && root.drawers && root.panelWidth > 0 && root.panelRevealProgress > 0) ? BlobJelly.jellyExtent(root.panelShapeHeight, root.roundedCornerRadius, root.panelRevealProgress) : 0
    // Reveal-jelly source: latched-height twin of _across, gated to the
    // active reveal. Moves only with panelRevealProgress, never reflows.
    readonly property real _revealAcross: (!root.isFloat && root.drawers && root._revealJellyHeight > 0 && root.panelRevealProgress > 0 && root.drawers.reveal && root.drawers.revealAnimating) ? BlobJelly.jellyExtent(Math.max(root.drawerRadius + root.roundedCornerRadius, root._revealJellyHeight), root.roundedCornerRadius, root.panelRevealProgress) : 0
    // Content deform — consumed by DrawersContent through the shell
    // wiring (ShellBackgrounds → ShellWindow), no background-side writes.
    readonly property var contentDeformMatrix: _deformSurface ? _deformSurface.matrixFor(root.panelWidth, root.panelHeight, true, root.dockAtTop) : Qt.matrix4x4()
    // Blob-field feeder (connected drawer): the drawer body grows across
    // from the dock edge with the reveal progress — the union with the frame ring
    // replaces the curtain clip and the concave fillets. Without a frame (float
    // bar) a synthetic strip just off the screen edge keeps the flare look, and
    // hide flattens toward the edge instead of the ring. Float mode stays on the
    // plain capsule.
    readonly property var fieldFeed: ({
            shapes: (() => {
                    if (root._across <= 0)
                        return []
                    const r = root.roundedCornerRadius
                    const across = root._across
                    const fuseScale = BlobJelly.fuseScale(across, r)
                    // Footprint is the old visible body (panelWidth + 2); the card's cornerSize
                    // strips only gave the concave fillets room to paint, which the union does not need.
                    const width = root.panelWidth + 2
                    const bodyX = (root.width - width) / 2 + (root.drawers.orientationOffsetX || 0)
                    const bodyY = root.dockAtTop ? root.frameInset : (root.height - across - root.frameInset)
                    const body = closeSurface.rectFor(Qt.rect(bodyX, bodyY, width, across), true, root.dockAtTop, true, root._blobStretch)
                    const shapes = [BlobFieldShapes.bodyShape("drawer", body, BlobFieldShapes.edgeCorners(BlobFieldShapes.Horizontal, root.dockAtTop, root.drawerRadius), {
                            joins: root.frameActive ? "frame" : "drawerEdge",
                            fuse: r * fuseScale
                        })]
                    if (!root.frameActive) {
                        const edgeGuard = 2
                        shapes.push(BlobFieldShapes.edgeShape("drawerEdge", Qt.rect(-r, root.dockAtTop ? -r - edgeGuard : root.height + edgeGuard, root.width + 2 * r, r)))
                    }
                    return shapes
                })(),
            dent: closeSurface.dent,
            deforms: ({
                    drawer: contentDeformMatrix
                })
        })

    // Width the dent reach holds onto: the widest the panel got while revealing.
    function _trackOpenWidth() {
        if (root.panelRevealProgress > 0)
            root._lastOpenWidth = Math.max(root._lastOpenWidth, root.panelWidth)
    }

    // Reset only once the dent spring settled, so the reach survives the wobble.
    function _clearOpenWidthIfSettled() {
        if (root.panelRevealProgress <= 0 && Math.abs(closeSurface.dentStretch - 1) < 0.001)
            root._lastOpenWidth = 0
    }

    onPanelWidthChanged: root._trackOpenWidth()

    onPanelRevealProgressChanged: {
        root._trackOpenWidth()
        // Latch the drawers target height (not the Behavior-animated
        // panelHeight) on the first revealed frame; release at closed.
        if (root.panelRevealProgress > 0 && root._revealJellyHeight <= 0 && root.drawers)
            root._revealJellyHeight = root.drawers.panelHeight
        if (root.panelRevealProgress <= 0) {
            root._revealJellyHeight = 0
            root._clearOpenWidthIfSettled()
        }
    }

    anchors.fill: parent

    // Slide motions skip size width animations
    Behavior on panelWidth {
        enabled: !root.isSlide || root.panelRevealProgress >= 1

        MatusAnim {
            type: MatusAnim.SlowEffects
        }
    }

    Behavior on panelHeight {
        enabled: !root.isSlide || root.panelRevealProgress >= 1

        MatusAnim {
            type: MatusAnim.DefaultSpatial
        }
    }

    // Track reveal only so launcher result reflows don't trigger extra wobble.
    MatusJellySurface {
        id: closeSurface

        source: root.drawers ? BlobJelly.closeDrive(root.drawers.reveal, root.panelRevealProgress) : 0
        driveGated: true
        dentEnabled: root.frameActive && root.drawers && !root.isFloat && !root.drawers.reveal && root._across <= 0
        dentX: root.width / 2 + (root.drawers ? (root.drawers.orientationOffsetX || 0) : 0)
        dentY: root.dockAtTop ? 0 : root.height
        dentReach: Math.max(root.panelWidth, root._lastOpenWidth) / 2
        dentSlap: true
    }

    // Match the connected island's gentle spring during reveal, then leave reflows clean.
    MatusJellySurface {
        id: drawerRevealJelly

        source: root._revealAcross
    }

    Connections {
        // Distant target: the spring's settle releases the held reach.
        function onDentStretchChanged() {
            root._clearOpenWidthIfSettled()
        }

        target: closeSurface
    }

    Item {
        id: drawerVisuals

        readonly property real pillWidth: root.panelWidth + 2

        width: pillWidth + 2 * root.roundedCornerRadius
        height: root.panelShapeHeight
        y: !root.dockAtTop ? (parent.height - height - root.frameInset) : root.frameInset
        anchors.horizontalCenter: parent.horizontalCenter

        transform: Translate {
            x: root.drawers ? root.drawers.orientationOffsetX : 0
            y: root.isFloat ? ((root.dockAtTop ? -1 : 1) * (1 - root.panelRevealProgress) * (root.panelHeight + root.frameInset + Math.round(10 * Theming.paddingMultiplier))) : 0
        }

        Item {
            id: drawerShapes

            width: parent.width
            height: root.panelShapeHeight
            y: !root.dockAtTop ? (parent.height - height) : 0

            // Float mode: plain rounded capsule, detached from the screen edge
            Rectangle {
                visible: root.isFloat
                y: !root.dockAtTop ? (parent.height - height) : 0
                anchors.horizontalCenter: parent.horizontalCenter
                width: root.panelWidth
                height: root.panelHeight
                radius: root.floatRadius
                color: Theming.surface
                layer.enabled: visible && MatusConfig.appearance.shadowsEnabled
                layer.smooth: true
                layer.effect: MultiEffect {
                    shadowEnabled: MatusConfig.appearance.shadowsEnabled
                    blurMax: Theming.shellShadowBlurMax
                    shadowColor: Theming.shellShadowColor
                    shadowOpacity: Theming.shellShadowOpacity
                }
            }
        }
    }
}
