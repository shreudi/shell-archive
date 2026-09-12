// MaterialShape — wrapper around the M3Shapes Qt QML plugin (AUR: qt6-m3shapes-git,
// upstream: https://github.com/soramanew/m3shapes). The plugin type is a GPU
// scene-graph item with analytic-antialiased shaders and a built-in 350ms M3 morph
// on shape changes; the Shape enum, shape/color/implicitSize/stroke properties and
// manual morph controls (fromShape/toShape/morphProgress) are inherited as-is.
// This wrapper only adds the string-name mapping for config-driven consumers
// (shapeString/getShape).

import QtQuick
import M3Shapes as M3

M3.MaterialShape {
    readonly property var shapeMap: ({
            "Circle": M3.MaterialShape.Shape.Circle,
            "Square": M3.MaterialShape.Shape.Square,
            "Slanted": M3.MaterialShape.Shape.Slanted,
            "Arch": M3.MaterialShape.Shape.Arch,
            "Fan": M3.MaterialShape.Shape.Fan,
            "Arrow": M3.MaterialShape.Shape.Arrow,
            "SemiCircle": M3.MaterialShape.Shape.SemiCircle,
            "Oval": M3.MaterialShape.Shape.Oval,
            "Pill": M3.MaterialShape.Shape.Pill,
            "Triangle": M3.MaterialShape.Shape.Triangle,
            "Diamond": M3.MaterialShape.Shape.Diamond,
            "ClamShell": M3.MaterialShape.Shape.ClamShell,
            "Pentagon": M3.MaterialShape.Shape.Pentagon,
            "Gem": M3.MaterialShape.Shape.Gem,
            "Sunny": M3.MaterialShape.Shape.Sunny,
            "VerySunny": M3.MaterialShape.Shape.VerySunny,
            "Cookie4Sided": M3.MaterialShape.Shape.Cookie4Sided,
            "Cookie6Sided": M3.MaterialShape.Shape.Cookie6Sided,
            "Cookie7Sided": M3.MaterialShape.Shape.Cookie7Sided,
            "Cookie9Sided": M3.MaterialShape.Shape.Cookie9Sided,
            "Cookie12Sided": M3.MaterialShape.Shape.Cookie12Sided,
            "Ghostish": M3.MaterialShape.Shape.Ghostish,
            "Clover4Leaf": M3.MaterialShape.Shape.Clover4Leaf,
            "Clover8Leaf": M3.MaterialShape.Shape.Clover8Leaf,
            "Burst": M3.MaterialShape.Shape.Burst,
            "SoftBurst": M3.MaterialShape.Shape.SoftBurst,
            "Boom": M3.MaterialShape.Shape.Boom,
            "SoftBoom": M3.MaterialShape.Shape.SoftBoom,
            "Flower": M3.MaterialShape.Shape.Flower,
            "Puffy": M3.MaterialShape.Shape.Puffy,
            "PuffyDiamond": M3.MaterialShape.Shape.PuffyDiamond,
            "PixelCircle": M3.MaterialShape.Shape.PixelCircle,
            "PixelTriangle": M3.MaterialShape.Shape.PixelTriangle,
            "Bun": M3.MaterialShape.Shape.Bun,
            "Heart": M3.MaterialShape.Shape.Heart
        })

    property string shapeString

    function getShape(str) {
        return shapeMap[str] !== undefined ? shapeMap[str] : M3.MaterialShape.Shape.Circle;
    }

    Component.onCompleted: {
        if (shapeString)
            shape = getShape(shapeString);
    }

    onShapeStringChanged: {
        if (!shapeString)
            return;

        shape = getShape(shapeString);
    }
}
