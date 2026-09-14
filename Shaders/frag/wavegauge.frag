#version 450

// Battery wave fill (PowerProfile's WaveBatteryGauge): translucent wave level
// clipped to a procedural rounded rect. Pure SDF, no textures. QML color
// uniforms arrive premultiplied.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float itemWidth;
    float itemHeight;
    float fill;
    float phase;
    float amplitude;
    float radius;
    vec4 colorWave;
} ubuf;

float sdRoundRect(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - (b - vec2(r));
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void main() {
    float px = qt_TexCoord0.x * ubuf.itemWidth;
    float py = qt_TexCoord0.y * ubuf.itemHeight;

    // Rounded-rect clip (the battery body interior) computed procedurally.
    vec2 halfSize = vec2(ubuf.itemWidth, ubuf.itemHeight) * 0.5;
    float rrD = sdRoundRect(vec2(px, py) - halfSize, halfSize, ubuf.radius);
    float aaR = max(fwidth(rrD), 0.001);
    float mask = 1.0 - smoothstep(-aaR, aaR, rrD);
    if (mask <= 0.0) {
        fragColor = vec4(0.0);
        return;
    }

    float level = clamp(ubuf.fill, 0.0, 1.0);
    float yMid = (1.0 - level) * ubuf.itemHeight;
    float waveY = yMid + ubuf.amplitude * sin((px / max(ubuf.itemWidth, 1.0)) * 6.2831853 + ubuf.phase);

    float aa = max(fwidth(py), 0.001);
    float below = 1.0 - smoothstep(-aa, aa, waveY - py);

    // QML color uniforms arrive premultiplied; scaling the whole vec4 by the
    // wave/shape/opacity coverage keeps the output premultiplied.
    fragColor = ubuf.colorWave * (below * mask * ubuf.qt_Opacity);
}
