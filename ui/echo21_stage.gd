extends Node3D
## A miniature 3D set in its own world. Every shot uses the same metre scale,
## orientation, game models and textures as the playable rooms.
const Ship := preload("res://scripts/echo_shuttle.gd")
const ActorSkin := preload("res://scripts/ai/hunter.gd")
const OXIDE := preload("res://assets/models/oxide.png")
const STEEL_SHADER := preload("res://shaders/aged_steel.gdshader")
const HEAD := preload("res://ui/fonts/BarlowCondensed-SemiBold.ttf")
const GUIDE := preload("res://ui/guide_ghost.svg")
const TEAL := "86f5ff"
const GOLD := "ffb86f"
const RED := "fb503a"
const STEEL := "465864"
const INK := "17202c"
const PALE := "b4c1bd"

var camera := Camera3D.new()
var env := Environment.new()
var actor: Node3D
var ghost: Sprite3D
var ship: Node3D
var gate: Node3D
var key: OmniLight3D
var rim: OmniLight3D
var sign_label: Label3D
var subject: Node3D
var trackers: Array[Node3D] = []
var flames: Array[MeshInstance3D] = []
var rings: Array[Node3D] = []
var dust: Array[Sprite3D] = []
var _paint := {}
var _hull := ShaderMaterial.new()
var _clip := ""
var _length := 1.
var _random := RandomNumberGenerator.new()

func setup(id: String, duration: float, monitor: Texture2D) -> void:
	_clip = id
	_length = duration
	_random.seed = 109
	_hull.shader = STEEL_SHADER
	_hull.set_shader_parameter("oxide", OXIDE)
	add_child(camera)
	camera.current = true
	camera.near = .055
	camera.far = 880
	camera.environment = env
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0a1422")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("9cb2cc")
	env.ambient_light_energy = .43
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.16
	env.glow_enabled = true
	env.glow_intensity = .62
	env.glow_hdr_threshold = .66
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.fog_enabled = true
	env.fog_light_color = Color("5184a2")
	env.fog_light_energy = .43
	env.fog_density = .021
	match id:
		"distress", "lights_on", "evacuation", "ghost_sacrifice":
			_deck(monitor)
		"arrival", "approach", "launch", "tunnel":
			_surface()
		"first_breath", "human_departure", "warp", "lab_reveal", "knock", "silence":
			_shelter(monitor)
		"hangar_reveal", "bait", "boss_fall":
			_hangar()
	beat(0.)

func _body(name_id: String, pos: Vector3, yaw := 0., mag := 1., anim := "", parent: Node3D = self) -> Node3D:
	var m := (load("res://assets/models/" + name_id + ".glb") as PackedScene).instantiate() as Node3D
	parent.add_child(m)
	m.position = pos
	m.rotation.y = yaw
	m.scale = Vector3.ONE * mag
	for part: MeshInstance3D in m.find_children("*","MeshInstance3D",true,false):
		for i in part.mesh.get_surface_count():
			var source := part.get_active_material(i) as StandardMaterial3D
			if not source: continue
			var mat := source.duplicate() as StandardMaterial3D
			mat.vertex_color_use_as_albedo = true
			if not anim.is_empty():
				ActorSkin.finish_skin(mat)
			if mat.resource_name == "Hull":
				part.set_surface_override_material(i, _hull)
				continue
			if mat.emission_enabled: mat.emission_energy_multiplier = .8
			part.set_surface_override_material(i, mat)
	if not anim.is_empty():
		var player := m.find_child("AnimationPlayer",true,false) as AnimationPlayer
		if player and player.has_animation(anim):
			player.play(anim)
	return m

func _painted(parent: Node3D, mesh: Mesh, pos: Vector3, hex: String, glow := 0.) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	parent.add_child(n)
	n.mesh = mesh
	n.position = pos
	var tag := hex + str(glow)
	if not _paint.has(tag):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(hex)
		if glow > 0:
			mat.emission_enabled = true
			mat.emission = Color(hex)
			mat.emission_energy_multiplier = glow
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			mat.roughness = .55
			mat.metallic = .3
		_paint[tag] = mat
	n.material_override = _paint[tag]
	return n

func _box(pos: Vector3, extent: Vector3, hex := STEEL, glow := 0., parent: Node3D = self) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = extent
	return _painted(parent,mesh,pos,hex,glow)

func _orb(pos: Vector3, radius: float, hex: String, glow := 0., parent: Node3D = self) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius*2
	return _painted(parent,mesh,pos,hex,glow)

