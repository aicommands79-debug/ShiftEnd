shader_type sky;
uniform sampler2D oxide : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color;
float hash(vec2 p){
	vec3 q=fract(p.xyx*.1031);
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
void sky(){
	vec3 d=normalize(EYEDIR);
	vec2 uv = vec2(atan(d.z,d.x),asin(d.y));
	vec2 st=uv*119.;
	float rnd=hash(floor(st));
	float stars=smoothstep(.965,1.,rnd)*(1.-smoothstep(.04,.18,length(fract(st)-.5)));
	vec3 c=vec3(.002,.004,.011)+stars*1.8;
	vec2 q=vec2(uv.x+3.14159*.5,uv.y+.44);
	q.x=mod(q.x+3.14159,6.28318)-3.14159;
	vec2 q2=vec2(uv.x,uv.y+.42);
	if(abs(q2.x)<abs(q.x)){q=q2;}
	vec2 q3=vec2(abs(uv.x)-3.14159,uv.y+.39);
	if(abs(q3.x)<abs(q.x)){q=q3;}
	float r=length(q);
	float cres=clamp(.6+q.x*.48,.07,1.);
	c+=tint*(.15*exp(-abs(r-.561)*12.)+.62*exp(-abs(r-.561)*68.))*cres;
	if(r<.562){
		float h=sqrt(max(0.,.562*.562-r*r));
		vec2 tex=vec2(atan(q.x,h)*.33,q.y*1.65);
		float clouds=texture(oxide,tex*1.21).g*.54+texture(oxide,tex*vec2(1.5,6.5)).b*.56;
		float edge=pow(1.-h/.562,3.);
		c=tint*((.022+.46*clouds*clouds)*smoothstep(-.23,.52,q.x+q.y-.39*h)+edge*1.6*cres);
	}
	COLOR=c;
}
