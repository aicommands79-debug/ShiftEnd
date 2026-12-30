shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear;
uniform float danger;
uniform float hurt;
uniform float shock;
uniform float noise_gain = 1.;
float hash(vec2 p) {
	vec3 a=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
void fragment(){
	vec2 q=SCREEN_UV-.5;
	float t=floor(TIME*19.);
	float grit=hash(FRAGCOORD.xy+t)-.5;
	float scan=hash(vec2(floor(FRAGCOORD.y/4.),t))-.5;
	float edge=smoothstep(.063,.5,dot(q,q));
	float shift=(.002+danger*.005+shock*.024)*noise_gain;
	vec2 p=SCREEN_UV+vec2(scan*.04*shock*noise_gain,0.);
	vec3 color=vec3(texture(frame,p+q*shift).r,texture(frame,p).g,texture(frame,p-q*shift).b);
	color*=1.-edge*(.51+danger*.26);
	color+=vec3(.037*grit+.006*scan)*noise_gain;
	color=mix(color,vec3(dot(color,vec3(.28,.6,.12))),.16+.32*danger);
	color.r+=edge*hurt*.42;
	COLOR=vec4(color,1.);
}
