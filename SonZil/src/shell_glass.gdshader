shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool space = false;
uniform bool emergency = false;
varying vec3 p;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}

float hash(vec2 v) {
	vec3 h = fract(v.xyx * vec3(.1031,.11369,.13787));
	h += dot(h, h.yzx + 19.19);
	return fract((h.x + h.y) * h.z);
}

vec3 city(vec3 back,vec2 q,float layer) {
	vec2 block = vec2(q.x/(5.+layer*3.),layer+.3);
	float id = hash(floor(block));
	float height = 1.8 + 5.6 * id + 2.*layer;
	float inside = step(q.y,height)*step(.035,fract(block.x));
	vec2 floors = q*vec2(.62,.41);
	float light = hash(floor(floors) + layer);
	vec2 aperture = abs(fract(floors)-.5);
	float lit = step(.853,light)*step(aperture.x,.255)*step(aperture.y,.217);
	vec3 wall = vec3(.013,.025,.042) * (.4 + layer * 1.9 + .4 * id);
	wall += lit * mix(vec3(.59,.28,.089),vec3(.08,.28,.35),step(.94,light));
	wall += .052*step(height-.13,q.y);
	return mix(back,wall,inside);
}

void fragment() {
	vec3 ray = normalize(p - CAMERA_POSITION_WORLD);
	vec2 pane = p.zy;
	float stain = texture(grain,pane*vec2(.84,.073)).r;
	float speck = texture(grain,pane*2.3).r;
	float run = texture(grain,vec2(pane.x*3.,pane.y*.53+TIME*.09)).r;
	float moisture = smoothstep(.61,.74,run+.31*(stain-.5));
	ray.zy += vec2(speck-.5,stain-.5)*(.003 + moisture*.038);
	vec2 sky = vec2(atan(ray.z,-ray.x),asin(clamp(ray.y,-1.,1.)));
	vec3 result;
	if (!space) {
		// Three depths of parallax: low city, nearby rooftops and sagging power lines.
		float cloud = texture(grain, sky*vec2(.47,1.02) + vec2(TIME*.0009,0.)).r;
		result = mix(vec3(.25,.53,.67),vec3(.021,.079,.126),smoothstep(.01,1.17,sky.y));
		float dist = length(sky - vec2(-.54,.38));
		result += vec3(.37,.58,.72) * exp(-4.4*dist);
		result *= .46 + .75*cloud;
		result += vec3(1.46,1.91,2.1) * (1.-smoothstep(.064,.068,dist));
		vec2 slope = ray.zy / max(.017,-ray.x);
		result = city(result,pane + slope*59.,1.);
		result = city(result,pane + slope*25.,0.);
		vec2 wires = pane + slope*4.3;
		float sag = 2.68 + .018 * pow(abs(mod(wires.x,18.)-9.),2.);
		float dy = min(abs(wires.y - sag), abs(wires.y - sag + .21));
		result *= .15+.85*smoothstep(.008,.026 + fwidth(wires.y),dy);
	} else {
		// A huge, copper crescent behind the glass, with a hot atmospheric limb.
		float nebula = texture(grain, sky*vec2(.27,.61)).r;
		float clouds = texture(grain, sky*.82).r;
		result = vec3(.006,.004,.02) + vec3(.38,.065,.025)*pow(nebula,3.)*clouds;
		vec2 stars = sky * 61.;
		float id = hash(floor(stars));
		float star = length(fract(stars) - .5 - vec2(.33*fract(id*45.),.3*fract(id*192.)));
		result += step(.83,id)*vec3(1.,.8,.6)*pow(id,8.) * (1.-smoothstep(.0,.16,star))*3.;
		vec2 planet = sky - vec2(-.68,.085);
		float d = length(planet) - .43;
		float rim = exp(-11.*abs(d));
		vec3 flare = vec3(1.,.18,.037)*(.22 + smoothstep(-.3,.4,planet.y-.7*planet.x));
		result += flare*rim;
		result = mix(vec3(.009,.003,.008) + flare * rim * (clouds*.9+nebula*.47),
				result,smoothstep(-.003,.003,d));
		result += vec3(1.8,.63,.21)*exp(-190.*abs(d));
	}
	float edge = min(min(p.y-.99,3.26-p.y),1.43-abs(mod(p.z,3.6)-1.8));
	float grime = (1.-smoothstep(.0,.23,edge)) * (.31+.57*stain) + moisture*.26;
	result *= (.76+.19*speck+.17*stain)*(1.-.84*grime);
	result += (emergency ? vec3(.082,.003,.004) : vec3(.022,.036,.04)) * (.23 + grime);
	ALBEDO = result * (emergency ? .3 : .84);
}
