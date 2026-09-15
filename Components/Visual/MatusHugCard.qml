import QtQuick
import qs.Core

// Single-silhouette hugging card: rounded body + concave fillet flares drawn
// by one SDF shader (Shaders/frag/hugcard.frag). Replaces the body +
// RoundCorner fillet composition — one coverage pass, so no 1px seam overlaps.
// Corner semantics reuse RoundCorner.CornerEnum (0=TL 1=TR 2=BL 3=BR).

Item {
    id: root

    // --- Public API ---
    property color color: Theming.surface
    property real topLeftRadius: 0
    property real topRightRadius: 0
    property real bottomLeftRadius: 0
    property real bottomRightRadius: 0
    // Body rect inside this item; defaults to the full item bounds.
    property real bodyX: 0
    property real bodyY: 0
    property real bodyWidth: width
    property real bodyHeight: height
    // Concave fillets: [{ x, y, size, corner }] — fillet box top-left, side
    // length, RoundCorner.CornerEnum. Max 4; extras are dropped.
    property var fillets: []
    // Edges sitting flush against another surface (bar, frame ring, screen
    // floor). The body overruns 2px past them so the connection row renders
    // fully opaque — no AA fade line where the old rectangles were hard-cut.
    property bool connectTop: false
    property bool connectBottom: false

    // --- Uniform Mapping ---
    // Bury the fillet's wall-side edge inside the body fill: two abutting AA
    // edges would otherwise dip to 50% coverage — the seam the old 1px
    // overlaps existed to prevent. 2px is enough to clear the ~1px AA band.
    readonly property real _bodyCenterX: bodyX + bodyWidth / 2

    function filletVecs(i) {
        if (i >= fillets.length)
            return [Qt.vector4d(0, 0, 0, 0), Qt.vector4d(0, 0, -1, 0)];
        const f = fillets[i];
        const top = f.corner === RoundCorner.CornerEnum.TopLeft || f.corner === RoundCorner.CornerEnum.TopRight;
        const left = f.corner === RoundCorner.CornerEnum.TopLeft || f.corner === RoundCorner.CornerEnum.BottomLeft;
        // Arc center mirrors the RoundCorner path: the box corner opposite
        // to the fillet's own corner (TL fillet -> center at box bottom-right, etc).
        const cx = left ? f.x + f.size : f.x;
        const cy = top ? f.y + f.size : f.y;
        let bx0 = f.x;
        let bx1 = f.x + f.size;
        if (root._bodyCenterX >= cx)
            bx1 += 2;
        else
            bx0 -= 2;
        return [Qt.vector4d(bx0, f.y, bx1, f.y + f.size), Qt.vector4d(cx, cy, f.size, 0)];
    }

    ShaderEffect {
        property real widthPx: width
        property real heightPx: height
        property vector4d fillCol: Qt.vector4d(root.color.r, root.color.g, root.color.b, root.color.a)
        property vector4d bodyRect: Qt.vector4d(root.bodyX, root.bodyY - (root.connectTop ? 2 : 0), root.bodyWidth, root.bodyHeight + (root.connectTop ? 2 : 0) + (root.connectBottom ? 2 : 0))
        property vector4d bodyRadii: Qt.vector4d(root.topLeftRadius, root.topRightRadius, root.bottomRightRadius, root.bottomLeftRadius)
        property vector4d filBox0: root.filletVecs(0)[0]
        property vector4d filArc0: root.filletVecs(0)[1]
        property vector4d filBox1: root.filletVecs(1)[0]
        property vector4d filArc1: root.filletVecs(1)[1]
        property vector4d filBox2: root.filletVecs(2)[0]
        property vector4d filArc2: root.filletVecs(2)[1]
        property vector4d filBox3: root.filletVecs(3)[0]
        property vector4d filArc3: root.filletVecs(3)[1]

        anchors.fill: parent
        blending: true
        fragmentShader: Qt.resolvedUrl("../../Shaders/qsb/hugcard.frag.qsb")
    }
}
