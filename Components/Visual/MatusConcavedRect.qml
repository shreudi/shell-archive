pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Single-silhouette concaved card: analytical SDF body + concave flare fillets
Item {
    id: root

    // --- Public API ---
    enum CornerEnum {
        TopLeft,
        TopRight,
        BottomLeft,
        BottomRight
    }

    property color color: Theming.surface
    property real topLeftRadius: 0
    property real topRightRadius: 0
    property real bottomLeftRadius: 0
    property real bottomRightRadius: 0
    property real bodyX: 0
    property real bodyY: 0
    property real bodyWidth: width
    property real bodyHeight: height
    // Array of fillet objects: [{ x: real, y: real, size: real, corner: MatusConcavedRect.CornerEnum }]
    property var fillets: []
    property bool connectTop: false
    property bool connectBottom: false
    property bool connectLeft: false
    property bool connectRight: false

    // Unpack fillets into vec4 uniforms (x, y, size, corner)
    readonly property vector4d fillet0: (root.fillets && root.fillets.length > 0) ? Qt.vector4d(root.fillets[0].x ?? 0, root.fillets[0].y ?? 0, root.fillets[0].size ?? 0, root.fillets[0].corner ?? 0) : Qt.vector4d(0, 0, 0, -1)
    readonly property vector4d fillet1: (root.fillets && root.fillets.length > 1) ? Qt.vector4d(root.fillets[1].x ?? 0, root.fillets[1].y ?? 0, root.fillets[1].size ?? 0, root.fillets[1].corner ?? 0) : Qt.vector4d(0, 0, 0, -1)
    readonly property vector4d fillet2: (root.fillets && root.fillets.length > 2) ? Qt.vector4d(root.fillets[2].x ?? 0, root.fillets[2].y ?? 0, root.fillets[2].size ?? 0, root.fillets[2].corner ?? 0) : Qt.vector4d(0, 0, 0, -1)
    readonly property vector4d fillet3: (root.fillets && root.fillets.length > 3) ? Qt.vector4d(root.fillets[3].x ?? 0, root.fillets[3].y ?? 0, root.fillets[3].size ?? 0, root.fillets[3].corner ?? 0) : Qt.vector4d(0, 0, 0, -1)

    ShaderEffect {
        property real widthPx: width
        property real heightPx: height
        property real bodyX: root.bodyX
        property real bodyY: root.bodyY
        property real bodyWidth: root.bodyWidth
        property real bodyHeight: root.bodyHeight
        property real topLeftRadius: root.topLeftRadius
        property real topRightRadius: root.topRightRadius
        property real bottomLeftRadius: root.bottomLeftRadius
        property real bottomRightRadius: root.bottomRightRadius
        property color color: root.color
        property vector4d fillet0: root.fillet0
        property vector4d fillet1: root.fillet1
        property vector4d fillet2: root.fillet2
        property vector4d fillet3: root.fillet3

        anchors.fill: parent
        blending: true
        fragmentShader: Qt.resolvedUrl("../../Shaders/qsb/concavedrect.frag.qsb")
    }
}
