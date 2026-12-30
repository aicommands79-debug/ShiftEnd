shader_type spatial;
render_mode unshaded;
float hash(vec3 p){
	p=fract(p*.1031);
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float noise(vec3 p){
	vec3 f=fract(p), i=floor(p);
	f=f*f*(3.-2.*f);
	return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),
	mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}
varying vec3 n;
void vertex(){ n=normalize(VERTEX); }
void fragment(){
	vec3 p=n*6.;
	float v=noise(p)*.62+noise(p*3.)*.26+noise(p*10.)*.12;
	float cloud=noise(p*2.3+TIME*.009)*.6+noise(p*8.)*.28+noise(p*24.)*.12;
	vec3 base=mix(vec3(.012,.12,.32),vec3(.14,.27,.19),smoothstep(.51,.53,v));
	base=mix(base,vec3(.95),smoothstep(.49,.71,cloud));
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	ALBEDO=base*smoothstep(-.55,.58,dot(n,normalize(vec3(-1,1,.3))))+rim*vec3(.15,.62,1.3);
}
