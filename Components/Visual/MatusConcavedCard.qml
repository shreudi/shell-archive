pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Single-silhouette concaved card: body + concave rounded corner using sdf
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
    // Array of fillet objects: [{ x: real, y: real, size: real, corner: MatusConcavedCard.CornerEnum }]
    // Supports up to 4 fillets (matching shader uniform capacity).
    property var fillets: []
    property bool connectTop: false
    property bool connectBottom: false

    // --- Local State ---
    // Bury the fillet's wall-side edge inside the body fill: 2px is enough to clear the ~1px AA band.
    readonly property real bodyCenterX: bodyX + bodyWidth / 2

    // --- Functions ---
    function filletBox(i) {
        if (i >= fillets.length || !fillets[i] || fillets[i].size <= 0)
            return Qt.vector4d(0, 0, 0, 0);

        const f = fillets[i];
        const isLeftCorner = f.corner === MatusConcavedCard.CornerEnum.TopLeft || f.corner === MatusConcavedCard.CornerEnum.BottomLeft;
        const cx = isLeftCorner ? f.x + f.size : f.x;
        let bx0 = f.x;
        let bx1 = f.x + f.size;
        let by0 = f.y;
        let by1 = f.y + f.size;

        const connectsHorizontally = (f.y >= (root.bodyY + root.bodyHeight - 1)) || ((f.y + f.size) <= (root.bodyY + 1));
        if (connectsHorizontally) {
            if (f.y >= root.bodyY + root.bodyHeight - 1)
                by0 -= 2;
            else
                by1 += 2;
        } else {
            if (root.bodyCenterX >= cx)
                bx1 += 2;
            else
                bx0 -= 2;
        }

        return Qt.vector4d(bx0, by0, bx1, by1);
    }

    function filletArc(i) {
        if (i >= fillets.length || !fillets[i] || fillets[i].size <= 0)
            return Qt.vector4d(0, 0, -1, 0);

        const f = fillets[i];
        const isTopCorner = f.corner === MatusConcavedCard.CornerEnum.TopLeft || f.corner === MatusConcavedCard.CornerEnum.TopRight;
        const isLeftCorner = f.corner === MatusConcavedCard.CornerEnum.TopLeft || f.corner === MatusConcavedCard.CornerEnum.BottomLeft;
        const cx = isLeftCorner ? f.x + f.size : f.x;
        const cy = isTopCorner ? f.y + f.size : f.y;

        return Qt.vector4d(cx, cy, f.size, 0);
    }

    onFilletsChanged: {
        if (fillets && fillets.length > 4)
            MatusLogger.warn("ConcavedCard", "fillets array exceeds maximum shader capacity of 4; extra fillets will be ignored");
    }

    // Concaved card fragment shader: renders body rounded-rect unioned with up to 4 concave fillet arcs
    ShaderEffect {
        property real widthPx: width
        property real heightPx: height
        property vector4d fillCol: Qt.vector4d(root.color.r, root.color.g, root.color.b, root.color.a)
        property vector4d bodyRect: Qt.vector4d(root.bodyX, root.bodyY - (root.connectTop ? 2 : 0), root.bodyWidth, root.bodyHeight + (root.connectTop ? 2 : 0) + (root.connectBottom ? 2 : 0))
        property vector4d bodyRadii: Qt.vector4d(root.topLeftRadius, root.topRightRadius, root.bottomRightRadius, root.bottomLeftRadius)
        property vector4d filBox0: root.filletBox(0)
        property vector4d filArc0: root.filletArc(0)
        property vector4d filBox1: root.filletBox(1)
        property vector4d filArc1: root.filletArc(1)
        property vector4d filBox2: root.filletBox(2)
        property vector4d filArc2: root.filletArc(2)
        property vector4d filBox3: root.filletBox(3)
        property vector4d filArc3: root.filletArc(3)

        anchors.fill: parent
        blending: true
        fragmentShader: Qt.resolvedUrl("../../Shaders/qsb/concavedcard.frag.qsb")
    }
}
