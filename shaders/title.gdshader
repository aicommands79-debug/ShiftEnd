shader_type canvas_item;
uniform float dim = 0.;
void fragment() {
	vec2 p=UV;
	float pulse=sin(TIME*2.15)*.5+sin(TIME*3.7)*.3+sin(TIME*12.)*.2;
	float lamp=1.-smoothstep(.02,.24,length((p-vec2(.493,.144))*vec2(1.7,1.)));
	vec3 rgb=texture(TEXTURE,p).rgb;
	rgb*=1.+lamp*pulse*.19;
	rgb*=1.-smoothstep(.77,1.,p.y)*.56;
	rgb*=.82+.18*smoothstep(.18,.52,p.x);
	rgb=mix(vec3(dot(rgb,vec3(.26,.65,.09)))*vec3(1.06,1.,.91),rgb,.13);
	COLOR=vec4(rgb*(1.-dim),1.);
}
