#version 450

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float itemWidth;
    float itemHeight;
    int barCount;
    int styleMode;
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

float quadraticSpline(float u) {
    int n = ubuf.barCount;
    if (n < 2) return sampleBar(0);
    if (u <= 0.0) return sampleBar(0);
    if (u >= float(n - 1)) return sampleBar(n - 1);

    if (u < 0.5) {
        float t = u * 2.0;
        float p0 = sampleBar(0);
        float p1 = sampleBar(1);
        return (1.0 - 0.5 * t * t) * p0 + (0.5 * t * t) * p1;
    }

    if (u > float(n - 1) - 0.5) {
        float t = (float(n - 1) - u) * 2.0;
        float pLast = sampleBar(n - 1);
        float pPrev = sampleBar(n - 2);
        return (1.0 - 0.5 * t * t) * pLast + (0.5 * t * t) * pPrev;
    }

    int k = int(floor(u + 0.5));
    float t = u - float(k) + 0.5;
    float p0 = sampleBar(k - 1);
    float p1 = sampleBar(k);
    float p2 = sampleBar(k + 1);
    return 0.5 * (1.0 - t) * (1.0 - t) * p0 + (0.5 + t - t * t) * p1 + 0.5 * t * t * p2;
}

float barSDF(float posInSlot, float yFromBase, float margin, float barWidth, float barH) {
    float r = barWidth * 0.5;
    vec2 p = vec2(posInSlot - (margin + r), yFromBase);
    float capY = max(0.0, barH - r);
    p.y -= clamp(p.y, 0.0, capY);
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

    if (px < ubuf.inset || px > (ubuf.itemWidth - ubuf.inset) || py > baseY) {
        fragColor = vec4(0.0);
        return;
    }

    float xInDraw = px - ubuf.inset;
    float yFromBase = baseY - py;

    if (ubuf.styleMode == 0) {
        // Style 0: Bars
        float slotWidth = drawWidth / float(n);
        float barWidth = slotWidth * (1.0 - ubuf.gapRatio);
        float margin = (slotWidth - barWidth) * 0.5;

        float slotIdxF = floor(xInDraw / slotWidth);
        int barIdx = int(slotIdxF);
        if (barIdx < 0) barIdx = 0;
        else if (barIdx >= n) barIdx = n - 1;

        float posInSlot = xInDraw - slotIdxF * slotWidth;
        float barLevel = sampleBar(barIdx);
        float barH = max(barWidth, barLevel * drawHeight);

        float d = barSDF(posInSlot, yFromBase, margin, barWidth, barH);
        float aa = 1.0;
        float barMask = 1.0 - smoothstep(-aa, aa, d);

        float intensity = clamp(barH / max(drawHeight, 0.001), 0.0, 1.0);
        vec4 barColor = mix(ubuf.colorAlt, ubuf.colorMain, intensity);

        float alpha = barMask * barColor.a * ubuf.qt_Opacity;
        fragColor = vec4(barColor.rgb * alpha, alpha);

    } else if (ubuf.styleMode == 1) {
        // Style 1: Wave Outlined
        float step = n > 1 ? drawWidth / float(n - 1) : 0.0;
        float u = step > 0.0 ? clamp(xInDraw / step, 0.0, float(n - 1)) : 0.0;
        float curveVal = clamp(catmullRom(u), 0.0, 1.0) * drawHeight;

        float dist = yFromBase - curveVal;
        float aa = 1.0;
        float fillMask = (1.0 - smoothstep(-aa, aa, dist)) * smoothstep(-aa, aa, yFromBase);

        float gradT = clamp(yFromBase / max(drawHeight, 0.001), 0.0, 1.0);
        vec4 waveColor = mix(ubuf.colorMain, ubuf.colorAlt, gradT) * 0.7;

        float strokeMask = 1.0 - smoothstep(0.0, aa * 2.0, abs(dist) - 1.0);
        vec4 strokeColor = ubuf.colorAlt;

        float alpha = max(fillMask * waveColor.a, strokeMask * strokeColor.a * 0.9) * ubuf.qt_Opacity;
        vec3 rgb = mix(waveColor.rgb, strokeColor.rgb, strokeMask * 0.5);
        fragColor = vec4(rgb * alpha, alpha);

    } else {
        // Style 2: Pure Wave
        float step = n > 1 ? drawWidth / float(n - 1) : 0.0;

        float uMain = step > 0.0 ? clamp(xInDraw / step, 0.0, float(n - 1)) : 0.0;
        float hMain = clamp(quadraticSpline(uMain), 0.0, 1.0) * drawHeight;
        float distMain = yFromBase - hMain;
        float aa = 1.0;
        float maskMain = (1.0 - smoothstep(-aa, aa, distMain)) * smoothstep(-aa, aa, yFromBase);

        float xShadow = xInDraw / 1.02;
        float uShadow = step > 0.0 ? clamp(xShadow / step, 0.0, float(n - 1)) : 0.0;
        float rawShadow = clamp(quadraticSpline(uShadow), 0.0, 1.0);
        float hShadow = (rawShadow * drawHeight * 1.05) + min(10.0, rawShadow * 20.0);
        float distShadow = yFromBase - hShadow;
        float maskShadow = (1.0 - smoothstep(-aa, aa, distShadow)) * smoothstep(-aa, aa, yFromBase);

        vec4 colShadow = vec4(ubuf.colorAlt.rgb, ubuf.colorAlt.a * 0.4) * maskShadow;
        vec4 colMain = ubuf.colorMain * maskMain;

        vec4 color = colMain + colShadow * (1.0 - colMain.a);
        fragColor = color * ubuf.qt_Opacity;
    }
}
