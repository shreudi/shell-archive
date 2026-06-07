/*
 * Sharpen
 *
 * Enhance image clarity using an optimized 5-tap Laplacian cross-kernel.
 * Soft locks the alpha channel to prevent breaking compositor transparency.
 */

#version 300 es
precision highp float;

in vec2 v_texcoord;
uniform sampler2D tex;
out vec4 fragColor;

/**
 * Strength of the sharpening filter.
 * * @min 0.0
 * @max 2.0
 */
const float Sharpness = 0.07;

void main() {
    // Get the resolution of the texture to calculate 1-pixel offsets
    vec2 offset = 1.0 / vec2(textureSize(tex, 0));

    // Center pixel
    vec4 center = texture(tex, v_texcoord);

    // 4-tap cross neighbors (ignoring corners for performance and anti-aliasing compatibility)
    vec4 top    = texture(tex, v_texcoord + vec2(0.0,  offset.y));
    vec4 bottom = texture(tex, v_texcoord + vec2(0.0, -offset.y));
    vec4 left   = texture(tex, v_texcoord + vec2(-offset.x, 0.0));
    vec4 right  = texture(tex, v_texcoord + vec2( offset.x, 0.0));

    // Discrete Laplacian high-pass filter: (4 * Center) - Top - Bottom - Left - Right
    vec4 laplacian = (4.0 * center) - top - bottom - left - right;

    // Apply high-pass details to the center image
    vec3 adjustedColor = center.rgb + (Sharpness * laplacian.rgb);

    // Output the final color, strictly preserving original alpha to prevent window transparency bugs
    fragColor = vec4(adjustedColor, center.a);
}

// vim: ft=glsl
