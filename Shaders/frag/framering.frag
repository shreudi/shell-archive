#version 450

// Frame ring shader: renders the screen border frame ring with an SDF inner
// rounded-rect cutout and optional waterdrop notch cutout in a single pass.
// Eliminates full-screen mask FBOs and MultiEffect overhead.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float widthPx;
    float heightPx;
    float topThickness;
    float bottomThickness;
    float leftThickness;
    float rightThickness;
    float innerRadius;
    float notchW;
    float notchH;
    vec4 frameColor;
} ubuf;

float sdRoundRect(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - (b - vec2(r));
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float sdRect(vec2 p, vec2 b) {
    vec2 q = abs(p) - b;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
}

void main() {
    if (ubuf.qt_Opacity <= 0.0 || (ubuf.topThickness <= 0.0 && ubuf.bottomThickness <= 0.0 && ubuf.leftThickness <= 0.0 && ubuf.rightThickness <= 0.0)) {
        fragColor = vec4(0.0);
        return;
    }

    vec2 px = qt_TexCoord0 * vec2(ubuf.widthPx, ubuf.heightPx);

    float holeW = ubuf.widthPx - (ubuf.leftThickness + ubuf.rightThickness);
    float holeH = ubuf.heightPx - (ubuf.topThickness + ubuf.bottomThickness);

    float d_cut = 1.0;

    if (holeW > 0.0 && holeH > 0.0) {
        vec2 holeHalfSize = vec2(holeW, holeH) * 0.5;
        vec2 holeCenter = vec2(ubuf.leftThickness + holeHalfSize.x, ubuf.topThickness + holeHalfSize.y);
        float r = clamp(ubuf.innerRadius, 0.0, min(holeHalfSize.x, holeHalfSize.y));
        d_cut = sdRoundRect(px - holeCenter, holeHalfSize, r);
    }

    if (ubuf.notchW > 0.0 && ubuf.notchH > 0.0) {
        vec2 notchHalfSize = vec2(ubuf.notchW, ubuf.notchH) * 0.5;
        vec2 notchCenter = vec2(ubuf.widthPx * 0.5, notchHalfSize.y);
        float d_notch = sdRect(px - notchCenter, notchHalfSize);
        d_cut = min(d_cut, d_notch);
    }

    float aa = max(fwidth(d_cut), 0.001);
    // Inside cutout (d_cut < 0) -> alpha 0; Outside cutout (d_cut > 0) -> alpha 1
    float cov = smoothstep(-aa, aa, d_cut) * ubuf.qt_Opacity;

    fragColor = ubuf.frameColor * cov;
}
