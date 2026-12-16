pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Single-pass SDF blob field for the unified shell chrome silhouettes.
Item {
    id: root

    property var shapes: []
    // Jelly slap dents on the frame band: { x, y, radius, depth } junction
    // descriptors from the feeders' closing springs, up to three — see
    // blobfield.frag. Snapshot+flushed with the shapes.
    property var dents: []
    // One anchor-local dent on a body shape: { x, y, radiusX, radiusY, depth, target }.
    property var shapeDent: null
    property color tint
    property color floatTint
    property bool framed: false
    property real frameLeft: 0
    property real frameTop: 0
    property real frameRight: 0
    property real frameBottom: 0
    property real frameRadius: 0
    property real smoothing: 12
    property real outerRadius: 0
    property real floatAlpha: 1
    readonly property int capacity: 12
    readonly property real reach: smoothing + 2

    // Snapshot taken by the per-frame flush: uniforms and bounds pack from one
    // consistent frame of shapes, never per property notify.
    property var _shapeSnapshot: []
    property var _dentSnapshot: []
    property bool _shapesDirty: false
    property int _shapeRevision: 0
    readonly property var _packed: {
        void root._shapeRevision
        const list = root._shapeSnapshot
        const n = Math.min(list.length, root.capacity)
        const zero = Qt.vector4d(0, 0, 0, 0)
        const index = {}
        for (let i = 0; i < n; i++)
            if (list[i]?.id !== undefined)
                index[list[i].id] = i
        const slot = (s, which) => {
            const joins = !s || !s.joins ? [] : Array.isArray(s.joins) ? s.joins : [s.joins]
            const name = joins[which]
            if (!name)
                return 0
            if (name === "frame")
                return root.framed ? -1 : 0
            const at = index[name]
            return at === undefined ? 0 : at + 1
        }
        const geometry = []
        const corners = []
        const link = []
        for (let i = 0; i < root.capacity; i++) {
            const s = list[i]
            if (!s) {
                geometry.push(zero)
                corners.push(zero)
                link.push(zero)
                continue
            }
            geometry.push(Qt.vector4d(s.x + s.width / 2, s.y + s.height / 2, s.width / 2, s.height / 2))
            const c = s.corners ?? {
                tl: s.radius ?? 0,
                tr: s.radius ?? 0,
                br: s.radius ?? 0,
                bl: s.radius ?? 0
            }
            corners.push(Qt.vector4d(c.tl, c.tr, c.br, c.bl))
            link.push(Qt.vector4d(Number(s.fuse ?? root.smoothing), slot(s, 0), slot(s, 1), s.material ?? 0))
        }
        const shapeDent = root.shapeDent
        const d0 = root._dentSnapshot[0]
        const d1 = root._dentSnapshot[1]
        const d2 = root._dentSnapshot[2]
        return {
            count: n,
            geometry: geometry,
            corners: corners,
            link: link,
            shapeDent: shapeDent ? Qt.vector4d(shapeDent.x, shapeDent.y, shapeDent.radiusX, shapeDent.radiusY) : zero,
            shapeDentDepth: shapeDent ? shapeDent.depth : 0,
            shapeDentTarget: shapeDent && index[shapeDent.target] !== undefined ? index[shapeDent.target] : -1,
            dents: [d0 ? Qt.vector4d(d0.x, d0.y, d0.radius, d0.depth) : zero, d1 ? Qt.vector4d(d1.x, d1.y, d1.radius, d1.depth) : zero, d2 ? Qt.vector4d(d2.x, d2.y, d2.radius, d2.depth) : zero]
        }
    }

    // Union bbox + reach margin, quantized so a morph doesn't resize the quad
    // per pixel; fullscreen while framed (the frame member is evaluated there).
    readonly property rect _bounds: {
        void root._shapeRevision
        if (root.framed)
            return Qt.rect(0, 0, root.width, root.height)
        const list = root._shapeSnapshot
        if (list.length === 0)
            return Qt.rect(0, 0, 0, 0)
        let left = Infinity
        let top = Infinity
        let right = -Infinity
        let bottom = -Infinity
        for (let i = 0; i < list.length; i++) {
            const s = list[i]
            if (!s)
                continue
            left = Math.min(left, s.x - root.reach)
            top = Math.min(top, s.y - root.reach)
            right = Math.max(right, s.x + s.width + root.reach)
            bottom = Math.max(bottom, s.y + s.height + root.reach)
        }
        const x = Math.max(0, Math.floor(left))
        const y = Math.max(0, Math.floor(top))
        return Qt.rect(x, y, Math.ceil(Math.min(root.width, right)) - x, Math.ceil(Math.min(root.height, bottom)) - y)
    }

    function _cornersEqual(a: var, b: var): bool {
        if (a === b)
            return true
        if (!a || !b)
            return false
        return a.tl === b.tl && a.tr === b.tr && a.br === b.br && a.bl === b.bl
    }

    function _joinsEqual(a: var, b: var): bool {
        if (a === b)
            return true
        if (!Array.isArray(a) || !Array.isArray(b) || a.length !== b.length)
            return false
        for (let i = 0; i < a.length; i++) {
            if (a[i] !== b[i])
                return false
        }
        return true
    }

    function _shapesEqual(a: var, b: var): bool {
        const listA = a ?? []
        const listB = b ?? []
        if (listA === listB)
            return true
        if (listA.length !== listB.length)
            return false
        for (let i = 0; i < listA.length; i++) {
            const sa = listA[i]
            const sb = listB[i]
            if (sa === sb)
                continue
            if (!sa || !sb)
                return false
            if (sa.id !== sb.id || sa.x !== sb.x || sa.y !== sb.y || sa.width !== sb.width || sa.height !== sb.height || sa.radius !== sb.radius || sa.fuse !== sb.fuse || sa.material !== sb.material)
                return false
            if (!_cornersEqual(sa.corners, sb.corners) || !_joinsEqual(sa.joins, sb.joins))
                return false
        }
        return true
    }

    function _dentsEqual(a: var, b: var): bool {
        const listA = a ?? []
        const listB = b ?? []
        if (listA === listB)
            return true
        if (listA.length !== listB.length)
            return false
        for (let i = 0; i < listA.length; i++) {
            const da = listA[i]
            const db = listB[i]
            if (da === db)
                continue
            if (!da || !db)
                return false
            if (da.x !== db.x || da.y !== db.y || da.radius !== db.radius || da.depth !== db.depth)
                return false
        }
        return true
    }

    function _flushShapes() {
        if (!root._shapesDirty)
            return
        root._shapesDirty = false
        const nextShapes = root.shapes ?? []
        const nextDents = root.dents ?? []
        if (_shapesEqual(nextShapes, root._shapeSnapshot) && _dentsEqual(nextDents, root._dentSnapshot))
            return
        root._shapeSnapshot = nextShapes
        root._dentSnapshot = nextDents
        root._shapeRevision++
    }

    onShapesChanged: {
        if (_shapesEqual(root.shapes, root._shapeSnapshot))
            return
        root._shapesDirty = true
        // Hidden windows skip frame requests; exposure renders the dirty state anyway.
        const win = root.Window.window
        if (root.visible && win?.visible)
            win.update()
    }

    onDentsChanged: {
        if (_dentsEqual(root.dents, root._dentSnapshot))
            return
        root._shapesDirty = true
        const win = root.Window.window
        if (root.visible && win?.visible)
            win.update()
    }

    onVisibleChanged: {
        if (root.visible && root._shapesDirty) {
            const win = root.Window.window
            if (win?.visible)
                win.update()
        }
    }

    Connections {
        function onAfterAnimating() {
            root._flushShapes()
        }

        target: root.Window.window
    }

    // The blob pass
    ShaderEffect {
        id: pass

        property vector4d viewport: Qt.vector4d(pass.x, pass.y, pass.width, pass.height)
        property vector4d field: Qt.vector4d(root.smoothing, root.framed ? 1 : 0, root.outerRadius, root.frameRadius)
        property vector4d frameT: Qt.vector4d(root.frameLeft, root.frameTop, root.frameRight, root.frameBottom)
        property vector4d screen: Qt.vector4d(root.width, root.height, 0, 0)
        property vector4d tint: Qt.vector4d(root.tint.r, root.tint.g, root.tint.b, 1)
        property vector4d floatTint: Qt.vector4d(root.floatTint.r, root.floatTint.g, root.floatTint.b, 1)
        property vector4d blend: Qt.vector4d(root.floatAlpha, 0, 0, 0)
        property vector4d extent: Qt.vector4d(root._packed.count, root.reach, root.smoothing, 0)
        property vector4d dent0: root._packed.dents[0]
        property vector4d dent1: root._packed.dents[1]
        property vector4d dent2: root._packed.dents[2]
        property vector4d shapeDent: root._packed.shapeDent
        property real shapeDentDepth: root._packed.shapeDentDepth
        property real shapeDentTarget: root._packed.shapeDentTarget
        property vector4d shape0: root._packed.geometry[0]
        property vector4d shape1: root._packed.geometry[1]
        property vector4d shape2: root._packed.geometry[2]
        property vector4d shape3: root._packed.geometry[3]
        property vector4d shape4: root._packed.geometry[4]
        property vector4d shape5: root._packed.geometry[5]
        property vector4d shape6: root._packed.geometry[6]
        property vector4d shape7: root._packed.geometry[7]
        property vector4d shape8: root._packed.geometry[8]
        property vector4d shape9: root._packed.geometry[9]
        property vector4d shape10: root._packed.geometry[10]
        property vector4d shape11: root._packed.geometry[11]
        property vector4d corners0: root._packed.corners[0]
        property vector4d corners1: root._packed.corners[1]
        property vector4d corners2: root._packed.corners[2]
        property vector4d corners3: root._packed.corners[3]
        property vector4d corners4: root._packed.corners[4]
        property vector4d corners5: root._packed.corners[5]
        property vector4d corners6: root._packed.corners[6]
        property vector4d corners7: root._packed.corners[7]
        property vector4d corners8: root._packed.corners[8]
        property vector4d corners9: root._packed.corners[9]
        property vector4d corners10: root._packed.corners[10]
        property vector4d corners11: root._packed.corners[11]
        property vector4d link0: root._packed.link[0]
        property vector4d link1: root._packed.link[1]
        property vector4d link2: root._packed.link[2]
        property vector4d link3: root._packed.link[3]
        property vector4d link4: root._packed.link[4]
        property vector4d link5: root._packed.link[5]
        property vector4d link6: root._packed.link[6]
        property vector4d link7: root._packed.link[7]
        property vector4d link8: root._packed.link[8]
        property vector4d link9: root._packed.link[9]
        property vector4d link10: root._packed.link[10]
        property vector4d link11: root._packed.link[11]

        x: root._bounds.x
        y: root._bounds.y
        width: root._bounds.width
        height: root._bounds.height
        visible: root.visible && (root.framed || root._packed.count > 0)
        blending: true
        fragmentShader: Qt.resolvedUrl("../../Shaders/qsb/blobfield.frag.qsb")
    }
}
