shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;

void fragment(){
    vec2 d = UV * 2.0 - 1.0;
    ALBEDO = vec3(.006,.009,.012);
    ALPHA = COLOR.a * pow(max(0.,1.-dot(d,d)),2.);
}
