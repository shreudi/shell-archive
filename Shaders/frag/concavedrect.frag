#version 450

// Concaved rectangle shader: renders a rounded rectangle body with up to 4
// concave corner flare fillets (SDF quarter-circle scoops) in a single draw pass.
// Analytical continuous SDF with zero bounding-box step discontinuities.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float widthPx;
    float heightPx;
    float bodyX;
    float bodyY;
    float bodyWidth;
    float bodyHeight;
    float topLeftRadius;
    float topRightRadius;
    float bottomLeftRadius;
    float bottomRightRadius;
    vec4 color;
    vec4 fillet0;
    vec4 fillet1;
    vec4 fillet2;
    vec4 fillet3;
} ubuf;

float sdBox(vec2 p, vec2 b) {
    vec2 d = abs(p) - b;
    return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

float sdRoundRect(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - (b - vec2(r));
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float evalFillet(vec2 px, vec4 f) {
    float fx = f.x;
    float fy = f.y;
    float size = f.z;
    int corner = int(f.w + 0.5);

    if (size <= 0.0 || corner < 0) {
        return 100000.0;
    }

    // Exact box bounds for the fillet
    vec2 halfSize = vec2(size * 0.5);
    vec2 boxCenter = vec2(fx, fy) + halfSize;
    float d_box = sdBox(px - boxCenter, halfSize);

    vec2 circleCenter;
    if (corner == 0) {
        // TopLeft: scoop at top-left, hollow circle centered at bottom-right of fillet box
        circleCenter = vec2(fx + size, fy + size);
    } else if (corner == 1) {
        // TopRight: scoop at top-right, hollow circle centered at bottom-left of fillet box
        circleCenter = vec2(fx, fy + size);
    } else if (corner == 2) {
        // BottomLeft: scoop at bottom-left, hollow circle centered at top-right of fillet box
        circleCenter = vec2(fx + size, fy);
    } else {
        // BottomRight: scoop at bottom-right, hollow circle centered at top-left of fillet box
        circleCenter = vec2(fx, fy);
    }

    // Inside hollow circle: length < size -> d_circle > 0 (outside solid scoop)
    // Outside hollow circle: length > size -> d_circle < 0 (inside solid scoop)
    float d_circle = size - length(px - circleCenter);

    // Intersection of box region and outer-circle region in SDF is max(d_box, d_circle)
    return max(d_box, d_circle);
}

float evalBody(vec2 px) {
    if (ubuf.bodyWidth <= 0.0 || ubuf.bodyHeight <= 0.0) {
        return 100000.0;
    }

    vec2 halfSize = vec2(ubuf.bodyWidth, ubuf.bodyHeight) * 0.5;
    vec2 center = vec2(ubuf.bodyX, ubuf.bodyY) + halfSize;
    vec2 p = px - center;

    float r = p.x < 0.0 ? (p.y < 0.0 ? ubuf.topLeftRadius : ubuf.bottomLeftRadius)
                        : (p.y < 0.0 ? ubuf.topRightRadius : ubuf.bottomRightRadius);
    r = clamp(r, 0.0, min(halfSize.x, halfSize.y));

    return sdRoundRect(p, halfSize, r);
}

void main() {
    if (ubuf.qt_Opacity <= 0.0) {
        fragColor = vec4(0.0);
        return;
    }

    vec2 px = qt_TexCoord0 * vec2(ubuf.widthPx, ubuf.heightPx);

    float d = evalBody(px);

    d = min(d, evalFillet(px, ubuf.fillet0));
    d = min(d, evalFillet(px, ubuf.fillet1));
    d = min(d, evalFillet(px, ubuf.fillet2));
    d = min(d, evalFillet(px, ubuf.fillet3));

    float aa = max(fwidth(d), 0.001);
    float cov = (1.0 - smoothstep(-aa, aa, d)) * ubuf.qt_Opacity;

    fragColor = ubuf.color * cov;
}
