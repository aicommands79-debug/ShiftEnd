extends Node3D
## Each prop has a single batched mesh. All instances share the same shaders
## and advance in the renderer, including the suspended tissue and rising gas.

const OXIDE := preload("res://assets/models/oxide.png")
const CUTICLE := preload("res://assets/models/cuticle.png")
const HULL := """
shader_type spatial;
uniform sampler2D oxide : repeat_enable, filter_linear_mipmap;
uniform bool bed;
varying vec3 p;
void vertex() {
	p = VERTEX;
}
void fragment() {
	vec3 noise = texture(oxide, UV * 2.6).rgb;
	float leak = texture(oxide, p.xy * vec2(.75, .125) + p.z * .41).g;
	float salt = smoothstep(.42, .76, leak * .47 + noise.g * .61);
	float rust = (1. - smoothstep(.24, .51, noise.r)) * salt;
	vec3 coat = mix(COLOR.rgb, vec3(.158, .042, .01), rust * .68);
	coat *= (.57 + noise.b * .51 + noise.r * .42) * (1. - .52 * salt);
	coat *= .48 + .52 * smoothstep(0., .46, p.y);
	METALLIC = .22;
	ROUGHNESS = .57 + .33 * noise.g;
	if (bed) {
		vec2 d = (p.xz + vec2(.268, .039)) * vec2(1.6, 2.8);
		float pool = 1. - smoothstep(.69, .77, length(d) + .48 * noise.g - .25 * leak);
		pool = max(pool, smoothstep(.75, .91, noise.g * .7 + noise.b * .3));
		coat = mix(coat, vec3(.135, .005, .008) * (.25 + noise.r), pool);
		ROUGHNESS = mix(.81, .23, pool);
		METALLIC = 0.;
	}
	ALBEDO = coat;
	NORMAL_MAP = vec3(.5 + (noise.r - .55) * .19, .5 + (noise.b - .5) * .15, 1.);
}
"""
const GLASS := """
shader_type spatial;
uniform sampler2D oxide : repeat_enable, filter_linear_mipmap;
uniform bool ice;
varying vec3 p;
void vertex() {
	p = VERTEX;
}
void fragment() {
	float rim = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 2.4);
	float drip = texture(oxide, p.xy * vec2(1.84, .17) + p.z * .42).g;
	vec3 grit = texture(oxide, UV * 2.).rgb;
	float haze = smoothstep(.59, .93, grit.g * .52 + drip * .55);
	if (ice) {
		haze += .69 * smoothstep(.31, .57, abs(p.x) + .17 * grit.r);
		haze += .55 * (1. - smoothstep(.58, 1.15, p.y - grit.g * .25));
	}
	ALBEDO = mix(COLOR.rgb, vec3(.79, .93, .96), haze * .55);
	ROUGHNESS = .12 + .31 * haze;
	EMISSION = COLOR.rgb * (.095 + rim * .43 + haze * .15);
	ALPHA = clamp(.115 + rim * .73 + haze * .43, .09, .91);
}
"""
const ANATOMY := """
shader_type spatial;
uniform bool core;
uniform bool suspended;
uniform bool light_source;
void vertex() {
	if (core) {
		// The glint, iris and pupil follow the observer over the curved cornea.
		vec3 delta = VERTEX - vec3(0., 1.61, 0.);
		if (length(delta.xy) < .184 && VERTEX.z > .61) {
			vec3 observer = (CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz) * mat3(MODEL_MATRIX);
			vec3 gaze = normalize(observer - vec3(0., 1.61, .64));
			vec2 offset = gaze.xy * .076;
			VERTEX.xy += offset;
			VERTEX.z -= dot(delta.xy + offset * .5, offset) * 2.58;
		}
		if (!light_source || (length(delta.xy) < .184 && VERTEX.z > .61)) {
			float beat = pow(.5 + .5 * sin(TIME * 4.7), 6.);
			VERTEX.xyz += delta * .024 * beat;
		}
	} else if (suspended && (!light_source || distance(VERTEX, vec3(0., .95, .37)) < .18)) {
		// Vary the angle of each suspended body, keeping the feeding lines
		// attached. A specimen in front of the observer slowly turns to face them.
		float seed = dot(MODEL_MATRIX[3].xz, vec2(.85, 1.72));
		float t = TIME * 1.56 + seed;
		vec3 visitor = (CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz) * mat3(MODEL_MATRIX);
		float close = 1. - smoothstep(1.3, 4.7, length(visitor.xz));
		float drift = sin(seed * 1.25) * .59 + .13 * cos(t * .37);
		float turn = clamp(visitor.x / max(visitor.z, 1.), -.74, .74);
		float angle = mix(drift, turn, close) * (1. - smoothstep(1.9, 2.55, VERTEX.y));
		VERTEX.xz = mat2(vec2(cos(angle), -sin(angle)), vec2(sin(angle), cos(angle))) * VERTEX.xz;
		VERTEX.y += .019 * sin(t) * smoothstep(.31, .59, VERTEX.y);
		VERTEX.x += .016 * cos(t + VERTEX.y * 1.92);
	}
}
"""
const NEON := ANATOMY + """
void fragment() {
	float beat = pow(.5 + .5 * sin(TIME * 4.7), 6.);
	ALBEDO = COLOR.rgb;
	EMISSION = COLOR.rgb * (core ? (.97 + beat * 2.) : (1.46 + .065 * sin(TIME * 6.1)));
}
"""
const TISSUE := ANATOMY + """
uniform sampler2D cuticle : repeat_enable, filter_linear_mipmap;
uniform bool ice;
void fragment() {
	vec3 pores = texture(cuticle, UV * 2.8).rgb;
	ALBEDO = COLOR.rgb * (.53 + pores * pores * 1.04);
	float vessels = smoothstep(.035, .146, pores.r - pores.g);
	ALBEDO *= mix(vec3(1.), vec3(.72, .21, .23), vessels);
	ROUGHNESS = ice ? .54 : .287;
	vec3 tint = core ? vec3(.38, .042, .03) : vec3(.11, .23, .275);
	EMISSION = ALBEDO * tint;
	NORMAL_MAP = vec3(.5 + (pores.r - .6) * .29, .5 + (pores.g - .6) * .22, 1.);
}
"""
const BUBBLE := """
shader_type spatial;
void vertex() {
	float y = mod(UV.x - .54 + TIME * (.09 + UV.y) + MODEL_MATRIX[3].x, 1.98);
	VERTEX.y += .54 + y - UV.x;
	VERTEX.x += .021 * sin(y * 6. + UV.y * 30.);
}
void fragment() {
	float rim = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 1.45);
	ALBEDO = COLOR.rgb * (.16 + .71 * rim);
	EMISSION = COLOR.rgb * (.12 + .47 * rim);
	ROUGHNESS = .1;
}
"""

