shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;

// UV in metres, UV2.x selects the finish. COLOR contains the sRGB paint swatch.
void fragment() {
    vec3 dye = COLOR.rgb;
    float finish = UV2.x;
    vec2 p = UV;
    float dirt = texture(grain,p*1.65).r;
    float fleck = texture(grain,p*6.4).r;
    ROUGHNESS = 0.7;
    if (finish < 0.5) {
        // Old varnish with pores, rippling growth bands and cloudy worn patches.
        float wave = texture(grain,p*vec2(0.22,0.61)).r;
        float y = p.y + 0.026 * wave + 0.0025 * dirt;
        float fibre = texture(grain,vec2(0.28*p.x,9.5*y)).r;
        float streak = texture(grain,vec2(0.13*p.x,1.97*y)).r;
        float bands = 0.5+0.5*sin(385.0*y+6.1*streak);
        float age = smoothstep(0.50,0.89,dirt*.64+fleck*.36);
        float tint = 0.21+0.64*fibre+0.59*streak+0.19*wave+0.16*bands;
        dye *= tint;
        dye = mix(dye,vec3(.84,.69,.48),age*.44);
        ROUGHNESS = clamp(.26+.26*age+.19*fibre,.2,.68);
    } else if (finish < 1.5) {
        // Enamel worn to a warmer alloy in patches.
        float chip = smoothstep(0.73,0.81,dirt*0.56+fleck*0.44);
        dye = mix(dye*(.76+.48*dirt),vec3(.54,.45,.34),chip);
        METALLIC = .39+.36*chip;
        ROUGHNESS = .45+.21*fleck;
    } else if (finish < 2.5) {
        METALLIC = .72;
        ROUGHNESS = .25+.22*dirt;
    } else if (finish < 3.5) {
        // Exercise book.
        float ruled = smoothstep(.83,1.,sin(p.y*716.0));
        float visible = 1.0-smoothstep(.001,.0045,fwidth(p.y));
        dye *= vec3(1.) - visible*ruled*vec3(.36,.22,.14);
        dye *= (.92+.12*dirt);
        ROUGHNESS = .86;
    } else if (finish < 4.5) {
        dye *= .71+.37*fleck+.19*dirt;
        ROUGHNESS = .82;
    } else {
        EMISSION = dye*3.5;
    }
    ALBEDO = dye*dye;
}
