shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D oxide : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 paint : source_color;
uniform float wet = 0.0;
varying vec3 p;
varying vec3 n;

void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec2 uv=mix(vec2(p.x+p.z,p.y),p.xz,abs(n.y));
	vec3 chips=texture(oxide,uv*.38).rgb;
	vec3 soot=texture(oxide,uv*vec2(.076,.11)).rgb;
	float seep=texture(oxide,uv*vec2(.62,.052)).g;
	float drip=smoothstep(.46,.77,seep*.67+soot.r*.46);
	float dirt=clamp(chips.r*.74+chips.b*.35+soot.r*.61,0.,1.3);
	float rust=smoothstep(.53,.82,soot.g*.61+chips.g*.39)*smoothstep(.29,.7,1.-chips.r);
	float ao=mix(.36,1.,smoothstep(0.,.64,p.y));
	float tile=step(.97,abs(n.y))*step(p.y,.12);
	vec2 panel=abs(fract(uv*vec2(1.,.5)+.5)-.5);
	float groove=smoothstep(.482,.494,max(panel.x,panel.y));
	float metal=1.-groove*tile*.76;
	float edge=smoothstep(.458,.482,max(panel.x,panel.y))*(1.-groove);
	vec3 color=mix(paint,vec3(.148,.037,.014),rust*.75);
	ALBEDO=color*dirt*mix(ao,1.,tile)*metal*(1.-.62*drip)+tile*edge*.028;
	ROUGHNESS=clamp(.42+.4*chips.b-.28*drip-.25*wet,.17,.88);
	METALLIC=.29;
	SPECULAR=.44;
	NORMAL_MAP=vec3(.5+(chips.gb-.5)*.21,1.);
}
