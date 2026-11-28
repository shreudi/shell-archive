.pragma library

function edgeShape(id, rect, material) {
    return {
        id: id,
        x: rect.x,
        y: rect.y,
        width: rect.width,
        height: rect.height,
        corners: {
            tl: 0,
            tr: 0,
            br: 0,
            bl: 0
        },
        material: material ?? 0
    }
}
