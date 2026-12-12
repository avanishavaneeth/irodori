#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float mode;
    float aspect;
};
layout(binding = 1) uniform sampler2D fromTex;
layout(binding = 2) uniform sampler2D toTex;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void main() {
    vec2 uv = qt_TexCoord0;
    vec2 d = (uv - 0.5) * vec2(aspect, 1.0);
    float r = length(d) / length(vec2(aspect, 1.0) * 0.5);
    float p = progress;
    vec4 c;
    if (mode < 0.5) {          // sand: grains fall away
        float n = hash(floor(uv * vec2(aspect, 1.0) * 220.0));
        float t = clamp(p * 2.0 - n * 0.6 - (1.0 - uv.y) * 0.4, 0.0, 1.0);
        vec2 q = uv - vec2((n - 0.5) * 0.1 * t, t * t * 0.7);
        vec4 grain = texture(fromTex, q);
        float keep = step(0.0, q.y) * (1.0 - smoothstep(0.6, 1.0, t));
        c = mix(texture(toTex, uv), grain, keep);
    } else if (mode < 1.5) {   // ripple opening from the centre
        float edge = p * 1.3 - 0.15;
        float wave = sin((r - edge) * 40.0) * 0.025 * exp(-abs(r - edge) * 10.0) * (1.0 - p);
        vec2 q = uv + normalize(d + 0.0001) * wave;
        c = mix(texture(toTex, q), texture(fromTex, q), smoothstep(edge - 0.04, edge + 0.04, r));
    } else {                   // swirl
        float a = sin(p * 3.14159) * (1.0 - r) * 5.0;
        vec2 s = mat2(cos(a), sin(a), -sin(a), cos(a)) * d;
        vec2 q = s / vec2(aspect, 1.0) + 0.5;
        c = mix(texture(fromTex, q), texture(toTex, q), smoothstep(0.3, 0.7, p));
    }
    fragColor = c * qt_Opacity;
}
