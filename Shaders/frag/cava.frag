#version 450

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float itemWidth;
    float itemHeight;
    int barCount;
    int styleMode; // 0 = bars, 1 = wave
    float inset;
    float amplitudeScale;
    float gapRatio;
    vec4 colorMain;
    vec4 colorAlt;
} ubuf;

layout(binding = 1) uniform sampler2D dataTex;

float sampleBar(int i) {
    int n = ubuf.barCount;
    int ci = (i < 0) ? 0 : ((i >= n) ? (n - 1) : i);
    float u = (float(ci) + 0.5) / float(n);
    return texture(dataTex, vec2(u, 0.5)).r;
}

// Catmull-Rom cubic spline for smooth wave peaks
float catmullRom(float u) {
    int i1 = int(floor(u));
    float t = u - float(i1);
    float p0 = sampleBar(i1 - 1);
    float p1 = sampleBar(i1);
    float p2 = sampleBar(i1 + 1);
    float p3 = sampleBar(i1 + 2);

    float a = -0.5 * p0 + 1.5 * p1 - 1.5 * p2 + 0.5 * p3;
    float b = p0 - 2.5 * p1 + 2.0 * p2 - 0.5 * p3;
    float c = -0.5 * p0 + 0.5 * p2;
    float d = p1;
    return ((a * t + b) * t + c) * t + d;
}

// Signed distance to capped vertical pill bar
float barSDF(float posInSlot, float yFromBase, float margin, float barWidth, float barH) {
    float r = barWidth * 0.5;
    // Position relative to the center of the bar
    vec2 p = vec2(posInSlot - (margin + r), yFromBase);
    // The vertical straight part of the bar goes from y=0 to y=capY
    float capY = max(0.0, barH - r);
    // Snap the reference point to the closest spot on that central vertical line segment
    p.y -= clamp(p.y, 0.0, capY);
    // Euclidean distance to that line segment, minus radius
    return length(p) - r;
}

void main() {
    int n = ubuf.barCount;
    if (n < 1) {
        fragColor = vec4(0.0);
        return;
    }

    float px = qt_TexCoord0.x * ubuf.itemWidth;
    float py = qt_TexCoord0.y * ubuf.itemHeight;

    float baseY = ubuf.itemHeight - ubuf.inset;
    float drawWidth = max(1.0, ubuf.itemWidth - 2.0 * ubuf.inset);
    float visibleHeight = max(1.0, ubuf.itemHeight - ubuf.inset);
    float drawHeight = visibleHeight * ubuf.amplitudeScale;

    // Bounds check within drawing area
    if (px < ubuf.inset || px > (ubuf.itemWidth - ubuf.inset) || py > baseY) {
        fragColor = vec4(0.0);
        return;
    }

    float xInDraw = px - ubuf.inset;
    float yFromBase = baseY - py;

    if (ubuf.styleMode == 1) {
        // --- Wave mode (smooth Catmull-Rom spline wave) ---
        float step = n > 1 ? drawWidth / float(n - 1) : 0.0;
        float u = step > 0.0 ? clamp(xInDraw / step, 0.0, float(n - 1)) : 0.0;
        float curveVal = clamp(catmullRom(u), 0.0, 1.0) * drawHeight;

        float dist = yFromBase - curveVal;
        float aa = max(fwidth(dist), 0.001);
        float fillMask = 1.0 - smoothstep(-aa, aa, dist);
        fillMask *= smoothstep(-aa, aa, yFromBase);

        // Vertical gradient: alt at peak, main at base, matching theme palette
        float gradT = clamp(yFromBase / max(drawHeight, 0.001), 0.0, 1.0);
        vec4 waveColor = mix(ubuf.colorMain, ubuf.colorAlt, gradT) * 0.7;

        // Crisp top stroke along wave crest
        float strokeMask = 1.0 - smoothstep(0.0, aa * 2.0, abs(dist) - 1.0);
        vec4 strokeColor = ubuf.colorAlt;

        float alpha = max(fillMask * waveColor.a, strokeMask * strokeColor.a * 0.9) * ubuf.qt_Opacity;
        vec3 rgb = mix(waveColor.rgb, strokeColor.rgb, strokeMask * 0.5);
        fragColor = vec4(rgb * alpha, alpha);
    } else {
        // --- Bars mode (antialiased pill capsules) ---
        float slotWidth = drawWidth / float(n);
        float barWidth = slotWidth * (1.0 - ubuf.gapRatio);
        float margin = (slotWidth - barWidth) * 0.5;

        float slotIdxF = floor(xInDraw / slotWidth);
        int barIdx = int(slotIdxF);
        if (barIdx < 0) {
            barIdx = 0;
        } else if (barIdx >= n) {
            barIdx = n - 1;
        }
        float posInSlot = xInDraw - slotIdxF * slotWidth;

        float barLevel = sampleBar(barIdx);
        float barH = max(barWidth, barLevel * drawHeight);

        float d = barSDF(posInSlot, yFromBase, margin, barWidth, barH);

        // Hardcode AA to ~1.0 pixels instead of using fwidth(d).
        // Because 'd' is already mapped 1:1 with screen pixels, this provides perfect
        // antialiasing without spiking at the slot boundaries.
        float aa = 1.0;
        float barMask = 1.0 - smoothstep(-aa, aa, d);

        float intensity = clamp(barH / max(drawHeight, 0.001), 0.0, 1.0);
        vec4 barColor = mix(ubuf.colorAlt, ubuf.colorMain, intensity);

        float alpha = barMask * barColor.a * ubuf.qt_Opacity;
        fragColor = vec4(barColor.rgb * alpha, alpha);
    }
}
