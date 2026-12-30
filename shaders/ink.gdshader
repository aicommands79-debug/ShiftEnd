shader_type canvas_item;
float hash(vec2 p) {
	vec3 a=fract(vec3(p.xyx)*.1031);
	a+=dot(a,a.yzx+31.32);
	return fract((a.x+a.y)*a.z);
}
void fragment(){
	vec2 p = FRAGCOORD.xy;
	float n=hash(floor(p*.65))*.45+hash(floor(p*.2))*.25+hash(p)*.30;
	float scratch = smoothstep(.96,1.,hash(floor((p + vec2(p.y*.4,0.))*vec2(.07,.9))))*.45;
	COLOR.a*=clamp(.8+n*.46-scratch-smoothstep(.74,.94,n),0.,1.);
}