func _light(pos: Vector3, hex: String, strength: float, radius: float, parent: Node3D = self) -> OmniLight3D:
	var l := OmniLight3D.new()
	parent.add_child(l)
	l.position = pos
	l.light_color = Color(hex)
	l.light_energy = strength
	l.omni_range = radius
	l.omni_attenuation = 1.18
	return l

func _sign(pos: Vector3, text: String, hex: String, size: float, parent: Node3D = self) -> Label3D:
	var label := Label3D.new()
	parent.add_child(label)
	if DisplayServer.get_name() == "headless": return label
	label.position = pos
	label.font = HEAD
	label.font_size = 96
	label.text = text
	label.pixel_size = size / 96.
	label.outline_size = 0
	label.modulate = Color(hex)
	return label

func _panel(pos: Vector3, width: float, image: Texture2D) -> void:
	_box(pos-Vector3.BACK*.11,Vector3(width+.18,width*.5625+.18,.18),INK)
	var panel := QuadMesh.new()
	panel.size = Vector2(width,width*.5625)
	var panel_mat := StandardMaterial3D.new()
	panel_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	panel_mat.albedo_texture = image
	panel_mat.albedo_color = Color(2.4,2.6,2.9)
	var display := MeshInstance3D.new()
	display.mesh = panel
	display.material_override = panel_mat
	add_child(display)
	display.position = pos

func _look(eye: Vector3, focus: Vector3, fov := 44., roll := 0.) -> void:
	camera.fov = fov
	camera.look_at_from_position(eye,focus,Vector3.UP)
	camera.rotate_object_local(Vector3.BACK,roll)

func _corridor() -> void:
	for z: float in [4.,-4.,-12.,-20.]:
		_body("corridor", Vector3(0,0,z))
		_body("cable_tray",Vector3(-1.3,3.5,z))
		_body("fixture",Vector3(0,3.6,z))
		_box(Vector3(0,3.47,z),Vector3(2.46,.03,.11),TEAL,2.4)
		_light(Vector3(0,3.25,z),TEAL,2.1,6.)
		for side: float in [-1.,1.]:
			_box(Vector3(2.74*side,.04,z),Vector3(.08,.04,7.8),GOLD,.48)
			_box(Vector3(3.15*side,1.45,z),Vector3(.22,2.9,.42),INK)
			_box(Vector3(3.02*side,1.9,z),Vector3(.05,.75,.15),RED,2.)
	_body("bulkhead_door",Vector3(0,0,-23))
	_light(Vector3(0,2,-18),RED,4.7,7.)

func _blue_guide() -> void:
	ghost = Sprite3D.new()
	ghost.texture = GUIDE
	ghost.pixel_size = .005
	ghost.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	ghost.modulate = Color(.18,.86,2.65)
	ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ghost)
	key = _light(Vector3.ZERO,"329aff",3.5,4.)
	for i in 26:
		trackers.append(_orb(Vector3.ZERO,.013 + .014*_random.randf(),TEAL,2.1))

func _guide_at(pos: Vector3,t: float,life := 1.) -> void:
	ghost.position = pos + Vector3(0,.055*sin(t*3.),0)
	ghost.modulate.a = life
	key.position = pos
	key.light_energy = 3.8*(.95+.05*cos(t*7.))*life
	for i in trackers.size():
		var age := fposmod(t*.52+i*.296,1.)
		var angle := i*2.76+t*.42
		var r := (.1+.28*age)*(2.-life)
		trackers[i].position = pos + Vector3(cos(angle)*r,age*1.6-.6,sin(angle)*r)
		trackers[i].scale = Vector3.ONE*maxf(.0001,life*sin(age*PI))

