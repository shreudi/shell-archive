#version 450

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float itemWidth;
    float itemHeight;
    float capX;
    float endX;
    float filledWidth;
    float lineWidth;
    float amplitude;
    float k;
    float phase;
    float tcR;
    vec4 fillColor;
} ubuf;

float waveY(float x) {
    return ubuf.itemHeight * 0.5 + ubuf.amplitude * sin(ubuf.k * x + ubuf.phase);
}

float waveSlope(float x) {
    return ubuf.amplitude * ubuf.k * cos(ubuf.k * x + ubuf.phase);
}

void main() {
    if (ubuf.filledWidth <= 0.0 || ubuf.lineWidth <= 0.0) {
        fragColor = vec4(0.0);
        return;
    }

    float px = qt_TexCoord0.x * ubuf.itemWidth;
    float py = qt_TexCoord0.y * ubuf.itemHeight;
    float w = ubuf.lineWidth;
    float r = w * 0.5;
    float capX = ubuf.capX;
    float endX = ubuf.endX;

    // Left Cap (Full circle centered at capX)
    float d_left = length(vec2(px - capX, py - waveY(capX))) - r;

    // Right Cap Tangent Space Math
    float s_end = waveSlope(endX);
    float theta = atan(s_end);
    vec2 rel = vec2(px - endX, py - waveY(endX));

    // Transform to local tangent space (u2 = forward/back, v2 = up/down relative to wave)
    float u2 = dot(rel, vec2(cos(theta), sin(theta)));
    float v2 = dot(rel, vec2(-sin(theta), cos(theta)));

    // Exact SDF for the morphing rounded corner facing forward
    float tcR = clamp(ubuf.tcR, 1.0, r);
    float d_right = length(vec2(u2, max(abs(v2) - (r - tcR), 0.0))) - tcR;

    // Main Wave Band
    float yCurve = waveY(px);
    float s = waveSlope(px);
    float dy = py - yCurve;
    float d_band = abs(dy) / sqrt(1.0 + s * s) - r;

    // Combine Shapes with a spatial partition
    float d;
    if (endX <= capX) {
        // Track is too short for a band, just draw the left dot
        d = d_left;
    } else if (u2 > 0.0) {
        // We are strictly PAST the end point. Render only the right cap.
        // This stops the right cap from projecting a straight line backwards.
        d = d_right;
    } else {
        // We are BEHIND the end point. Render the wave and left cap.
        // Clip the wave at capX so it doesn't poke out the left side.
        float d_band_clipped = max(d_band, capX - px);
        d = min(d_band_clipped, d_left);
    }

    // Anti-aliasing and fill
    float aa = max(fwidth(d), 0.75);
    float alpha = (1.0 - smoothstep(-aa, aa, d)) * ubuf.fillColor.a * ubuf.qt_Opacity;

    if (alpha <= 0.0) {
        fragColor = vec4(0.0);
    } else {
        fragColor = vec4(ubuf.fillColor.rgb * alpha, alpha);
    }
}