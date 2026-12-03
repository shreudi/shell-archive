.pragma library

// Motion math for the blob-field jelly.

// Close-slap gate: slap springs arm only while the close is this early — past
// it the surface is nearly settled and a slap would fight the collapse.
var closeSlapGate = 0.35

// Slap-class tuning: ~7x the launcher gain so a small across extent still
// reaches a visible wobble; clamped from 0.08/35% after user testing (too strong).
var slapGain = 0.04
var slapMaxStretch = 0.2

// Deep-slap dent tuning: deliberately hotter than the slap class — the drawer
// and Hub miniature close slaps.
var deepSlapGain = 0.08
var deepSlapMaxStretch = 0.35

// Grow-across extent: the historical front-loaded clamp — the fuse bleed lands
// the blob full before the driver settles and opens stay clean (no poke-past).
// The close jelly lives in the MatusJelly spring (stretch fights the collapse)
// and the notch's corner flattening, never in an extent overshoot.
function jellyExtent(extent, fuse, progress) {
    const p = Math.max(0, progress)
    return Math.min(extent, (extent + fuse) * p)
}

// Fuse ramp: the union flare reaches full blend once the across extent covers
// half the fuse bleed.
function fuseScale(extent, fuse) {
    return Math.min(1, extent / Math.max(1, fuse / 2))
}

// Free island corners flatten into the frame near the bezel (Caelestia junction
// squaring, §7.4): full radius once 30% revealed, melting flat as the notch
// collapses home, unfurling flat-to-round on reveal.
function cornerFlatten(progress) {
    return Math.min(1, Math.max(0, progress) / 0.3)
}

// Normalized close-drive for jelly springs: ramps 0 → −1 over the final
// `threshold` (default 15%) of a close, 0 while open or earlier in the close.
// The one home of that threshold — feed the result to a MatusJelly source.
function closeDrive(open, progress, threshold = 0.15) {
    return !open && progress <= threshold ? progress / threshold - 1 : 0
}

// Band slap: the whole frame fill segment under a closing surface moves —
// explicit reach (e.g. half the closing view's width) and a band thickness the
// depth derives from (4× band thickness at full stretch — band scale, not the
// spring's extent). Null at rest.
function dent(cx, cy, reach, bandThickness, stretch) {
    const depth = (stretch - 1) * bandThickness * 4
    if (Math.abs(depth) <= 0.5)
        return null
    return {
        x: cx,
        y: cy,
        radius: reach,
        depth: depth
    }
}

// Deform-map lookup with identity fallback: the shell wiring hands surfaces a
// possibly-null map of per-item matrices.
function deform(deforms, key) {
    return deforms ? deforms[key] : Qt.matrix4x4()
}

// Squash/stretch a silhouette rect along its motion axis, pinning the bezel
// edge and optionally preserving area across the perpendicular axis.
function rectFor(rect, motionVertical, stretch, atStart, compress) {
    if (stretch === 1)
        return Qt.rect(rect.x, rect.y, rect.width, rect.height)
    const c = compress === false ? 1 : 1 / stretch
    if (motionVertical) {
        const w = rect.width * c
        const h = rect.height * stretch
        return Qt.rect(rect.x + (rect.width - w) / 2, atStart ? rect.y : rect.y + rect.height - h, w, h)
    }
    const w = rect.width * stretch
    const h = rect.height * c
    return Qt.rect(atStart ? rect.x : rect.x + rect.width - w, rect.y + (rect.height - h) / 2, w, h)
}

function matrixFor(width, height, motionVertical, atStart, compress, stretch) {
    if (stretch === 1)
        return Qt.matrix4x4()
    const c = compress === false ? 1 : 1 / stretch
    if (motionVertical) {
        const tx = (width / 2) * (1 - c)
        const ty = atStart ? 0 : height * (1 - stretch)
        return Qt.matrix4x4(c, 0, 0, tx, 0, stretch, 0, ty, 0, 0, 1, 0, 0, 0, 0, 1)
    }
    const ty = (height / 2) * (1 - c)
    const tx = atStart ? 0 : width * (1 - stretch)
    return Qt.matrix4x4(stretch, 0, 0, tx, 0, c, 0, ty, 0, 0, 1, 0, 0, 0, 0, 1)
}
