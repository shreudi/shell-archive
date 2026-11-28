pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

// Background card of the dock hover preview
Item {
    id: root

    // --- Public API ---
    property var drawers: null

    readonly property bool isBottom: drawers ? drawers.isBottom : (MatusConfig.bar.position === "bottom")
    readonly property bool dockAtTop: isBottom
    readonly property bool previewVisible: drawers ? drawers.previewBgVisible : false
    readonly property real cornerRadius: Theming.bulgeSizeSm
    // Float card when styled as float, or connected concaved card when styled as connected
    readonly property bool isFloat: MatusConfig.dock.previewMode === "float"
    readonly property bool dockConnected: MatusConfig.dock.mode === "connected"
    // Chrome fade follows the dock: bezel-opaque only when the dock itself is
    // connected (local 1 = fade applied once by the shellBackground layer)
    readonly property real chromeOpacity: (root.isFloat || !root.dockConnected) ? Theming.floatSurfaceOpacity : 1
    // Chrome color follows the dock: bezel black only when the dock itself is connected
    readonly property color chromeColor: root.dockConnected ? Theming.connectedSurface : Theming.surface

    // --- Contract Mappings ---
    readonly property real contentX: drawers ? drawers.previewBgX : 0
    readonly property real contentY: drawers ? drawers.previewBgY : 0
    readonly property real contentWidth: drawers ? drawers.previewBgWidth : 0
    readonly property real contentHeight: drawers ? drawers.previewBgHeight : 0

    // Blob-field feeder (connected preview behind blobChrome): the preview card
    // grows out of the dock body with a deep fuse instead of fading in place.
    readonly property var fieldShapes: {
        if (!MatusConfig.appearance.blobChrome || root.isFloat || !root.dockConnected || root.contentWidth <= 0)
            return []
        const r = root.cornerRadius
        const across = (root.contentHeight + 1) * root._reveal
        if (across <= 0)
            return []
        const lg = Theming.radiusLg
        return [
            {
                id: "preview",
                x: Math.round(root.contentX - r),
                y: root.dockAtTop ? Math.round(root.contentY - 1) : Math.round(root.contentY + root.contentHeight + 1 - across),
                width: root.contentWidth + 2 * r,
                height: across,
                corners: root.dockAtTop ? {
                    tl: 0,
                    tr: 0,
                    br: lg,
                    bl: lg
                } : {
                    tl: lg,
                    tr: lg,
                    br: 0,
                    bl: 0
                },
                joins: ["drawer", "frame"],
                fuse: r * 2
            }
        ]
    }

    // Grow/retract progress for the field shape (the old path fades via opacity)
    property real _reveal: root.previewVisible ? 1 : 0

    anchors.fill: parent
    visible: opacity > 0.01
    opacity: (root.previewVisible ? 1 : 0) * root.chromeOpacity

    Behavior on opacity {
        MatusAnim {
            type: MatusAnim.SlowEffects
        }
    }

    Behavior on _reveal {
        MatusAnim {
            type: MatusAnim.DefaultSpatial
        }
    }

    // Floating card: plain rounded rectangle at the exact content rect
    Item {
        visible: root.isFloat
        x: Math.round(root.contentX)
        y: Math.round(root.contentY)
        width: root.contentWidth
        height: root.contentHeight

        Rectangle {
            anchors.fill: parent
            radius: MatusConfig.dock.floatRadius
            color: Theming.surface
        }
    }

    // Connected silhouette: content rect widened by one corner radius per side
    // and extended 1px down/up to tuck under so they look properly connected.
    // The dock's AA softening is 1px. (Concaved card kept as the !blobChrome
    // rollback path.)
    Item {
        id: previewShapes

        visible: !root.isFloat && !(MatusConfig.appearance.blobChrome && root.dockConnected)
        x: Math.round(root.contentX - root.cornerRadius)
        y: Math.round(root.contentY - (root.dockAtTop ? 1 : 0))
        width: root.contentWidth + 2 * root.cornerRadius
        height: root.contentHeight + 1

        // Connected-mode card (single Clipping Rect body + RoundCorners)
        MatusConcavedRect {
            anchors.fill: parent
            color: root.chromeColor
            connectBottom: !root.dockAtTop
            connectTop: root.dockAtTop
            connectLeft: true
            connectRight: true
            bodyX: root.cornerRadius
            bodyWidth: width - 2 * root.cornerRadius
            topLeftRadius: !root.dockAtTop ? Theming.radiusLg : 0
            topRightRadius: !root.dockAtTop ? Theming.radiusLg : 0
            bottomLeftRadius: root.dockAtTop ? Theming.radiusLg : 0
            bottomRightRadius: root.dockAtTop ? Theming.radiusLg : 0
            fillets: !root.dockAtTop ? [
                {
                    "x": 0,
                    "y": height - root.cornerRadius,
                    "size": root.cornerRadius,
                    "corner": MatusConcavedRect.CornerEnum.BottomRight
                },
                {
                    "x": width - root.cornerRadius,
                    "y": height - root.cornerRadius,
                    "size": root.cornerRadius,
                    "corner": MatusConcavedRect.CornerEnum.BottomLeft
                }
            ] : [
                {
                    "x": 0,
                    "y": 0,
                    "size": root.cornerRadius,
                    "corner": MatusConcavedRect.CornerEnum.TopRight
                },
                {
                    "x": width - root.cornerRadius,
                    "y": 0,
                    "size": root.cornerRadius,
                    "corner": MatusConcavedRect.CornerEnum.TopLeft
                }
            ]
        }
    }
}
