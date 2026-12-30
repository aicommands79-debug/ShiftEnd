shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform float on = 1.;
uniform vec3 band : source_color = vec3(1.,.45,.1);
varying vec3 local;
void vertex(){
	local=VERTEX;
}
void fragment(){
	vec3 paint=max(pow(max(COLOR.rgb,vec3(0.)),vec3(1.65)),vec3(.025));
	float groove=sin(dot(local,vec3(801.,498.,791.)))*sin(dot(local,vec3(371.,927.,493.)));
	ALBEDO=paint*(.92+.08*groove);
	ROUGHNESS=.54+groove*.09;
	METALLIC=local.y>-.034?.4:.12;
	EMISSION=paint*(.064+.105*on);
	if(local.z<-.139 && local.z>-.147 && length(local.xy)>.0585) {
		EMISSION+=band*.055*on;
	}
}
