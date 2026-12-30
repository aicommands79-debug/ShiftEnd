shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear;
uniform float shock = 0.;
uniform float danger : hint_range(0,1) = 0.;
uniform float dark : hint_range(0,1) = 0.;
uniform float injured = 0.;
uniform float cctv = 0.;
uniform float feed = 0.;
uniform float noise_gain = 1.0;
float hash(vec2 p) {
	vec3 a = fract(vec3(p.xyx) * vec3(.1031,.1030,.0973));
	a += dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
void fragment(){
	vec2 q = SCREEN_UV - vec2(0.5);
	float t = floor(TIME*24.);
	float grit = hash(FRAGCOORD.xy + vec2(t,t*3.1))-.5;
	float roll = smoothstep(.96,1.,sin(SCREEN_UV.y*7.0 - TIME*.55));
	float line = hash(vec2(floor(FRAGCOORD.y/2.),t))-.5;
	vec2 p = SCREEN_UV + vec2(line*roll*(.0005+.002*danger+.005*cctv+.008*shock)*noise_gain,0.);
	vec2 split = q * (.0007 + .010*danger*danger + .012*shock + .002*cctv) * noise_gain;
	vec3 color = vec3(texture(frame,p+split).r, texture(frame,p).g, texture(frame,p-split).b);
	color = mix(color, dot(color,vec3(.27,.64,.09))*vec3(.88,.94,.76),cctv*.88);
	// Remote security cameras have no flashlight; lift their exposure so the dark hall stays legible.
	color *= 1.0 + cctv * .24 + feed * .43;
	float edge = smoothstep(.053,.49,dot(q,q));
	color *= 1.0 - edge*(.16 + dark*.18 + danger*.13);
	float grain_mask = smoothstep(.002, .065, max(max(color.r, color.g), color.b));
	color += (.022*grit + .006*line + cctv*(grit*.10 - .035*mod(floor(FRAGCOORD.y),2.)))*noise_gain*grain_mask;
	color *= 1.0 - .49*shock*edge;
	color.r += (.2+.085*sin(TIME*5.)) * injured * edge;
	float luma = dot(color,vec3(.26,.65,.09));
	color = mix(vec3(luma)*vec3(1.035,1.008,.965),color,.18);
	COLOR=vec4(color*.94+vec3(.008,.008,.007),1.);
}