func _deck(monitor: Texture2D) -> void:
	_corridor()
	rim = _light(Vector3(-2,1.9,1.52),RED,3.,7.)
	match _clip:
		"distress":
			_body("tape_desk",Vector3(-1.34,0,-1.67))
			_panel(Vector3(-1.34,1.59,-.86),1.45,monitor)
			_body("crate",Vector3(2.5,0,-1.))
			_blue_guide()
		"lights_on":
			_body("generator",Vector3(0,0,-1.4))
			_body("breaker_panel",Vector3(2.2,0,-1.7))
			_body("pressure_valve",Vector3(-2.27,0,-1.9))
			sign_label = _sign(Vector3(0,2.96,-1.4),"G   /   01",GOLD,.54)
			key = _light(Vector3(1.2,1.84,.98),TEAL,2.,6.)
		"evacuation":
			_body("terminal",Vector3(0,0,-.4))
			_panel(Vector3(0,1.8,.55),2.4,monitor)
			_sign(Vector3(0,2.57,.56),"TAHLİYE",GOLD,.16)
			_body("bulkhead_door",Vector3(0,0,-2.6))
		"ghost_sacrifice":
			_blue_guide()
			gate = _body("blast_gate",Vector3.ZERO)
			_sign(Vector3(0,1.74,.6),"04",PALE,1.24,gate)
			for side: float in [-1.,1.]:
				_box(Vector3(3.15*side,2,0),Vector3(.56,4.,.8),INK)
				_box(Vector3(2.94*side,1.9,.43),Vector3(.08,3.7,.11),RED,3.)
			_box(Vector3(0,.045,.47),Vector3(5.86,.075,.11),GOLD,2.,gate)

func _deck_beat(t: float,u: float) -> void:
	var alarm := .65+.35*sin(t*4.8)
	rim.light_energy = 1.25+alarm*2.2
	match _clip:
		"distress":
			_guide_at(Vector3(1.23,1.64,-1.36-u*2.63),t,smoothstep(.28,1.15,t))
			_look(Vector3(-1.4+.98*u,1.18+.53*u,.85+2.2*u),Vector3(-1.28+1.67*u,1.44,-1.28-1.6*u),48.,.065*(1.-u))
		"lights_on":
			var on := smoothstep(.5,1.9,t)
			key.light_energy = 6.5*on
			sign_label.modulate = Color(RED).lerp(Color(TEAL),on)
			_look(Vector3(-2.4+2.85*u,.65+.6*u,2.65+u),Vector3(0,1.53,-1.17),51.,-.045*(1.-u))
		"evacuation":
			_look(Vector3(1.44-u*1.39,1.35+.38*u,4.43-.91*u),Vector3(0,1.71,.47),48.)
		"ghost_sacrifice":
			var release := smoothstep(3.48,4.13,t)
			var glow := 1.-smoothstep(3.16,4.02,t)
			gate.position.y = (2.97-1.12*smoothstep(.24,1.48,t)+sin(t*19.)*.013)*(1.-release)
			var shake := .04*exp(-absf(4.07-t)*4.)
			_guide_at(Vector3(0,gate.position.y-.39,.64),t,glow)
			_look(Vector3(.44*(1.-u),1.54+sin(t*36.)*shake,3.23+.49*u+10.*pow(smoothstep(2.6,6.05,t),2.)),Vector3(0,1.56,.46),43.+u*10.)

func _prop(kind: String, pos: Vector3) -> Node3D:
	var prop := preload("res://scripts/echo_props.gd").new()
	add_child(prop)
	prop.position = pos
	prop.setup(kind)
	return prop

