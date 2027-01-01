#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float sel;
    vec2 resolution;
    vec4 base;
    vec4 accent;
};

void main() {
    vec2 uv = qt_TexCoord0;
    vec2 p = uv * resolution;
    float edge = resolution.x * (0.64 - sel * 0.01) - (p.y - resolution.y * 0.5) * 0.28;
    float d = p.x - edge;

    float panel = smoothstep(-0.75, 0.75, d);
    float stripe = smoothstep(-0.75, 0.75, d + 28.0) - smoothstep(-0.75, 0.75, d + 20.0);

    mat2 rot = mat2(0.707, -0.707, 0.707, 0.707);
    float rad = 0.42 * smoothstep(0.35, 1.0, uv.y) * smoothstep(0.6, 1.0, uv.x);
    float dots = 1.0 - smoothstep(rad - 0.08, rad + 0.08, length(fract(rot * p / 18.0) - 0.5));
    dots *= step(0.03, rad);

    vec3 col = mix(base.rgb, accent.rgb, max(panel, stripe));
    col = mix(col, base.rgb, dots * panel * 0.35);

    fragColor = vec4(col, 1.0) * qt_Opacity;
}
