#version 450

// Widget-canvas arrange grid: snap dots every gridSize px over brighter major
// guide lines every 5 cells (nebula WidgetScreen pattern). One fullscreen GPU
// pass; cell size and colors arrive as uniforms, so canvas resizes repaint free.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float widthPx;
    float heightPx;
    float gridSize;
    vec4 lineCol;
    vec4 dotCol;
} ubuf;

void main() {
    // Pixel-center coords: grid features land mid-pixel, so 1px lines stay crisp
    vec2 px = qt_TexCoord0 * vec2(ubuf.widthPx, ubuf.heightPx) + vec2(0.5);

    // Major guide lines every 5 cells
    float majorStep = ubuf.gridSize * 5.0;
    vec2 mf = fract(px / majorStep);
    vec2 majorDist = min(mf, 1.0 - mf) * majorStep;
    float lineMask = 1.0 - smoothstep(0.0, 1.0, min(majorDist.x, majorDist.y));

    // Snap dots on every cell corner
    vec2 gf = fract(px / ubuf.gridSize);
    vec2 gridDist = min(gf, 1.0 - gf) * ubuf.gridSize;
    float dotMask = 1.0 - smoothstep(0.6, 1.5, length(gridDist));

    // Premultiplied over: dots composite on top of the major lines
    vec4 linePx = ubuf.lineCol * lineMask * ubuf.qt_Opacity;
    vec4 dotPx = ubuf.dotCol * dotMask * ubuf.qt_Opacity;
    fragColor = dotPx + linePx * (1.0 - dotPx.a);
}
