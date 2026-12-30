shader_type canvas_item;
uniform float fault = 0.0;
void fragment(){
	vec2 p = floor(FRAGCOORD.xy);
	vec3 seed = fract(p.xyx * .1031);
	seed += dot(seed,seed.yzx+33.33);
	float grain = fract((seed.x+seed.y)*seed.z);
	vec2 d = UV*2.-1.;
	float edge = smoothstep(.55,1.4,length(d));
	float line = step(2.,mod(p.y,3.));
	float band = smoothstep(.94,1.,sin(UV.y*44.-TIME*19.));
	COLOR = vec4(.012,.025,.019,.04*grain+.047*line+.19*edge+fault*band*.22);
}