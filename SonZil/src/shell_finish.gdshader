shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// The finish continues through adjacent wall segments and wraps the window reveals.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform int finish = 0; // 0 plaster, 1 linoleum, 2 acoustic panels, 3 painted trim
uniform bool emergency = false;
uniform bool space = false;
varying vec3 p;
varying vec3 n;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float hash(vec2 v) {
	vec3 h = fract(v.xyx * vec3(0.1031,0.11369,0.13787));
	h += dot(h, h.yzx + 19.19);
	return fract((h.x + h.y) * h.z);
}

// Slightly worn seams that do not shimmer on the far side of the room.
float joints(vec2 v, float w) {
	vec2 d = .5 - abs(fract(v) - .5);
	vec2 aa = max(fwidth(v), vec2(.0001));
	vec2 m = min(vec2(1.), vec2(2.*w)/aa) * (1. - smoothstep(vec2(w)-aa*.45,vec2(w)+aa*.45,d));
	return max(m.x,m.y);
}

void fragment() {
	vec2 uv = abs(n.y) > .64 ? p.xz : (abs(n.x) > .64 ? p.zy : p.xy);
	uv += p.y * abs(n.y) * .61;
	float coarse = texture(grain, uv * .143).r;
	float grit = texture(grain, uv * 1.3).r;
	float fine = texture(grain, uv * 4.23).r;
	vec2 edge = vec2(5.,7.5) - abs(p.xz);
	float ao = mix(.4,1.,smoothstep(.0,.47,edge.x+abs(n.x)*.6))
			* mix(.4,1.,smoothstep(.0,.47,edge.y+abs(n.z)*.6));
	ao *= mix(.36,1.,smoothstep(0.,.55,min(3.8 - p.y, p.y)+abs(n.y)*.6));
	vec3 base = COLOR.rgb;
	float rough = .67;
	float bump = .21;

	if (finish == 0) {
		// Lower coat of old teal oil paint, chipped at the rail, scuffed near floor level.
		float drip = texture(grain, uv*vec2(.67,.067)).r;
		float old = coarse*.56 + grit*.30 + fine*.14;
		float chipped = smoothstep(.665,.715,old + .10 * (1.-smoothstep(0.,.3,abs(1.28-p.y))));
		float damp = smoothstep(.47,.79,coarse + .26 * (drip-.5) + .15 * (grit-.5));
		float lower = 1. - smoothstep(1.278,1.286,p.y + (fine-.5)*.018);
		base = mix(vec3(.57,.55,.46),vec3(.085,.219,.187),lower);
		base = mix(base,vec3(.34,.29,.225),chipped);
		base *= mix(vec3(1.),vec3(.47,.43,.44),damp);
		base *= .78 + .28 * drip + .16 * coarse;
		rough = .84 - lower * .35 + .16 * (fine-.5);
	} else if (finish == 1) {
		vec2 grid = uv * 2.;
		float tile = hash(floor(grid));
		float grout = joints(grid,.006);
		float skim = joints(grid,.014);
		float pebbles = smoothstep(.59,.78,fine)-smoothstep(.58,.79,1.-fine);
		float dirt = smoothstep(.44,.73,coarse + .23*(grit-.5));
		float traffic = smoothstep(.65,1.6,abs(p.x))*(1.-smoothstep(2.8,4.1,abs(p.x)));
		base = mix(vec3(.242,.244,.211),vec3(.33,.327,.276),tile);
		base *= 1. + .52 * pebbles - .39*dirt - .14*traffic - .12*skim - .62*grout;
		rough = .35 + .20 * dirt + .19 * traffic + .14 * skim + .10 * (grit-.5);
		bump = .083;
		// Analytic, broken window reflections on the waxed floor.
		vec3 ray = normalize(p-CAMERA_POSITION_WORLD);
		vec3 hit = p + vec3(ray.x,-ray.y,ray.z) * ((-5.-p.x) / min(-.01,ray.x));
		hit.yz += vec2(grit-.5,coarse-.5)*.62;
		float refl = smoothstep(.95,1.65,hit.y) * (1.-smoothstep(2.85,3.60,hit.y))
				* (1.-smoothstep(1.08,1.69,abs(mod(hit.z,3.6)-1.8))) * (1.-smoothstep(6.8,7.25,abs(hit.z)));
		float fresnel = pow(1.-max(0.,-ray.y),2.);
		EMISSION = (space ? vec3(.29,.035,.008) : vec3(.068,.158,.207)) * refl
				* (1.-grout) * fresnel * (1.-dirt*.8) * (emergency ? .35 : 1.);
	} else if (finish == 2) {
		vec2 v = uv / vec2(.625,.625);
		float tile = hash(floor(v));
		float leaks = smoothstep(.49,.74,coarse*.83+grit*.17);
		base = mix(vec3(.395,.415,.375),vec3(.49,.505,.48),tile);
		base *= 1.-joints(v,.008)*.62 - joints(v,.021)*.14;
		base *= mix(vec3(1.),vec3(.57,.47,.38),leaks);
		rough = .92;
	} else {
		ao = mix(ao,1.,.55);
		rough = .50 + .23 * (coarse-.5);
		base *= .76 + .45 * coarse;
	}
	ALBEDO = base * ao * (.75 + .26*grit + .24*fine);
	ROUGHNESS = rough;
	SPECULAR = finish == 1 ? .37 : .24;
	NORMAL_MAP = vec3(.5 + bump * (grit-.5),.5 + bump * (fine-.5),1.);
}
