#version 450

// Hugging card (MatusHugCard): one analytic silhouette for the signature
// edge-hugging panels — a rounded body unioned with up to four concave
// fillet flares. Single SDF coverage means no body/fillet blend seam and
// no 1px overlap hacks; geometry arrives entirely as uniforms.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float widthPx;
    float heightPx;
    vec4 bodyRect;  // x, y, w, h in pixels
    vec4 bodyRadii; // tl, tr, br, bl
    vec4 fillCol;   // straight (non-premultiplied) rgba
    vec4 filBox0;   // fillet box x0, y0, x1, y1 (wall side pre-extended by QML)
    vec4 filArc0;   // arc center x/y, radius; radius < 0 = fillet off
    vec4 filBox1;
    vec4 filArc1;
    vec4 filBox2;
    vec4 filArc2;
    vec4 filBox3;
    vec4 filArc3;
} ubuf;

float sdRoundRect(vec2 p, vec2 halfSize, float r) {
    vec2 q = abs(p) - (halfSize - vec2(r));
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float bodyCov(vec2 p) {
    vec2 halfSize = max(vec2(ubuf.bodyRect.z, ubuf.bodyRect.w) * 0.5, vec2(0.0));
    vec2 q = p - (ubuf.bodyRect.xy + vec2(ubuf.bodyRect.z, ubuf.bodyRect.w) * 0.5);
    // Per-corner radius by quadrant (same approximation as ripple.frag).
    float r = q.x < 0.0 ? (q.y < 0.0 ? ubuf.bodyRadii.x : ubuf.bodyRadii.w)
                        : (q.y < 0.0 ? ubuf.bodyRadii.y : ubuf.bodyRadii.z);
    r = clamp(r, 0.0, min(halfSize.x, halfSize.y));
    float d = sdRoundRect(q, halfSize, r);
    float aa = max(fwidth(d), 0.001);
    return 1.0 - smoothstep(-aa, aa, d);
}

// Concave fillet: the fillet box minus the arc disc. All distances here are
// negative inside: boxD is the standard box SDF, discD is negative outside
// the disc, so max() is negative exactly inside (box ∧ outside disc).
float filletCov(vec2 p, vec4 box, vec4 arc) {
    if (arc.z < 0.0)
        return 0.0;
    vec2 dB = max(box.xy - p, p - box.zw);
    float boxD = length(max(dB, vec2(0.0))) + min(max(dB.x, dB.y), 0.0);
    float discD = arc.z - length(p - arc.xy);
    float d = max(boxD, discD);
    float aa = max(fwidth(d), 0.001);
    return 1.0 - smoothstep(-aa, aa, d);
}

void main() {
    vec2 px = qt_TexCoord0 * vec2(ubuf.widthPx, ubuf.heightPx);

    float cov = bodyCov(px);
    cov = max(cov, filletCov(px, ubuf.filBox0, ubuf.filArc0));
    cov = max(cov, filletCov(px, ubuf.filBox1, ubuf.filArc1));
    cov = max(cov, filletCov(px, ubuf.filBox2, ubuf.filArc2));
    cov = max(cov, filletCov(px, ubuf.filBox3, ubuf.filArc3));

    float a = ubuf.fillCol.a * ubuf.qt_Opacity * cov;
    fragColor = vec4(ubuf.fillCol.rgb * a, a);
}
