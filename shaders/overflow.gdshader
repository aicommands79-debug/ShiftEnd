shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never;

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
// xyz = position of an impact on the slab. w = age in seconds.
uniform vec4 ripples[6];
varying vec2 world_uv;
varying float surface_y;

void vertex() {
    world_uv = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
    surface_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
    vec3 a = texture(noise_tex, world_uv * vec2(0.16, 0.49) + vec2(0.0, TIME * 0.043)).rgb;
    vec3 b = texture(noise_tex, world_uv * vec2(0.31, 0.1) - vec2(TIME * 0.029, 0.0)).rgb;
    float fresnel = pow(1.0 - clamp(abs(dot(NORMAL,VIEW)), 0.0, 1.0), 3.0);
    float crest = smoothstep(0.7,1.0,a.g * 0.55 + b.g * 0.58);
    vec2 slope = vec2(a.g - 0.5, b.g - 0.5) * vec2(0.17, 0.13);
    float froth = 0.0;
    for (int i = 0; i < 6; i++) {
        vec4 impact = ripples[i];
        if (impact.w <= 0.0 || impact.w >= 1.85 || abs(surface_y - impact.y) > 0.65) {
            continue;
        }
        vec2 radial = world_uv - impact.xz;
        float radius = length(radial);
        float d = radius - impact.w * 1.85;
        float band = (1.0 - smoothstep(0.05, 0.51, abs(d))) * (1.0 - smoothstep(0.1, 1.85, impact.w));
        float wave = sin(d * 23.0) * band;
        slope += radial / max(radius, 0.09) * vec2(0.26, -0.26) * wave;
        froth += max(0.0, wave);
    }
    ALBEDO = vec3(0.027, 0.089, 0.10) + crest * 0.078 + 0.16 * froth;
    NORMAL_MAP = vec3(clamp(vec2(0.5) + slope, vec2(0.0), vec2(1.0)), 1.0);
    ROUGHNESS = mix(0.13, 0.29, a.g) + crest * 0.13;
    SPECULAR = clamp(0.72 + froth * 0.23, 0.0, 1.0);
    METALLIC = 0.31;
    ALPHA = 0.65 + 0.31 * fresnel;
}
