pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations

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
    // --- Contract Mappings ---
    readonly property real contentX: drawers ? drawers.previewBgX : 0
    readonly property real contentY: drawers ? drawers.previewBgY : 0
    readonly property real contentWidth: drawers ? drawers.previewBgWidth : 0
    readonly property real contentHeight: drawers ? drawers.previewBgHeight : 0

    // Blob-field feeder (connected-styled preview): the preview card grows out of
    // the dock body with a deep fuse instead of fading in place. On a float dock
    // it rides the field's float material (surface + fade).
    readonly property var fieldShapes: {
        if (root.isFloat || root.contentWidth <= 0)
            return []
        const r = root.cornerRadius
        const across = (root.contentHeight + 1) * root._reveal
        if (across <= 0)
            return []
        const lg = Theming.radiusLg
        return [
            {
                id: "preview",
                // Footprint is the old visible body (the content rect); the ±r strips
                // only gave the concave fillets room to paint, which the union does not need.
                x: Math.round(root.contentX),
                y: root.dockAtTop ? Math.round(root.contentY - 1) : Math.round(root.contentY + root.contentHeight + 1 - across),
                width: root.contentWidth,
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
                fuse: r * 2,
                material: root.dockConnected ? 0 : 1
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
}
