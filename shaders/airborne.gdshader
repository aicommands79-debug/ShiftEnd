shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_disabled;

// Six broad steam puffs and a trail of smaller grains share one instanced draw.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform float vapor;
uniform float phase;
uniform float disturbance;
varying float plume;
varying float opacity;
varying float seed;

void vertex() {
    float i = float(INSTANCE_ID);
    seed = fract(i * 0.6180339 + phase);
    float r = fract(i * 0.37473 + phase * 7.7);
    float drift = fract(i * 0.15733 + phase * 3.1);
    plume = i < 10.0 ? 1.0 : 0.0;
    float t = fract(seed + TIME * mix(0.28 + 0.12 * r, 0.29, plume));
    opacity = smoothstep(0.0, 0.13, t) * (1.0 - smoothstep(0.54, 1.0, t));
    vec3 offset;
    float size;
    if (i >= 6.0 && i < 10.0) {
        offset = vec3((r-.5)*3.7+1.1*sin(3.14*t+seed),-2.94+.27*sin(5.*t+i),4.*(t-.5));
        size = 2.25 + drift;
        opacity *= vapor * .26;
    } else if (plume > 0.5) {
        // Condensate issuing down from the union, then curling into the draft.
        offset = vec3(0.58 * sin(t * 4.2 + phase) * t, -t * 1.65, (r - 0.5) * t);
        size = 0.23 + t * (1.2 + drift);
        opacity *= vapor * 0.52;
    } else {
        offset = vec3((r - 0.5) * 2.4, -t * (2.1 + t * 1.2), (drift - 0.5) * 3.6);
        offset.x += 0.27 * sin(t * 5.0 + i);
        size = mix(0.011, 0.041, r);
        opacity *= 0.10 + 0.84 * disturbance;
    }
    vec4 center = VIEW_MATRIX * MODEL_MATRIX * vec4(offset, 1.0);
    opacity *= smoothstep(0.18, 0.95, -center.z) * (1.0 - smoothstep(7.2, 11.8, -center.z));
    MODELVIEW_MATRIX = mat4(vec4(1,0,0,0), vec4(0,1,0,0), vec4(0,0,1,0), center);
    MODELVIEW_NORMAL_MATRIX = mat3(1.0);
    VERTEX.xy *= size;
}

void fragment() {
    vec2 q = UV * 2.0 - 1.0;
    float mask = 1.0 - smoothstep(0.04, 1.0, dot(q,q));
    if (plume > 0.5) {
        vec2 uv = UV * 0.38 + vec2(seed, TIME * -0.068);
        float billows = texture(noise_tex, uv).g * 0.68
                      + texture(noise_tex, uv.yx * 1.65 - vec2(TIME * 0.02, seed)).r * 0.32;
        mask *= smoothstep(0.28, 0.75, billows);
    }
    ALBEDO = tint;
    EMISSION = tint * .038;
    ROUGHNESS = 1.0;
    ALPHA = mask * opacity;
}
