#version 300 es
precision highp float;

in vec2 v_texcoord;
uniform sampler2D tex;
out vec4 fragColor;

// --- SETTINGS ---
const float VIB_VIBRANCE = 0.75;      // 0.0 to 1.0
const float CONTRAST = 1.01;          // 1.0 is default, >1.0 is punchier
const float SHARPEN_STRENGTH = 0.05;  // 0.0 to 1.0
const float SHADOWS = 0.95;           // <1.0 lifts shadows (0.7-0.95 range)
const float HIGHLIGHTS = 1.1;         // >1.0 compresses highlights (1.05-1.3 range)

// Constants
const vec3 VIB_RGB_BALANCE = vec3(1.0, 1.0, 1.0);
const vec3 VIB_coeffVibrance = VIB_RGB_BALANCE * -VIB_VIBRANCE;
const vec3 LumaCoeff = vec3(0.212656, 0.715158, 0.072186);

void main() {
    // 1. SHARPENING (Simple High-Pass)
    // We sample the neighbors to find edges
    vec2 texSize = vec2(textureSize(tex, 0));
    vec2 step = 1.0 / texSize;

    vec3 center = texture(tex, v_texcoord).rgb;
    vec3 left   = texture(tex, v_texcoord + vec2(-step.x, 0.0)).rgb;
    vec3 right  = texture(tex, v_texcoord + vec2(step.x, 0.0)).rgb;
    vec3 up     = texture(tex, v_texcoord + vec2(0.0, step.y)).rgb;
    vec3 down   = texture(tex, v_texcoord + vec2(0.0, -step.y)).rgb;

    // Contrast Adaptive-ish Sharpening logic
    vec3 edge = 4.0 * center - left - right - up - down;
    vec3 sharpened = center + edge * SHARPEN_STRENGTH;
    
    // 2. CONTRAST
    // Apply contrast around the 0.5 mid-point
    vec3 color = (sharpened - 0.5) * CONTRAST + 0.5;

    // 3. TONE CURVE (Shadows & Highlights)
    // Apply different power curves based on luminance
    float luma = dot(LumaCoeff, color);
    float shadowBlend = 1.0 - smoothstep(0.0, 0.5, luma);
    float highlightBlend = smoothstep(0.5, 1.0, luma);
    float midtoneBlend = 1.0 - shadowBlend - highlightBlend;

    vec3 shadowTone = pow(color, vec3(1.0 / SHADOWS));
    vec3 highlightTone = pow(color, vec3(1.0 / HIGHLIGHTS));
    vec3 midtoneTone = color;

    color = shadowBlend * shadowTone + midtoneBlend * midtoneTone + highlightBlend * highlightTone;

    // 4. VIBRANCE (Your original logic)
    float max_color = max(color.r, max(color.g, color.b));
    float min_color = min(color.r, min(color.g, color.b));
    float color_saturation = max_color - min_color;

    vec3 p_col = (sign(VIB_coeffVibrance) * color_saturation - 1.0) * VIB_coeffVibrance + 1.0;
    vec3 finalColor = mix(vec3(luma), color, p_col);

    // Clamp to prevent "glowing" pixels or color artifacts
    fragColor = vec4(clamp(finalColor, 0.0, 1.0), texture(tex, v_texcoord).a);
}

