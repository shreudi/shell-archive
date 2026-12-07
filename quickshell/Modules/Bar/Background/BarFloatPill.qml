pragma ComponentBehavior: Bound

import "../../UnifiedShell/BlobFieldShapes.js" as BlobFieldShapes
import QtQuick
import qs.Core
import qs.Modules.Bar

// Float-free pill descriptor for the shared shell blob field.
Item {
    id: root

    property bool active: false
    property var bar: null

    readonly property var shape: {
        if (!root.active || !root.bar || !root.bar.geometry || !root.bar.state)
            return null
        const geometry = root.bar.geometry
        const rect = geometry.barRect
        const offset = root.bar.state.offsetDelta
        const radius = MatusConfig.bar.floatRadius
        return BlobFieldShapes.bodyShape("barMiddle", Qt.rect(rect.x + offset.x, rect.y + offset.y, rect.width, rect.height), {
            tl: radius,
            tr: radius,
            br: radius,
            bl: radius
        }, {
            material: 1
        })
    }
}
