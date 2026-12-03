pragma ComponentBehavior: Bound

import "../../UnifiedShell/BlobFieldShapes.js" as BlobFieldShapes
import QtQuick
import qs.Core
import qs.Components.Animations

// Background card of the dock hover preview
Item {
    id: root

    property var drawers: null

    readonly property bool isBottom: drawers ? drawers.isBottom : (MatusConfig.bar.position === "bottom")
    readonly property bool dockAtTop: isBottom
    readonly property bool previewVisible: drawers ? drawers.previewBgVisible : false
    readonly property real cornerRadius: Theming.bulgeSizeSm
    // Float card when styled as float, or connected concaved card when styled as connected
    readonly property bool isFloat: MatusConfig.dock.previewMode === "float"
    readonly property bool dockConnected: MatusConfig.dock.mode === "connected"
    readonly property real contentX: drawers ? drawers.previewBgX : 0
    readonly property real contentY: drawers ? drawers.previewBgY : 0
    readonly property real contentWidth: drawers ? drawers.previewBgWidth : 0
    readonly property real contentHeight: drawers ? drawers.previewBgHeight : 0

    // Blob-field feeder (connected-styled preview): the preview card grows out of
    // the dock body with a deep fuse instead of fading in place. On a float dock
    // it rides the field's float material (surface + fade).
    readonly property var fieldFeed: ({
            shapes: (() => {
                    if (root.isFloat || root.contentWidth <= 0)
                        return []
                    const r = root.cornerRadius
                    const across = root.contentHeight * root._reveal
                    if (across <= 0)
                        return []
                    const lg = Theming.radiusLg
                    // Footprint is the old visible body (the content rect); the ±r strips
                    // only gave the concave fillets room to paint, which the union does not need.
                    const bodyY = root.dockAtTop ? Math.round(root.contentY) : Math.round(root.contentY + root.contentHeight - across)
                    const body = previewJelly.rectFor(Qt.rect(Math.round(root.contentX), bodyY, root.contentWidth, across), true, root.dockAtTop, true)
                    return [BlobFieldShapes.bodyShape("preview", body, BlobFieldShapes.edgeCorners(BlobFieldShapes.Horizontal, root.dockAtTop, lg), {
                            joins: ["drawer", "frame"],
                            fuse: r * 2,
                            material: root.dockConnected ? 0 : 1
                        })]
                })(),
            dent: null,
            deforms: ({
                    dockPreview: deformMatrix
                })
        })

    // Grow/retract progress for the field shape (the old path fades via opacity)
    property real _reveal: root.previewVisible ? 1 : 0
    // Jelly motion source: the preview card's growing height in px.
    readonly property real _acrossSource: (!root.isFloat && root.contentWidth > 0) ? root.contentHeight * root._reveal : 0
    // Consumed by DrawersContent (dock preview card) through the shell wiring.
    readonly property var deformMatrix: previewJelly.matrixFor(root.contentWidth, root.contentHeight, true, root.dockAtTop)

    anchors.fill: parent
    visible: opacity > 0.01
    opacity: root.previewVisible ? 1 : 0

    // Blob-only spring; it does not drive a frame-band slap.
    MatusJelly {
        id: previewJelly

        source: root._acrossSource
        gain: 0.01
    }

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
