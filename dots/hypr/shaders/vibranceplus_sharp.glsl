#version 300 es
precision highp float;

in vec2 v_texcoord;
uniform sampler2D tex;
out vec4 fragColor;

// --- COLOR SETTINGS ---
const float VIB_VIBRANCE = 0.70;
const float CONTRAST = 1.02;
const float SHADOWS = 0.97;
const float HIGHLIGHTS = 0.98;

// --- SHARPEN SETTINGS ---
const float SHARPEN_STRENGTH = 0.04; // Adjust: 0.1 (subtle) to 1.0 (harsh)
const float SHARPEN_RADIUS = 0.0009; // Approx 1 pixel offset. Decrease for 4K, increase for 1080p

// Constants
const vec3 VIB_RGB_BALANCE = vec3(1.0, 1.0, 1.0);
const vec3 VIB_coeffVibrance = VIB_RGB_BALANCE * -VIB_VIBRANCE;
const vec3 LumaCoeff = vec3(0.212656, 0.715158, 0.072186);

void main() {
    // 1. GET BASE PIXEL & SHARPEN
    // Using a 5-tap filter to save performance over a 9-tap grid
    vec3 center = texture(tex, v_texcoord).rgb;
    
    vec3 top    = texture(tex, v_texcoord + vec2(0.0, SHARPEN_RADIUS)).rgb;
    vec3 bottom = texture(tex, v_texcoord + vec2(0.0, -SHARPEN_RADIUS)).rgb;
    vec3 left   = texture(tex, v_texcoord + vec2(-SHARPEN_RADIUS, 0.0)).rgb;
    vec3 right  = texture(tex, v_texcoord + vec2(SHARPEN_RADIUS, 0.0)).rgb;

    // Apply basic Laplacian sharpening kernel
    vec3 color = center * (1.0 + 4.0 * SHARPEN_STRENGTH) - (top + bottom + left + right) * SHARPEN_STRENGTH;
    
    // Clamp early to prevent artifacting from the sharpen math
    color = clamp(color, 0.0, 1.0);
    
    // 2. CONTRAST
    color = (color - 0.5) * CONTRAST + 0.5;

    // Clamp to prevent negative numbers crashing the pow() function
    color = clamp(color, 0.0, 1.0);

    // 3. TONE CURVE
    float luma = dot(LumaCoeff, color);
    float shadowBlend = 1.0 - smoothstep(0.0, 0.5, luma);
    float highlightBlend = smoothstep(0.5, 1.0, luma);
    float midtoneBlend = 1.0 - shadowBlend - highlightBlend;

    vec3 shadowTone = pow(color, vec3(1.0 / SHADOWS));
    vec3 highlightTone = pow(color, vec3(1.0 / HIGHLIGHTS));
    vec3 midtoneTone = color;

    color = shadowBlend * shadowTone + midtoneBlend * midtoneTone + highlightBlend * highlightTone;

    // 4. VIBRANCE
    float max_color = max(color.r, max(color.g, color.b));
    float min_color = min(color.r, min(color.g, color.b));
    float color_saturation = max_color - min_color;

    vec3 p_col = (sign(VIB_coeffVibrance) * color_saturation - 1.0) * VIB_coeffVibrance + 1.0;
    vec3 finalColor = mix(vec3(luma), color, p_col);

    // Hardcoded alpha to 1.0 to prevent Wayland blur/damage tracking artifacts.
    fragColor = vec4(clamp(finalColor, 0.0, 1.0), 1.0);
}