func _shelter(monitor: Texture2D) -> void:
	_corridor()
	key = _light(Vector3(-1,2.15,1.65),GOLD,4.8,7.)
	rim = _light(Vector3(1.6,2.1,-2.8),TEAL,3.8,6.)
	match _clip:
		"first_breath":
			_prop("garden",Vector3(-2.34,0,-1.5))
			_prop("garden",Vector3(2.34,0,-1.5))
			_body("pressure_valve",Vector3(.06,0,-.43))
			_box(Vector3(0,2.26,-.51),Vector3(1.88,.48,.12),INK)
			sign_label = _sign(Vector3(0,2.26,-.44),"06   BAR",TEAL,.28)
			for side: float in [-1.,1.]:
				_box(Vector3(side*1.02,1.38,-.68),Vector3(.36,2.78,.41),INK)
				for i in 10:
					trackers.append(_box(Vector3(side*1.02,.32+i*.23,-.453),Vector3(.22,.052,.03),TEAL,2.))
		"human_departure":
			actor = _body("echo_derya",Vector3(.25,0,-.4),PI,1.,"Talk")
			gate = _body("blast_gate",Vector3(0,3.38,.18))
			_sign(Vector3(0,1.67,.58),"KIYI    /    09",PALE,.51,gate)
			_prop("garden",Vector3(2.15,0,-1.52))
			_body("tape_desk",Vector3(-1.68,0,-2.74))
		"warp":
			key.light_color = Color(RED)
			rim.light_color = Color("ff4a32")
			actor = _body("blind_stalker",Vector3(0,0,-5.),PI,1.03,"Walk")
			for i in 8:
				var frame := Node3D.new()
				add_child(frame)
				frame.position = Vector3(0,1.92,2.5-i*1.45)
				for side: float in [-1.,1.]:
					_box(Vector3(side*2.67,0,0),Vector3(1.66,4.92,.44),STEEL,0.,frame)
					_box(Vector3(side*1.86,0,.27),Vector3(.07,4.6,.05),RED if i%2 == 0 else TEAL,2.4,frame)
					_box(Vector3(0,side*2.32,0),Vector3(4.32,.91,.44),INK,0.,frame)
				rings.append(frame)
		"lab_reveal":
			_prop("tank",Vector3(1.54,0,-1.35))
			_prop("tank",Vector3(-1.54,0,-1.35))
			_prop("research",Vector3(0,0,-.52))
			_panel(Vector3(0,1.88,.14),1.56,monitor)
			_box(Vector3(0,2.57,.09),Vector3(1.56,.31,.07),INK)
			_sign(Vector3(0,2.57,.14),"SARNIÇ    /    12",TEAL,.2)
			key.light_color = Color("7fe9b7")
		"knock":
			subject = _prop("pod",Vector3(0,0,-.64))
			_prop("garden",Vector3(2.18,0,-1.18))
			_prop("research",Vector3(-2.15,0,-1.18))
			_box(Vector3(0,2.15,.02),Vector3(.96,.23,.06),INK)
			_sign(Vector3(0,2.15,.06),"06   /   ALİ",GOLD,.17)
			for i in 3:
				trackers.append(_box(Vector3(-.23+i*.23,2.03,.06),Vector3(.146,.042,.03),GOLD,3.5))
		"silence":
			subject = _prop("core",Vector3(0,0,-.28))
			key.light_color = Color(RED)
			for i in 14:
				trackers.append(_box(Vector3(-1.62+i*.248,3.07,-.27),Vector3(.175,.07,.09),RED,2.9))

func _shelter_beat(t: float,u: float) -> void:
	match _clip:
		"first_breath":
			key.light_color = Color(RED).lerp(Color("8ce9cb"),u)
			for i in trackers.size(): trackers[i].visible = i%10 < 13.*u
			_look(Vector3(-1.77+2.6*u,1.41+.44*u,2.31+2.1*u),Vector3(0,1.42+.22*u,-.44),44.)
		"human_departure":
			var close := smoothstep(2.67,4.19,t)
			gate.position.y = 3.35*(1.-close)
			key.light_color = Color(GOLD).lerp(Color("699ac8"),close)
			key.light_energy = lerpf(4.8,.86,close)
			_look(Vector3(-.06+u*.5,1.57+.08*u,1.74+4.1*u),Vector3(.21*(1.-u),1.5,-.45),41.)
		"warp":
			for i in rings.size():
				var pulse := smoothstep(.66,2.24,t+i*.16)
				rings[i].rotation.z = .43*sin(i*1.19-t*2.5)*pulse
				rings[i].position.x = .98*sin(i*1.49-t*2.95)*pulse
			actor.position.z = -5.45+6.*u
			rim.position.z = actor.position.z-.8
			key.position.z = actor.position.z+1.9
			key.light_energy = 2.+.63*sin(t*9.)
			_look(Vector3(0,1.14,5.47-2.06*u),Vector3(0,.98,-.82),49.,.15*sin(t*1.64))
		"lab_reveal":
			key.position.x = -2.2+4.4*u
			_look(Vector3(-1.74+3.95*u,1.85-.39*u,1.89+2.3*sin(u*PI)),Vector3(-.46+1.94*u,1.77,-.7),43.,-.06+.1*u)
		"knock":
			var impulse := 0.
			for i in 3:
				var age := t-.72-.54*i
				impulse += exp(-absf(age)*11.)
				trackers[i].visible = age >= 0.
			key.light_energy = 1.6+impulse*3.3+u
			rim.light_color = Color(TEAL).lerp(Color(GOLD),u)
			_look(Vector3(-.55+.74*u,1.61,2.28-.87*u+.034*impulse),Vector3(0,1.56,-.6),49.)
		"silence":
			var off := smoothstep(.95,1.66,t)
			key.light_energy = 6.7*(1.-off)
			rim.light_energy = 2.+4.*off
			for i in trackers.size(): trackers[i].visible = i < 14.*(1.-off)
			_look(Vector3(.6-1.7*u,1.6-.46*u,1.46+3.59*u),Vector3(0,1.64,-.34),47.,-.055*u)