static var _models: Dictionary[String, PackedScene] = {}
static var _surfaces: Dictionary[String, ShaderMaterial] = {}
static var _shaders: Dictionary[String, Shader] = {}
static var _mount: CylinderMesh


func setup(kind: String) -> void:
	if not _models.has(kind):
		_models[kind] = load("res://assets/models/p2prop_%s.glb" % kind)
	var model := _models[kind].instantiate()
	add_child(model)
	var part := model.get_child(0) as MeshInstance3D
	for i in part.mesh.get_surface_count():
		var surface := part.mesh.surface_get_material(i).resource_name
		part.set_surface_override_material(i, _surface(surface, kind))
	part.extra_cull_margin = .1
	part.visibility_range_end = 33.
	if kind == "lamp":
		# Hang the 3 m fixture from the 3.65 m ceiling.
		if not _mount:
			_mount = CylinderMesh.new()
			_mount.height = .68
			_mount.top_radius = .064
			_mount.bottom_radius = .064
			_mount.radial_segments = 12
			_mount.rings = 0
			var alloy := StandardMaterial3D.new()
			alloy.albedo_color = Color("4c6269")
			alloy.metallic = .42
			_mount.material = alloy
		var mount := MeshInstance3D.new()
		mount.mesh = _mount
		mount.position.y = 3.32
		mount.visibility_range_end = 33.
		add_child(mount)


static func _surface(surface: String, kind: String) -> ShaderMaterial:
	var key := surface
	if surface == "Glass" or surface == "Tissue" or (kind in ["core", "tank"] and surface == "Neon"):
		key += kind
	if _surfaces.has(key):
		return _surfaces[key]
	var code: String = {
		"Hull": HULL, "Bed": HULL, "Glass": GLASS, "Neon": NEON,
		"Cold": TISSUE, "Tissue": TISSUE, "Bubble": BUBBLE
	}[surface]
	if not _shaders.has(code):
		var source := Shader.new()
		source.code = code
		_shaders[code] = source
	var material := ShaderMaterial.new()
	material.shader = _shaders[code]
	if code == HULL or code == GLASS:
		material.set_shader_parameter("oxide", OXIDE)
	if code == TISSUE:
		material.set_shader_parameter("cuticle", CUTICLE)
	if surface == "Bed":
		material.set_shader_parameter("bed", true)
	if kind == "pod" and (code == GLASS or code == TISSUE):
		material.set_shader_parameter("ice", true)
	if code == NEON or code == TISSUE:
		material.set_shader_parameter("core", kind == "core")
		material.set_shader_parameter("suspended", kind == "tank")
		material.set_shader_parameter("light_source", code == NEON)
	_surfaces[key] = material
	return material
