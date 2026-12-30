shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D oxide : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 p;
varying vec3 n;

void vertex() {
    p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    n = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
    vec2 offset = vec2(p.x + p.z, p.y + p.z) * 0.031;
    vec3 grit = texture(oxide, UV + offset).rgb;
    // Keep the tide line local to the nearest deck. World UVs span tile seams.
    float height = mod(p.y + 0.8, 6.0) - 0.8;
    float basement = 1.0 - smoothstep(-3.0, -1.0, p.y);
    float gallery = smoothstep(4.5, 5.8, p.y);
    float drain = max(smoothstep(33.0, 40.0, abs(p.z)),
                      smoothstep(10.0, 18.0, p.z) * (1.0 - smoothstep(9.0, 14.0, abs(p.x))));
    float wet_zone = max(basement, drain) * (1.0 - gallery);
    float wash = texture(oxide, p.xz * 0.132 + p.y * 0.074).g;
    float tide = 1.0 - smoothstep(0.12, mix(0.85, 2.1, wet_zone), height);
    float damp = smoothstep(0.40, 0.74, wash + wet_zone * 0.20) * tide;
    damp *= mix(0.68, 1.0, wet_zone) * (1.0 - gallery * 0.76);
    float seam = smoothstep(0.0, 0.61, height);
    float ao = mix(0.42, 1.0, max(seam, abs(n.y)));
    vec3 paint = max(pow(max(COLOR.rgb,vec3(0.0)),vec3(1.26)), vec3(.029,.036,.041));
    ALBEDO = paint * (0.56 + 0.72 * grit.r) * ao * (1.0 - damp * 0.4);
    float corrosion = (1.0-smoothstep(.17,.46,grit.r)) * smoothstep(.28,.71,grit.g);
    ALBEDO = mix(ALBEDO,vec3(.19,.044,.019)*ao,corrosion*.81);
    vec2 wall = vec2(p.x+p.z, -p.y);
    vec3 scale = texture(oxide, mix(wall,p.xz,abs(n.y))*.18).rgb;
    float runs = texture(oxide,wall*vec2(.74,.073)).g;
    float leak = smoothstep(.42,.74,runs*.42+scale.g*.64);
    float flakes = smoothstep(.46,.62,scale.g*.54+grit.r*.46);
    float dust = smoothstep(.28,.67,scale.r) * max(0.,n.y);
    ALBEDO = mix(ALBEDO, vec3(.115,.06,.028)*ao, .6*flakes);
    ALBEDO *= (1.-.76*leak)*( .51+.55*grit.b);
    ALBEDO = mix(ALBEDO,vec3(.29,.244,.185)*(.29+.62*grit.b),dust*.48);
    vec2 planar = mix(wall,p.xz,abs(n.y));
    vec2 joint = abs(fract(planar*vec2(.625,1.25))-.5);
    vec2 width = max(fwidth(planar),vec2(.0005));
    vec2 groove = smoothstep(vec2(.487)-width,vec2(.498)+width,joint);
    float line = max(groove.x,groove.y)*(1.-smoothstep(.02,.11,length(width)));
    float rivet = 1.-smoothstep(.012,.025+length(width),length((joint-vec2(.456,.421))*vec2(1.6,.8)));
    float scuff = texture(oxide,planar*vec2(.65,4.3)).b;
    ALBEDO *= 1.-line*.49-rivet*.32;
    ALBEDO += vec3(.032,.043,.042)*smoothstep(.58,.81,scuff)*(.4+.6*damp);
    METALLIC = .16+.16*scuff;
    ROUGHNESS = .78+.13*grit.g-.42*damp;
    SPECULAR = .38;
    NORMAL_MAP = vec3(0.5 + (grit.b - 0.5) * 0.17, 0.5 + (grit.r - 0.6) * 0.17, 1.);
}