func _hangar() -> void:
	env.ambient_light_energy = .31
	env.fog_density = .025
	_box(Vector3(0,-.24,0),Vector3(42,.48,42),STEEL)
	_box(Vector3(0,9,15),Vector3(42,18,1),INK)
	_box(Vector3(0,15,0),Vector3(42,1,42),INK)
	for side: float in [-1.,1.]:
		_box(Vector3(16.*side,7.,0),Vector3(1.,16.,36.),INK)
		for z: float in [-10.,-3.,4.,11.]:
			_body("lane_gantry",Vector3(side*12.,0,z),0.,1.22)
			_box(Vector3(10.*side,7.,z),Vector3(.63,14.,.72),STEEL)
			_box(Vector3(10.*side,10.,z-.41),Vector3(.28,6.7,.08),RED,2.1)
		_box(Vector3(side*3.34,.031,0),Vector3(.09,.05,29.),GOLD,1.22)
		_box(Vector3(side*7.62,6.,3.),Vector3(2.75,.68,4.1),STEEL)
		_box(Vector3(side*9.03,3.,3.),Vector3(.86,6.,3.8),INK)
		for i in 12:
			_box(Vector3(side*3.71,.034,-12.+i*2.),Vector3(.56,.04,.2),GOLD,.94)
		for i in 4:
			_box(Vector3(side*(2.2+i*2.),6.,14.),Vector3(.17,10.,.17),TEAL,2.05)
	ship = Ship.build()
	add_child(ship)
	actor = _body("matriarch",Vector3.ZERO,0.,1.75,"Walk" if _clip=="bait" else "Idle")
	key = _light(Vector3(2.25,3.41,-4.75),RED,6.2,11.)
	rim = _light(Vector3(-1.6,3.85,3.7),TEAL,9.2,10.)
	_light(Vector3(-2.,9.,-10.),GOLD,14.,17.)
	_light(Vector3(5.,11.,4.),TEAL,10.,15.)
	for z: float in [-2.18,2.18]:
		_box(Vector3(0,.04,z),Vector3(6.68,.06,.08),RED,2.5)

func _hangar_beat(t: float,u: float) -> void:
	match _clip:
		"hangar_reveal":
			var power := smoothstep(.23,2.25,t)
			key.light_energy = 5.1*power
			rim.light_energy = 8.4*power
			actor.position.z = 3.42-1.7*u
			_look(Vector3(9.6-u*7.88,5.1-3.71*u,-15.4+2.75*u),Vector3(0,5.83-u*2.2,0),47.)
		"bait":
			actor.position.z = 5.27*(1.-u)
			actor.rotation.y = .13*sin(t*3.)
			key.light_energy = 4.+sin(t*6.7)
			_look(Vector3(-4.66+2.66*u,.64+u*.81,-5.45),Vector3(0,2.31,actor.position.z),48.)
		"boss_fall":
			var collapse := smoothstep(.22,1.68,t)
			var shock := maxf(0.,1.-absf(t-1.56)*1.64)
			actor.rotation.x = -1.51*collapse
			actor.position.y = .76*collapse
			actor.rotation.z = .37*collapse
			key.light_energy = 6.2*(1.-collapse)+2.4*shock
			rim.light_energy = 8.2-2.1*collapse
			_look(Vector3(4.68-1.54*u,1.13+3.89*u+sin(t*43.)*shock*.085,-6.56),Vector3(0,2.24-1.33*collapse,1.63*collapse),49.,.035*cos(t*21.)*shock)

