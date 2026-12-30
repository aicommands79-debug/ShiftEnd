shader_type spatial;
uniform sampler2D oxide : repeat_enable, filter_linear_mipmap;
varying vec3 world;
varying vec3 face;
varying vec4 finish;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 face=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 finish=INSTANCE_CUSTOM;
}
void fragment(){
 vec2 q=abs(face.y)>.5?world.xz:vec2(world.x+world.z,world.y);
 vec2 uv=q*vec2(.5,1.);
 vec2 d=abs(fract(uv)-.5);
 vec2 aa=max(fwidth(uv),vec2(.001));
 vec2 seam=smoothstep(vec2(.488)-aa,vec2(.495)+aa,d);
 float edge=max(seam.x,seam.y);
 float screw=1.-smoothstep(.009,.022+length(aa),length((d-vec2(.46,.425))*vec2(2.,1.)));
 float grain=texture(oxide,q*.23).g-.5;
 float fine=texture(oxide,q*vec2(.72,3.)).r-.5;
 float bevel=sin(6.28318*clamp((max(d.x,d.y)-.464)*29.,0.,1.));
 float floor_mask=step(.6,face.y);
 vec2 local=abs(mod(world.xz+4.,8.)-4.);
 float pool=1.-smoothstep(.5,5.4,length(local));
 ALBEDO=finish.rgb*(1.+grain*.16+fine*.055+bevel*.13-edge*.52-screw*.7);
 ALBEDO*=mix(.83,1.23,pool*floor_mask);
 ROUGHNESS=clamp(.49+grain*.23+edge*.25-floor_mask*.17,.2,.95);
 METALLIC=.32;
 EMISSION=finish.rgb*max(0.,finish.a-1.)*.83+vec3(.055,.1,.09)*pool*pool*floor_mask;
 NORMAL_MAP=vec3(.5+fine*.035,.5+grain*.045,1.);
}