# The camera can tilt from the surface into orbit during lift-off. The same
# horizon, moon and stars stay fixed in world space during the whole move.
const SKY := """
shader_type sky;
uniform float orbit = 0.;
uniform sampler2D oxide : repeat_enable, filter_linear_mipmap;
void sky(){
	vec3 d=EYEDIR;
	vec2 uv = vec2(atan(d.x,d.z),asin(d.y));
	float y = clamp(d.y,0.,1.);
	float stars = fract(sin(dot(floor(uv*275.),vec2(45.19,78.74)))*31652.3);
	float speck = smoothstep(.996,1.,stars)*(1.-smoothstep(.03,.42,length(fract(uv*275.)-.5)));
	float glow = pow(max(dot(d,normalize(vec3(.48,.12,-.91))),0.),13.);
	float dust = texture(oxide,vec2(uv.x*.41,uv.y*1.9)).g;
	vec3 top = mix(vec3(.072,.079,.115),vec3(.002,.007,.014),smoothstep(.18,.75,y));
	vec3 horizon = vec3(1.,.239,.046)*(.26+.67*dust)+vec3(.67,.25,.09)*glow;
	vec3 col = mix(top,horizon,exp(-y*7.9));
	col = mix(col,vec3(.001,.004,.012),orbit);
	COLOR=col+vec3(.68,.84,1.)*speck*max(orbit,smoothstep(.1,.43,y));
}
"""
const ROCK := """
shader_type spatial;
render_mode unshaded;
uniform sampler2D oxide : repeat_enable, filter_linear_mipmap;
uniform vec3 tint:source_color;
void fragment(){
	float rim=pow(1.-max(dot(NORMAL,VIEW),0.),2.);
	float sunlight=smoothstep(-.39,.22,dot(NORMAL,normalize(vec3(-.65,.6,-.4))));
	float sand=texture(oxide,UV*vec2(3.,7.)).r*.53+texture(oxide,UV*19.).g*.35+texture(oxide,UV*1.8).b*.52;
	ALBEDO=.008*tint+(sand*sand+rim*.7)*tint*sunlight+rim*vec3(.47,.19,.06);
}
"""

func _sky(orbit: bool) -> void:
	var shader := Shader.new()
	shader.code = SKY
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = shader
	sky_mat.set_shader_parameter("oxide",OXIDE)
	sky_mat.set_shader_parameter("orbit",1. if orbit else 0.)
	env.sky = Sky.new()
	env.sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.fog_enabled = not orbit
	env.fog_sky_affect = .055
	env.fog_density = .008
	env.fog_light_color = Color("d9764d")
	env.fog_light_energy = .66
	env.ambient_light_color = Color("b8bedb")
	env.ambient_light_energy = .62
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffcca8")
	sun.light_energy = 1.62
	sun.rotation_degrees = Vector3(-27,-32,-.3)
	sun.shadow_enabled = not OS.has_feature("mobile")
	sun.directional_shadow_max_distance = 86.
	add_child(sun)
	var planet := _orb(Vector3(78,-94,-179) if orbit else Vector3(-108,62,-199),125. if orbit else 25.,"853523")
	var surface := Shader.new()
	surface.code = ROCK
	var mat := ShaderMaterial.new()
	mat.shader = surface
	mat.set_shader_parameter("oxide",OXIDE)
	mat.set_shader_parameter("tint",Color("d97440") if orbit else Color("d8b6a8"))
	planet.material_override = mat
	planet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not orbit:
		_terrain()
		_orb(Vector3(88,24,-172),6.3,"ffdd99",5.3).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _terrain() -> void:
	var terrain := FastNoiseLite.new()
	terrain.seed = 941
	terrain.frequency = .021
	terrain.fractal_octaves = 5
	var data := SurfaceTool.new()
	data.begin(Mesh.PRIMITIVE_TRIANGLES)
	data.set_smooth_group(-1)
	for z in range(-52,9):
		for x in range(-51,51):
			var cell := PackedVector3Array()
			for corner: Vector2i in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]:
				var px := float(x+corner.x) * 4.5
				var pz := float(z+corner.y) * 4.5
				var ridge := smoothstep(17.,120.,Vector2(px,pz).length())
				var height := terrain.get_noise_2d(px,pz)
				cell.append(Vector3(px,-.41+ridge*(5.+height*34.),pz))
			for j in [0,1,2,2,1,3]:
				data.add_vertex(cell[j])
	data.generate_normals()
	data.index()
	_painted(self,data.commit(),Vector3.ZERO,"8d4231")
	for i in 17:
		var x := -91.+i*11.7
		var z := _random.randf_range(-74.,-43.)
		var h := _random.randf_range(3.,15.)
		_box(Vector3(x,1.,z),Vector3(_random.randf_range(2.,8.),h,5.),INK)
		_box(Vector3(x,h*.5+3.,z),Vector3(.24,5.,.24),STEEL)
		_box(Vector3(x,h*.5+5.6,z),Vector3(.42,.24,.42),RED,3.)
		for j in 4:
			_box(Vector3(x-.92+.62*j,h*.5,z+2.52),Vector3(.29,.23,.16),GOLD,1.68)

func _jets(parent: Node3D, points: Array) -> void:
	for pos: Vector3 in points:
		for i in 2:
			var cone := CylinderMesh.new()
			cone.height = 1.
			cone.top_radius = .68 if i == 0 else .45
			cone.bottom_radius = .025
			flames.append(_painted(parent,cone,pos,"ff9244" if i == 0 else "fff1be",6.+4.*i))
	var glow := GradientTexture2D.new()
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(.5,.5)
	glow.fill_to = Vector2(1.,.5)
	glow.width = 128
	glow.height = 128
	glow.gradient = Gradient.new()
	glow.gradient.colors = PackedColorArray([Color("ffe3a4b2"), Color("ed7f4c00")])
	for i in 34:
		var puff := Sprite3D.new()
		puff.texture = glow
		puff.pixel_size = .055
		puff.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(puff)
		dust.append(puff)

func _burn(t: float, ignition: float, plume: float, surface: float, width: float) -> void:
	for i in flames.size():
		var height := plume*(1.+.06*sin(t*37.+i*.62))*(1. if i%2 == 0 else .8)
		flames[i].visible = ignition > .01
		flames[i].scale = Vector3(maxf(.001,ignition),maxf(.001,height),maxf(.001,ignition))
		flames[i].position.y = surface-height*.49
	for i in dust.size():
		var age := fposmod(t*.47+i*.112,1.)
		var x := cos(i*2.891)
		var z := sin(i*2.891)
		dust[i].position = Vector3(x*width*(.4+age*3.),age*width*.45,z*width*(.4+age*3.))
		dust[i].scale = Vector3.ONE*width*(.15+.62*age)
		dust[i].modulate.a = ignition*(1.-age)*.61
	key.light_energy = 17.*ignition

func _capsule() -> Node3D:
	var pod := Node3D.new()
	pod.name = "USV04Capsule"
	add_child(pod)
	Ship._loft(pod,[[-2.5,0,1.33,.6,.5],[-1.46,0,1.61,1.25,1.19],[.8,0,1.65,1.45,1.35],[1.9,0,1.54,1.31,1.07]],"d1ccc2")
	Ship._loft(pod,[[-2.56,0,1.52,.57,.31],[-1.48,0,2.11,1.29,.69],[-.28,0,2.24,1.27,.64]],INK)
	Ship._loft(pod,[[-2.46,0,1.69,.49,.2],[-1.61,0,2.15,1.23,.45]],"286886",.51)
	for side: float in [-1.,1.]:
		_box(Vector3(1.46*side,1.65,.26),Vector3(.19,1.38,.48),"cf582b",0.,pod)
		_box(Vector3(1.38*side,1.65,1.),Vector3(.19,1.45,.14),INK,0.,pod)
		for z: float in [-1.,1.11]:
			_box(Vector3(side*1.16,.46,z),Vector3(.12,1.14,.17),STEEL,0.,pod).rotation.z = side*.42
			_box(Vector3(side*1.36,.09,z),Vector3(.45,.13,.54),INK,0.,pod)
			_box(Vector3(side*1.42,1.13,z),Vector3(.16,.1,.27),RED,2.65,pod)
	Ship._drum(pod,Vector3(0,1.54,2.16),.79,1.03,.66,INK).rotation.x = PI*.5
	Ship._drum(pod,Vector3(0,1.54,2.51),.62,.63,.06,TEAL,2.45).rotation.x = PI*.5
	return pod

func _surface() -> void:
	_sky(_clip=="approach")
	match _clip:
		"approach":
			ship = _capsule()
			key = _light(Vector3(-3.,3.,2.),TEAL,4.,9.)
		"arrival":
			ship = _capsule()
			ship.rotation.y = 2.09
			key = _light(Vector3(0,1.3,0),GOLD,4.,8.,ship)
			_jets(ship,[Vector3(-.98,.48,0),Vector3(.98,.48,0)])
		"tunnel":
			for i in range(-3,5):
				var x := i*4.7
				_box(Vector3(x,2.55,-2.3),Vector3(.62,6.,.73),INK)
				_box(Vector3(x,2.55,-1.91),Vector3(.32,6.,.072),STEEL)
				_box(Vector3(x,1.05,-1.85),Vector3(.146,.14,.07),GOLD,3.5)
				_box(Vector3(x,4.63,-1.85),Vector3(.18,.42,.05),TEAL,2.)
				_box(Vector3(x,3.02,-2.45),Vector3(.28,4.94,.32),INK).rotation.z = .7
			_box(Vector3(0,.33,-2.),Vector3(55.,1.04,1.),STEEL)
			_box(Vector3(0,5.25,-2.),Vector3(55.,1.28,1.),STEEL)
			_box(Vector3(0,.85,-1.85),Vector3(55.,.08,.18),GOLD,1.68)
			_box(Vector3(0,.99,-1.5),Vector3(55.,.12,.15),INK)
			_box(Vector3(0,0,0),Vector3(55.,.18,6.),INK)
			_box(Vector3(0,5.18,0),Vector3(55.,.18,6.),INK)
		"launch":
			ship = Ship.build()
			add_child(ship)
			ship.rotation.y = 2.29
			for side: float in [-1.,1.]:
				_box(Vector3(side*15.,2.5,0),Vector3(8.,5.34,25.),INK)
				_box(Vector3(side*11.23,5.06,0),Vector3(.14,.1,24.),GOLD,2.6)
				for z: float in [-7.,0.,7.]:
					var x := side*13.3
					_box(Vector3(x,8.14,z),Vector3(1.31,16.34,1.46),STEEL)
					_box(Vector3(x,16.48,z),Vector3(.6,.4,.64),RED,3.4)
					_box(Vector3(x,11.,z+3.5),Vector3(.46,.64,7.),STEEL)
					_box(Vector3(x,9.,z+3.5),Vector3(.35,.3,8.1),STEEL).rotation.x = .47
			_box(Vector3(0,-.22,0),Vector3(37.,.42,27.),STEEL)
			key = _light(Vector3(0,4.94,1.8),GOLD,0.,18.,ship)
			rim = _light(Vector3(-4.,8.92,-4.2),TEAL,6.,13.,ship)
			_jets(ship,[Vector3(-3.7,5.6,.04),Vector3(3.7,5.6,.04),Vector3(-3.7,5.6,4.05),Vector3(3.7,5.6,4.05)])

func _surface_beat(t: float,u: float) -> void:
	match _clip:
		"approach":
			ship.position = Vector3(1.55-9.7*u,1.74-12.*u,2.78-23.7*u)
			ship.rotation = Vector3(-.48+.19*u,.49+.42*u,-.38+.72*u)
			_look(Vector3(-4.5,2.8,10.6),Vector3(1.8-2.7*u,2.09-8.91*u,-2.6-16.*u),47.,-.2+.14*u)
		"arrival":
			var land := clampf((t-.04)/2.18,0.,1.)
			var y := 8.3*pow(1.-land,1.53)
			ship.position.y = y
			ship.position.x = -1.39*(1.-land)
			var thrust := 1.-smoothstep(2.04,2.51,t)
			_burn(t,thrust,minf(2.54,y+.6),.56,1.45)
			_look(Vector3(-5.74+4.34*u,1.6+u*.16,8.58-u*1.32),Vector3(0,1.96+.49*y,0),47.)
		"tunnel":
			_look(Vector3(-7.21+14.3*u,2.04+u*.32,1.87),Vector3(-4.16+10.2*u,2.48,-6.85),62.)
		"launch":
			var ignition := smoothstep(.49,1.48,t)
			var lift := maxf(0.,t-1.35)
			var height := 2.38*lift*lift
			var drift := pow(maxf(0.,t-2.92),2.)*1.75
			ship.position = Vector3(-.7*drift,height,-drift)
			ship.rotation.z = -.075*smoothstep(2.48,5.41,t)
			_burn(t,ignition,minf(14.,5.51+height)*ignition,5.63,4.16)
			var shake := sin(t*36.)*.05*ignition*(1.-u)
			var eye := Vector3(-8.2+11.82*u,2.1+.52*height+shake,22.6+4.7*u)
			var aim := ship.position+Vector3(0,6.94+u*1.63,0)
			_look(eye,aim,39.+u*8.9,-.025*(1.-u))

func beat(time: float) -> void:
	var u := smoothstep(0.,_length,time)
	match _clip:
		"distress", "lights_on", "evacuation", "ghost_sacrifice": _deck_beat(time,u)
		"arrival", "approach", "launch", "tunnel": _surface_beat(time,u)
		"first_breath", "human_departure", "warp", "lab_reveal", "knock", "silence": _shelter_beat(time,u)
		"hangar_reveal", "bait", "boss_fall": _hangar_beat(time,u)

