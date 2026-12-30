extends Node3D
## Sector 04 is built in eight-meter bays. Navigation bakes from the same solids
## as player collision. Rebuild it after changing a wall or piece of furniture.

const PLAN: Array[String] = [
	"..#############..",
	"..#.....#.....#..",
	"..#..#######..#..",
	"..#..#.....#..#..",
	"######.....######",
	"#..#.#.....#.#..#",
	"######.....######",
	"##.#...###...#.##",
	"#################",
	"##.#...###...#.##",
	"######..#..######",
	"#..#.#..#..#.#..#",
	"######..#..######",
	"..#..#..#..#..#..",
	"..#..#######..#..",
	"..#.....#.....#..",
	"..#############..",
	"........#........",
	".......###.......",
	".......###.......",
	".......###.......",
]
const Layout := preload("res://scripts/deck_layout.gd")
const NAV_PATH := "res://scenes/bunker_navigation.res"
const AREAS: Array[String] = ["Bridge Hub", "Cargo Bay", "Engine Hall", "Pump Gallery", "Aft Armory", "Surge Bay"]
const STRIPES: Array[Color] = [Color("ffbf5e"), Color("d85e37"), Color("5bc5be"), Color("70aabc"), Color("c27c45"), Color("d6b56c")]
const DIRS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const SHAPES: Array[String] = ["hall", "t_junction", "corridor", "corner", "alcove"]
const PATTERNS: Array[int] = [0, 4, 10, 12, 14]
const OXIDE := preload("res://assets/models/oxide.png")
const RUST := preload("res://shaders/aged_steel.gdshader")
const WATER := preload("res://shaders/overflow.gdshader")
const Sound := preload("res://scripts/sound.gd")
const LAMP_TINT := Color("ffb45e")
const HALF_PI := PI * 0.5

var spawns: Array[Vector3] = [
	Vector3(-0.95, 0, 3.4), Vector3(0.95, 0, 3.4),
	Vector3(-1.8, 0, 5.4), Vector3(1.8, 0, 5.4),
]
var nests: Array[Vector3] = [
	Vector3(-48, 0, 16), Vector3(40, 0, -32), Vector3(0, 0, 24), Vector3(0, 0, -64),
	Vector3(52, -6, -34), Vector3(62, -6, -30), Vector3(-56, -6, 48),
	Vector3(-96,0,24), Vector3(96,0,-24), Vector3(-64,6,-40), Vector3(-80,-6,8),
]
var patrol_points: Array[Vector3] = []
var items: Array[Dictionary] = []
var cameras: Array[Transform3D] = []
var map_cells: Array[Vector2i] = []
var breach_tiles := {}
var deck_cells: Dictionary = {}
var ramps: Array[Dictionary] = Layout.inclines()
var hatches: Array[Dictionary] = Layout.drops()
var systems: int = 0
var regions: Dictionary[int,NavigationRegion3D] = {}
var active_zones: Dictionary = {}
var _zones: Dictionary[Vector2i,Node3D] = {}
var _neighbors: Dictionary = {}
var _ports: Dictionary[Vector3,int] = {}
var _shaft_tops: Dictionary[Vector3,bool] = {}
var _shaft_bases: Dictionary[Vector3,bool] = {}
var _wheel: Node3D
var _switch: Node3D
var _indicators: Array[StandardMaterial3D] = []
var ceiling_height: float = 4.2
var surge: bool = false
var power_level: int = 0
var _seal: Node3D
var _seal_collision: CollisionShape3D
var _seal_link: NavigationLink3D
var _seal_sign: Label3D
var _relay_light: StandardMaterial3D
var _relay_label: Label3D
var _locker: Node3D
var _ring: MeshInstance3D
const RELAY := Vector3(2.52, 0, 24)
const LOCKER := Vector3(-38, 0, -2.09)
const SEAL := Vector3(0, 0, 68)
const NEST := Vector3(0, 0, 89)
var _env: Environment

var _status: Array[StandardMaterial3D] = []
var _sector_paint: Array[StandardMaterial3D] = []
var _edge_paint: Array[StandardMaterial3D] = []
var _mesh_cache: Dictionary[String, Mesh] = {}
var _metal := ShaderMaterial.new()
var _overflow := ShaderMaterial.new()
var _spores := ShaderMaterial.new()
var _lamp_iron: StandardMaterial3D
var _lamps: Array[Dictionary] = []
var _lamp_clock: float = 0.0
var _gate: MeshInstance3D
var _gate_text: Label3D
var _power_text: Label3D
@onready var _art: Node3D = $Architecture
@onready var _static: StaticBody3D = $Static
@onready var navigation: NavigationRegion3D = $NavigationRegion3D


# Grid x, deck, grid z. Local +Z faces the corridor.
const OFFICES := [Vector3i(-2,0,-3),Vector3i(2,0,-3),Vector3i(-4,0,-9),Vector3i(4,0,-9),Vector3i(-3,-1,-7),Vector3i(2,-1,-7)]
var office_cells: Array[Vector3i] = []
var shutters: Array[Dictionary] = []

func update_shutters(squad: Node, dt: float) -> void:
	for door in shutters:
		var near := false
		for player: Node3D in squad.get_children():
			if player.position.distance_squared_to(door.center) < 20.25:
				near = true
				break
		door.travel = move_toward(door.travel, 1.35 if near else 0.0, dt*6.5)
		for leaf: Node3D in door.leaves:
			leaf.position = door.center + door.axis * leaf.get_meta("side") * (.65 + door.travel)

var desks: Array[Dictionary] = []
var restored := -1

func _control_rooms() -> void:
	for grid: Vector3i in OFFICES:
		var base := Vector3(grid.x*8,grid.y*6,grid.z*8)
		var yaw := signf(grid.x)*HALF_PI if grid.z==-3 else 0.
		var frame := Basis(Vector3.UP,yaw)
		var desk := base+frame*Vector3(0,0,-1.85)
		_model("tape_desk",desk,yaw)
		_solid(desk+Vector3.UP,Vector3(1.55,2,3.43) if yaw!=0 else Vector3(3.43,2,1.55))
		var strip := _coating(Color("65ecff"),1.5)
		var screen := _letter(desk+frame*Vector3(0,1.42,.82),yaw,"CCTV",Color.WHITE,.15)
		screen.shaded = false
		_plate(desk+frame*Vector3(0,1.42,.79),Vector3(2.9,.51,.04),yaw,_lamp_iron)
		_plate(desk+frame*Vector3(0,2.06,0),Vector3(2.85,.05,.22),yaw,strip)
		var glass := _coating(Color(.55,.87,.96,.19),.32)
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.roughness = .14
		var door := {"center":base+frame*Vector3(0,1.45,3.56),"axis":frame.x,"travel":0.0,"leaves":[]}
		shutters.append(door)
		for side: float in [-1.,1.]:
			var post := base+frame*Vector3(side*2.62,1.45,3.76)
			_solid(post,Vector3(2.6,2.9,.28) if yaw==0 else Vector3(.28,2.9,2.6))
			_plate(post+Vector3.DOWN*.97,Vector3(2.6,.96,.25),yaw,_metal)
			_plate(post+Vector3.UP*.38,Vector3(2.6,1.74,.04),yaw,glass)
			_plate(post+Vector3.UP*1.35,Vector3(2.6,.2,.25),yaw,_metal)
			for x: float in [-1.26,0.,1.26]:
				_plate(post+frame*Vector3(x,.38,0),Vector3(.07,1.76,.16),yaw,_lamp_iron)
			_plate(post+Vector3.DOWN*.48,Vector3(2.59,.055,.34),yaw,strip)
			_beacon(post+frame.z*.66,Color("b6eeff"),9.,4.8,24.)
			var leaf := AnimatableBody3D.new()
			leaf.sync_to_physics = false
			leaf.position = door.center+frame.x*side*.65
			leaf.rotation.y = yaw
			leaf.set_meta("side",side)
			add_child(leaf)
			door.leaves.append(leaf)
			var hit := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size = Vector3(1.3,2.9,.1)
			hit.shape = shape
			leaf.add_child(hit)
			var skin := _plate(leaf.position,shape.size,yaw,_metal)
			skin.reparent(leaf)
			var seam := _plate(leaf.position-frame.x*side*.59,Vector3(.06,2.88,.14),yaw,strip)
			seam.reparent(leaf)
		var warm := _coating(Color("fff1cd"),2.4)
		for z: float in [1.,-3.,-7.,-10.]:
			var lamp := base+Vector3(0,3.42,z)
			_plate(lamp,Vector3(3.7,.12,.68),0,_lamp_iron)
			_plate(lamp-Vector3.UP*.08,Vector3(3.5,.05,.51),0,warm)
			_beacon(lamp-Vector3.UP*.45,Color("fff2da"),19.,6.5,28.)
		for x: float in [-2.,2.]:
			var bench := base+Vector3(x,.43,-8.6)
			_plate(bench,Vector3(.94,.86,3.2),0,_metal)
			_solid(bench,Vector3(.94,.86,3.2))
			_plate(bench+Vector3.UP*.46,Vector3(1.,.08,3.3),0,_lamp_iron)
			_plate(bench+Vector3.UP*.38,Vector3(.96,.04,3.22),0,strip)
		_letter(base+Vector3(0,2.25,-10.52),0,"SECTOR 04   /   CONTROL",Color.WHITE,.21)
		_plate(base+frame*Vector3(0,3.27,3.76),Vector3(8,.76,.31),yaw,_lamp_iron)
		var signboard := _letter(base+frame*Vector3(0,3.26,3.94),yaw,"CONTROL",Color.WHITE,.28)
		signboard.shaded = false
		_beacon(base+Vector3.UP*2.85,Color("aaddff"),5.,7.,22.)
		desks.append({"kind":"monitor","use":desk+frame*Vector3(0,1.42,.92),"pos":desk,"yaw":yaw,"sign":signboard,"screen":screen,"strip":strip})

func restore_lights(area: int) -> void:
	restored = area
	for deck: int in deck_cells:
		for cell: Vector2i in deck_cells[deck]:
			var floor_pos := Vector3(cell.x*8,deck*6,cell.y*8)
			if _area(floor_pos)==area and floor_pos.z<68:
				_beacon(floor_pos+Vector3.UP*2.9,Color("fff0ca"),7.,8.,19.)

func _ready() -> void:
	_lighting()
	for row in PLAN.size():
		for column in PLAN[row].length():
			if PLAN[row][column] == "#":
				map_cells.append(Vector2i(column - 8, row - 8))
	Layout.ballast(map_cells)
	deck_cells = {-1:Layout.drains(), 0:map_cells, 1:Layout.galleries()}
	for grid: Vector3i in OFFICES:
		for offset in 2:
			var bay := grid + Vector3i(0,0,-offset)
			office_cells.append(bay)
			deck_cells[bay.y].append(Vector2i(bay.x,bay.z))
	_prepare_decks()
	for deck: int in deck_cells:
		for cell: Vector2i in deck_cells[deck]:
			_bay(cell,deck)
	_objectives()
	_hub()
	_wings()
	_connect_decks()
	_sections()
	_services()
	_quarantine()
	_extensions()
	_build_lamps()
	_routes()
	_control_rooms()
	_salvage()
	set_power(0)
	for deck: int in regions:
		var path: String = Layout.NAV[deck]
		if ResourceLoader.exists(path):
			regions[deck].navigation_mesh = load(path) as NavigationMesh


func deck_at(p: Vector3) -> int:
	return clampi(roundi(p.y/Layout.STEP),-1,1)


func _zone(p: Vector3) -> Vector2i:
	return Vector2i(_area(p),deck_at(p))


func _group(p: Vector3) -> Node3D:
	var key := _zone(p-Vector3.UP*1.65)
	if not _zones.has(key):
		var group := Node3D.new()
		group.name = "Area%dDeck%d" % [key.x,key.y+1]
		_art.add_child(group)
		_zones[key] = group
	return _zones[key]


func _neighbor(a: Vector3,b: Vector3) -> void:
	var first := _zone(a)
	var other := _zone(b)
	if not _neighbors.has(first):
		_neighbors[first] = {}
	_neighbors[first][other] = true


func _prepare_decks() -> void:
	regions[0] = navigation
	for deck: int in [-1,1]:
		var region := NavigationRegion3D.new()
		region.name = "Drains" if deck<0 else "Galleries"
		region.use_edge_connections = false
		add_child(region)
		regions[deck] = region
	navigation.use_edge_connections = false
	for ramp: Dictionary in ramps:
		var a: Vector3 = ramp.a
		var b: Vector3 = ramp.b
		var step := Vector2i(roundi((b.x-a.x)/16),roundi((b.z-a.z)/16))
		_ports[a] = 1 << DIRS.find(step)
		_ports[b] = 1 << DIRS.find(-step)
		_neighbor(a,b)
		_neighbor(b,a)
	for hatch: Dictionary in hatches:
		var p: Vector3 = hatch.pos
		var base := p-Vector3.UP*Layout.STEP
		_shaft_tops[p] = true
		_shaft_bases[base] = true
		_neighbor(p,base)
		_neighbor(base,p)


func update_zones(squad: Node3D, camera: Camera3D) -> void:
	var next: Dictionary = {}
	var origins: Array[Vector3] = []
	for unit: Node3D in squad.get_children():
		origins.append(unit.global_position)
	if camera:
		origins.append(camera.global_position-Vector3.UP*1.6)
	for origin: Vector3 in origins:
		var here := _zone(origin)
		next[here] = true
		next.merge(_neighbors.get(here,{}))
		# Preserve visibility across long sightlines and at landing boundaries.
		for ramp: Dictionary in ramps:
			if minf(origin.distance_squared_to(ramp.a),origin.distance_squared_to(ramp.b)) < 24.0*24.0:
				next[_zone(ramp.a)] = true
				next[_zone(ramp.b)] = true
	if surge:
		# The emergency surge wakes every fixture and every room shell.
		for key: Vector2i in _zones:
			next[key] = true
	if next == active_zones:
		return
	active_zones = next
	for key: Vector2i in _zones:
		var awake := active_zones.has(key)
		_zones[key].visible = awake
		_zones[key].process_mode = Node.PROCESS_MODE_INHERIT if awake else Node.PROCESS_MODE_DISABLED


func zone_active(p:Vector3) -> bool:
	return active_zones.is_empty() or active_zones.has(_zone(p))


func _area(p: Vector3) -> int:
	if p.y < -2.0:
		if p.x >= 44.0 and p.z <= -20.0:
			return 4
		if p.x <= -44.0 and p.z >= 36.0:
			return 5
		return 3
	if absf(p.z) >= 36 or (absf(p.x) < 12 and p.z >= 12):
		return 3
	if p.x <= -12:
		return 1
	if p.x >= 12:
		return 2
	return 0


func sector(p: Vector3) -> String:
	if p.y > 3 and (p.z < -28 or absf(p.x)>52):
		return "Cable Maze"
	if p.y < -3 and absf(p.x)>68:
		return "Bilge Lines"
	if absf(p.x)>68:
		return "Port Ballast" if p.x<0 else "Starboard Ballast"
	if p.z > 68:
		return "Quarantine"
	return AREAS[_area(p)]


func _process(dt: float) -> void:
	if _lamps.is_empty():
		return
	_lamp_clock += dt
	for lamp: Dictionary in _lamps:
		var anchor: Vector3 = lamp.anchor
		var live: bool = surge or active_zones.is_empty() or active_zones.has(_zone(anchor))
		var light: OmniLight3D = lamp.light
		var glass: StandardMaterial3D = lamp.glass
		var buzz: AudioStreamPlayer3D = lamp.buzz
		var powered := restored==_area(anchor) and anchor.z<68
		if not live or (not powered and not surge and not lamp.intact):
			light.visible = false
			glass.emission_energy_multiplier = 0.0
			if buzz and buzz.playing:
				buzz.stop()
			continue
		var t := _lamp_clock
		var phase: float = lamp.phase
		if surge or powered:
			# All ballasts are driven hard for the fourteen-second emergency surge.
			light.visible = true
			light.light_color = Color("ffd9a2")
			light.light_energy = float(lamp.energy) * 1.72
			glass.emission_energy_multiplier = float(lamp.glow) * 2.35
			if buzz:
				if not buzz.playing:
					buzz.play()
				buzz.pitch_scale = float(lamp.pitch) * 1.04
				buzz.volume_db = -30.0
			continue
		light.light_color = LAMP_TINT
		var wave := 0.94 + 0.035 * sin(t * 5.3 + phase) + 0.02 * sin(t * 13.7 + phase * 2.3)
		var cycle := fposmod(t * float(lamp.rate) + phase, 1.0)
		var drop := 0.0
		if cycle < float(lamp.window):
			var envelope := sin(cycle / float(lamp.window) * PI)
			var crackle := 0.5 + 0.5 * sin(t * 91.0 + phase * 5.0) * sin(t * 43.0 + phase * 2.0)
			drop = float(lamp.severity) * envelope * smoothstep(0.18, 0.74, crackle)
		var level := clampf(wave - drop * 0.92, 0.05, 1.08)
		light.visible = true
		light.light_energy = float(lamp.energy) * level * .57
		glass.emission_energy_multiplier = float(lamp.glow) * (0.25 + 0.75 * level)
		if buzz:
			if not buzz.playing:
				buzz.play()
			buzz.pitch_scale = float(lamp.pitch) * (1.0 + 0.025 * sin(t * 31.0 + phase) + drop * 0.045)
			buzz.volume_db = float(lamp.db) + drop * 6.0 + (level - 0.95) * 8.0


func set_surge(active: bool) -> void:
	if surge == active:
		return
	surge = active
	if _env == null:
		return
	if surge:
		_env.ambient_light_color = Color("ffd9ad")
		_env.ambient_light_energy = 0.31
		_env.tonemap_exposure = 1.04
		_env.fog_depth_end = 46.0
		_env.fog_light_color = Color("2a2016")
		_env.fog_light_energy = 0.08
	else:
		_base_light(_env)
	for edge_mat: StandardMaterial3D in _edge_paint:
		edge_mat.emission_energy_multiplier = 0.12 if surge else 0.008
	for i in _status.size():
		_status[i].emission_energy_multiplier = 0.12 if surge else 0.005


func set_power(count: int) -> void:
	power_level = count
	for i in _status.size():
		var tint := Color("9ce08b") if i < count else Color("d9482e")
		_status[i].albedo_color = tint
		_status[i].emission = tint
	_power_text.text = "SHIP BUS ONLINE  %d / 4" % count if count > 0 else "SHIP BUS  OFFLINE"
	_gate_text.text = "BIOLOCK" if count == 4 else "04    //    SEALED"
	_gate_text.modulate = Color("e8d2a6")


func unlock_exit() -> void:
	_gate_text.text = "04    //    EVAC"
	_gate_text.modulate = Color("9cffb1")
	_beacon(Vector3(0, 2.6, -9), Color("6affbc"), 2.8, 7.0)


func open_gate() -> void:
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_gate, "position:y", 3.6, 1.85)
	tween.tween_property(_gate_text, "position:y", _gate_text.position.y + 3.6, 1.85)


func _base_light(env: Environment) -> void:
	env.ambient_light_color = Color("a7c4cf")
	env.ambient_light_energy = 0.042
	env.tonemap_exposure = 1.04
	env.fog_depth_end = 23.0
	env.fog_light_color = Color("7295a4")
	env.fog_light_energy = 0.089


func _lighting() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("344752")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_base_light(env)
	env.ambient_light_sky_contribution = 0.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 5.0
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 1.15
	env.fog_depth_curve = 1.12
	env.fog_aerial_perspective = 0.0
	env.fog_density = 1.0
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		env.ssao_enabled = true
		env.ssao_radius = 1.35
		env.ssao_intensity = 1.55
		env.ssao_detail = .68
		env.glow_enabled = true
		env.glow_hdr_threshold = 1.65
		env.glow_intensity = .31
	_env = env
	$WorldEnvironment.environment = env
	_metal.shader = RUST
	_spores.shader = preload("res://shaders/lane_spore.gdshader")
	_metal.set_shader_parameter(&"oxide", OXIDE)
	_overflow.shader = WATER
	_overflow.set_shader_parameter(&"noise_tex", OXIDE)
	_lamp_iron = _coating(Color("101416"))
	_lamp_iron.metallic = 0.58
	_lamp_iron.roughness = 0.52
	for hue in STRIPES:
		_sector_paint.append(_coating(hue))
		# Painted thresholds catch light, they no longer glow in the dark.
		_edge_paint.append(_coating(hue, 0.008))


func _coating(tint: Color, energy: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.71
	if energy > 0:
		mat.emission_enabled = true
		mat.emission = tint
		mat.emission_energy_multiplier = energy
	return mat


func _solid(p: Vector3, size: Vector3, role: String = "obstacle") -> CollisionShape3D:
	var shape := BoxShape3D.new()
	shape.size = size
	var tile := CollisionShape3D.new()
	tile.position = p
	tile.shape = shape
	tile.set_meta("role",role)
	tile.set_meta("deck",deck_at(p-Vector3.UP*1.3))
	_static.add_child(tile)
	return tile


func _model(kind: String, p: Vector3, yaw: float = 0.0, paint: int = -1) -> MeshInstance3D:
	if not _mesh_cache.has(kind):
		var packed := load("res://assets/models/%s.glb" % kind) as PackedScene
		var node := packed.instantiate()
		var source: MeshInstance3D = node as MeshInstance3D
		if not source:
			source = node.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		_mesh_cache[kind] = source.mesh
		node.free()
	var piece := MeshInstance3D.new()
	piece.mesh = _mesh_cache[kind]
	piece.position = p
	piece.rotation.y = yaw
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	piece.visibility_range_end = 56.0
	var district := paint if paint >= 0 else _area(p)
	for surface in piece.mesh.get_surface_count():
		var mat := piece.mesh.surface_get_material(surface) as StandardMaterial3D
		match mat.resource_name:
			"Hull":
				piece.set_surface_override_material(surface, _metal)
			"Spore":
				piece.set_surface_override_material(surface, _spores)
			"Sector":
				piece.set_surface_override_material(surface, _sector_paint[district])
			"Sodium","Ice","Distress","Phosphor":
				if posmod(roundi(p.x/8)+3*roundi(p.z/8),7)!=0:
					piece.set_surface_override_material(surface,_lamp_iron)
				else:
					piece.set_surface_override_material(surface,_edge_paint[district])
			"Light", "Warm", "Screen", "Alarm":
				if mat.resource_name == "Screen":
					piece.set_surface_override_material(surface, _coating(Color("36332b"), .002))
				elif kind == "bulkhead_door":
					piece.set_surface_override_material(surface, _edge_paint[district])
				else:
					piece.set_surface_override_material(surface, _metal)
	_group(p).add_child(piece)
	return piece


func _plate(p: Vector3, size: Vector3, yaw: float, mat: Material) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	var plate := MeshInstance3D.new()
	plate.mesh = box
	plate.material_override = mat
	plate.position = p
	plate.rotation.y = yaw
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plate.visibility_range_end = 48.0
	_group(p).add_child(plate)
	return plate


func _letter(p: Vector3, yaw: float, message: String, tint: Color, units: float) -> Label3D:
	var sign := Label3D.new()
	sign.text = message
	sign.font_size = 72
	sign.pixel_size = units / 72
	sign.outline_size = 0
	sign.shaded = true
	sign.modulate = tint
	sign.position = p
	sign.rotation.y = yaw
	sign.visibility_range_end = 42.0
	sign.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sign.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	_group(p).add_child(sign)
	return sign


func _panel(p: Vector3, yaw: float, message: String, district: int, width: float = 4.0, wayfinding: bool = true) -> void:
	var norm := Vector3.BACK.rotated(Vector3.UP, yaw)
	_plate(p, Vector3(width, 0.7, 0.15), yaw, _coating(Color("121c22")))
	# Signs are paint, not lamps: read them by flashlight or the nearest dim fixture.
	var sign := _letter(p + norm * 0.09, yaw, message, STRIPES[district], minf(0.4, width * 1.5 / message.length()))
	if wayfinding:
		sign.modulate = STRIPES[district].lightened(.26)
		_plate(p + Vector3.DOWN * 0.311 + norm * 0.085, Vector3(width - 0.04, 0.039, 0.024), yaw, _edge_paint[district])


func _passage(base: Vector3, cell: Vector2i, deck: int, mask: int, flooded: bool) -> void:
	# Structural details are fused into two surfaces (metal + pilot lights).
	# Only the upper, railed walkways have obstructions below head height.
	if _ports.has(base) or (deck == 0 and absf(base.x) <= 8 and base.z < 32):
		return
	var pattern := posmod(cell.x * 11 + cell.y * 17 + deck, 7)
	var yaw := HALF_PI if mask == 5 else 0.0
	var kit: String
	var tint: Color
	var source := Vector3(0, 2.86, 0)
	if mask in [5, 10]:
		# The inner east and west rooms already contain racks and turbines.
		if deck == 0 and absf(base.z) <= 32 and absf(base.x) >= 32 and absf(base.x) <= 64:
			return
		if deck > 0:
			kit = "lane_hoist" if pattern != 0 else "lane_condenser"
			tint = Color("ff4d31") if pattern != 0 else Color("76efbd")
			source = Vector3(2.1, 2.78, 0)
		elif (base.z >= 40 and deck == 0) or (deck < 0 and pattern == 2):
			kit = "lane_bloom"
			tint = Color("ff4b32")
			source = Vector3(-2.1, 2.2, -0.8)
		elif deck < 0 or (flooded and absf(base.x) <= 64):
			kit = "lane_pressure"
			tint = Color("67c2eb")
		elif base.x < 0:
			kit = "lane_gantry"
			tint = Color("ff9c32")
			source.z = 1.8
		else:
			kit = "lane_condenser"
			tint = Color("76efbd")
			source = Vector3(2.31, 1.68, 0)
	elif mask in [3, 6, 9, 12, 7, 11, 13, 14] and pattern < 3:
		# Damaged extractor grilles at blind bends. Keep the north and west
		# wall clear wherever they are occupied by the water mains.
		if deck == 0 and absf(base.x) <= 64 and absf(base.z) < 40:
			return
		var side := -1
		for candidate: int in [1, 2, 0, 3]:
			if mask & (1 << candidate) and not (flooded and candidate in [0, 3]):
				side = candidate
				break
		if side < 0:
			return
		yaw = -HALF_PI * side
		kit = "lane_intake"
		tint = Color("ff4925")
		source = Vector3(0.8, 1.9, -2.42)
	else:
		return
	var detail := _model(kit, base, yaw)
	detail.visibility_range_end = 26.0
	detail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Sparse pools of local emergency lighting. Other sections rely entirely
	# on the emissive fittings and player flashlight.
	if pattern in [0, 2, 5]:
		_beacon(base + source.rotated(Vector3.UP, yaw), tint, 1.45, 5.7, 19.0)


func _bay(cell: Vector2i, deck: int) -> void:
	var base := Vector3(cell.x * 8, deck*Layout.STEP, cell.y * 8)
	var sector_id := _area(base)
	var flooded := deck < 0 or (deck == 0 and sector_id == 3)
	var top := _shaft_tops.has(base)
	var landing := _shaft_bases.has(base)
	if top:
		# Leave a 2 m square physical hole through the floor and the ceiling below.
		for s: float in [-1.0,1.0]:
			_solid(base+Vector3(0,-.1,s*2.5),Vector3(8,.2,3),"floor")
			_solid(base+Vector3(s*2.5,-.1,0),Vector3(3,.2,2),"floor")
			_solid(base+Vector3(0,-.92,s*1.06),Vector3(2.26,1.85,.12),"shaft")
			_solid(base+Vector3(s*1.06,-.92,0),Vector3(.12,1.85,2),"shaft")
	else:
		_solid(base + Vector3.DOWN * 0.1, Vector3(8.0, 0.2, 8.0),"floor")
	var mask := 0
	var tile := {"mask":0,"walls":{},"shell":null}
	breach_tiles[base] = tile
	for side in 4:
		var adjacent := cell + DIRS[side]
		var rear_wall := deck == 0 and cell.y == -4 and adjacent.y == -4 and absi(cell.x + adjacent.x) == 5
		if deck_cells[deck].has(adjacent) and not rear_wall:
			_neighbor(base,base+Vector3(DIRS[side].x*8,0,DIRS[side].y*8))
			continue
		if int(_ports.get(base,0)) & (1 << side):
			continue
		mask |= 1 << side
		var offset := Vector3(DIRS[side].x, 0, DIRS[side].y)
		var x_wall := side % 2 == 1
		tile.walls[side] = []
		tile.walls[side].append(_solid(base + offset * 3.82 + Vector3.UP * 2.1, Vector3(0.36, 4.2, 8) if x_wall else Vector3(8, 4.2, 0.36)))
		if top or landing:
			tile.walls[side].append(_model("shaft_wall",base,-HALF_PI*side))
		if flooded and (side == 3 or side == 0):
			tile.walls[side].append(_model("water_mains", base + offset * 3.1, -HALF_PI * side))
			tile.walls[side].append(_solid(base + offset * 3.125 + Vector3.UP * 1.04, Vector3(0.94, 2.08, 7.9) if x_wall else Vector3(7.9, 2.08, 0.94)))
	tile.mask = mask
	# Three or four open branches. Mark each threshold, never the whole wall.
	if mask in [0, 1, 2, 4, 8]:
		if not top and not landing:
			var beacon := OmniLight3D.new()
			beacon.position = base + Vector3.UP*.58
			beacon.light_color = Color("87c9df")
			beacon.light_energy = .36
			beacon.omni_range = 2.8
			beacon.light_volumetric_fog_energy = 0.
			beacon.distance_fade_enabled = true
			beacon.distance_fade_begin = 15.
			beacon.distance_fade_length = 5.
			add_child(beacon)
		for side: int in 4:
			if mask & (1 << side):
				continue
			var direction := Vector3(DIRS[side].x, 0, DIRS[side].y)
			var height := 0.095 if flooded else 0.018
			for edge: float in [-1.88, 1.88]:
				var mark := direction * 3.4 + direction.cross(Vector3.UP) * edge
				_plate(base + mark + Vector3.UP * height, Vector3(0.075, 0.012, 0.62), -HALF_PI * side, _edge_paint[sector_id])
	if top or landing:
		_model("shaft_top" if top else "shaft_base",base)
	else:
		var rotated_mask := mask
		for turn: int in 4:
			var shape_index := PATTERNS.find(rotated_mask)
			if shape_index >= 0:
				tile.shell = _model(SHAPES[shape_index], base, -HALF_PI * turn)
				break
			rotated_mask = ((rotated_mask >> 1) | ((rotated_mask & 1) << 3))
		_passage(base, cell, deck, mask, flooded)
		if deck==1:
			var along_x := mask==5 or (mask!=10 and absi(cell.x)>absi(cell.y))
			var yaw := HALF_PI if along_x else 0.0
			_model("cable_tray",base+Vector3.UP*3.14,yaw)
			if mask in [5,10] and not _ports.has(base):
				_model("grated_walk",base,yaw)
				for s: float in [-1.0,1.0]:
					var edge := Vector3(s*3.05,.55,0).rotated(Vector3.UP,yaw)
					_solid(base+edge, Vector3(8,1.1,1.81) if along_x else Vector3(1.81,1.1,8))
	if flooded:
		var puddle := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(8, 8)
		puddle.mesh = plane
		puddle.position = base + Vector3.UP * 0.079
		puddle.material_override = _overflow
		puddle.visibility_range_end = 47.0
		puddle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_group(base).add_child(puddle)
	# Ceiling fixtures are placed sparingly by _build_lamps(), never per bay.
	_group(base)


func _cache(kind: String, x: float, z: float, deck: int = 0, item_yaw: float = 0.0) -> void:
	var p := Vector3(x, Layout.STEP*deck, z)
	_model("cache", p)
	_solid(p + Vector3.UP * 0.423, Vector3(1.16, 0.846, 1.02))
	items.append({"kind": kind, "pos": p + Vector3.UP * 0.863, "yaw": item_yaw, "use": p + Vector3.UP * 1.04})


func _generator(x: float, z: float, yaw: float, number: int) -> void:
	var p := Vector3(x, 0, z)
	var normal := Vector3.BACK.rotated(Vector3.UP, yaw)
	var target := p + normal * 1.02 + Vector3.UP * 1.12
	_solid(p + Vector3.UP * 1.15, Vector3(2.9, 2.3, 1.71))
	items.append({"kind": "generator", "pos": p, "yaw": yaw, "use": target})
	_panel(p + Vector3.UP * 2.9, yaw, "G - 0%d    /    AUX" % number, 2, 2.77, false)


func _objectives() -> void:
	_cache("fuse", -16, 2.41)
	_cache("fuse", -48, -62.35, 1)
	_cache("fuse", -102.45, -32)
	_cache("fuse", -56, 18.26)
	_cache("fuse", -78.45, -24, -1)
	_cache("fuse", 102.45, 24)
	_cache("battery", -9.8, 6.9)
	_cache("medkit", -38, 25)
	_cache("battery", -41.45, -24, 1)
	_cache("medkit", 0.0, -62)
	_cache("battery", 17.0, 2.58)
	_cache("medkit", 38.65, -8, -1)
	_cache("battery", 61.7, 24.0)
	_cache("medkit", 2.07, 40.0)
	_generator(24, -2.57, 0.0, 1)
	_generator(48, -18.56, 0.0, 2)
	_generator(64, 2.49, PI, 3)
	_generator(40, 18.59, PI, 4)
	items.append({"kind": "terminal", "pos": Vector3(0, 0, -4), "yaw": 0.0, "use": Vector3(0, 1.42, -3.13)})
	items.append({"kind": "gate", "pos": Vector3(0, 0, -11.0), "yaw": 0.0, "use": Vector3(0, 1.4, -10.49)})


func _hub() -> void:
	_model("tape_desk", Vector3(0, 0, -4))
	_solid(Vector3(0, 1.0, -4), Vector3(3.43, 2.0, 1.55))
	_paint_terminal()
	_gate = _model("blast_gate", Vector3(0, 0, -11))
	_solid(Vector3(0, 1.75, -11.12), Vector3(5.87, 3.5, 0.86))
	_plate(Vector3(0, 1.89, -11.41), Vector3(6.25, 3.78, 0.08), 0, _coating(Color("15120e")))
	_gate_text = _letter(Vector3(0, 1.61, -10.64), 0, "", Color.WHITE, 0.53)
	_panel(Vector3(0, 3.32, -10.42), 0, "AIRLOCK EXIT   /   04", 0, 5.54)
	for s in [-1, 1]:
		var x := float(s) * 3.01
		_plate(Vector3(x, 1.66, -10.83), Vector3(0.283, 3.33, 0.19), 0, _coating(Color("3a3329")))
		_plate(Vector3(x, 2.56, -10.7), Vector3(0.094, 1.27, 0.09), 0, _coating(Color("ff4424"), 0.014))
		for z in [-5.4, 5.4]:
			var p := Vector3(float(s) * 5.86, 0, z)
			_model("pillar", p)
			_solid(p + Vector3.UP * 2.1, Vector3(1.0, 4.2, 1.0))
		_letter(Vector3(float(s) * 8.69, 2.01, -11.48), 0.0, "04", Color("d4c8ad"), 1.88)
		_letter(Vector3(float(s) * 8.68, 0.69, -11.45), 0.0, "USV-04   /   BRIDGE", Color("b9aa8b"), 0.35)
	for x in [-2.94, 2.94]:
		_plate(Vector3(x, 0.012, -6.85), Vector3(0.087, 0.008, 7.59), 0.0, _sector_paint[0])
	_plate(Vector3(0, 0.012, -6.8), Vector3(5.84, 0.008, 0.1), 0, _sector_paint[0])
	_panel(Vector3(-5.83, 3.08, -4.61), 0, "<   CARGO BAY", 1, 4.18)
	_panel(Vector3(5.83, 3.08, -4.61), 0, "ENGINE HALL   >", 2, 4.34)
	_portal(Vector3(-12, 0, 0), HALF_PI, "W  /  CARGO BAY", 1, "BRIDGE HUB", 0)
	_portal(Vector3(12, 0, 0), -HALF_PI, "E  /  ENGINES", 2, "BRIDGE HUB", 0)
	_portal(Vector3(0, 0, 12), PI, "PUMP DECK", 3, "BRIDGE HUB", 0)
	_furniture("crate", Vector3(-9.2, 0, -8.32))
	_furniture("crate", Vector3(9.8, 0, 9.57))
	_furniture("crate", Vector3(8.22, 0, 9.57))


func _paint_terminal() -> void:
	var backing := _coating(Color("14110c"))
	_plate(Vector3(0, 2.31, -4.23), Vector3(3.02, 0.55, 0.18), 0, backing)
	_power_text = _letter(Vector3(-0.59, 2.32, -4.11), 0.0, "", Color("e0d4b6"), 0.172)
	for i in 4:
		var lamp := _coating(Color.WHITE, 0.005)
		_status.append(lamp)
		_plate(Vector3(0.46 + i * 0.277, 2.32, -4.109), Vector3(0.192, 0.209, 0.072), 0, lamp)
	_letter(Vector3(0, 0.91, -3.22), 0.0, "MAGNETIC RECORDS    ·    1968", Color("d6be86"), 0.16)


func _portal(p: Vector3, yaw: float, front: String, a: int, back: String, b: int) -> void:
	_model("bulkhead_door", p, yaw, a)
	for s in [-1, 1]:
		var side := Vector3(float(s) * 2.952, 1.62, 0).rotated(Vector3.UP, yaw)
		_solid(p + side, Vector3(0.95, 3.24, 1.85) if absf(sin(yaw)) > 0.5 else Vector3(1.85, 3.24, 0.95))
	var norm := Vector3.BACK.rotated(Vector3.UP, yaw)
	_panel(p + norm * 0.584 + Vector3.UP * 3.16, yaw, front, a, 3.57)
	_panel(p - norm * 0.584 + Vector3.UP * 3.16, yaw + PI, back, b, 3.57)


func _furniture(kind: String, p: Vector3, yaw: float = 0.0) -> void:
	_model(kind, p, yaw)
	var dims := Vector3(1.43, 1.08, 1.46)
	if kind == "pillar":
		dims = Vector3(1.1,4.2,1.1)
	if kind == "rack":
		dims = Vector3(5.77, 3.29, 1.69)
	if kind == "turbine":
		dims = Vector3(5.36, 2.64, 2.54)
	if yaw != 0.0:
		dims = Vector3(dims.z, dims.y, dims.x)
	_solid(p + Vector3.UP * dims.y * 0.5, dims)


func _wings() -> void:
	for z in [-32.0, -16.0, 0.0, 16.0, 32.0]:
		_furniture("rack", Vector3(-56, 0, z - 2.26))
		_furniture("rack", Vector3(-47.6, 0, z + 2.32))
		_furniture("crate", Vector3(-38.0, 0, z - 2.09))
		_furniture("turbine", Vector3(56, 0, z - 2.05))
		if z != -16.0:
			_furniture("turbine", Vector3(32, 0, z + 1.94))
	for x in [32.0, 40.0, 48.0, 56.0, 64.0]:
		_model("catwalk", Vector3(x, 0.0, -31.87))
		_model("catwalk", Vector3(x, 0.0, 31.87))
	for z in [-24.0, -8.0, 8.0, 24.0]:
		_furniture("crate", Vector3(-42.24, 0, z + 1.73))
		_furniture("crate", Vector3(-42.24, 0, z + 0.23))
		_furniture("crate", Vector3(64.0 + 2.05, 0, z + 2.02))
		_furniture("crate", Vector3(37.75, 0, z - 1.65))
		_furniture("rack", Vector3(-66.32, 0, z), HALF_PI)
	for x in [-48.0, -24.0, 24.0, 48.0]:
		var zone := 1 if x < 0 else 2
		var name_tag := "PORT  /  CARGO" if x < 0 else "STBD  /  ENGINE"
		_portal(Vector3(x, 0, -36), 0.0, "FWD  /  PUMPS", 3, name_tag, zone)
		_portal(Vector3(x, 0, 36), PI, "AFT  /  PUMPS", 3, name_tag, zone)
	_portal(Vector3(0, 0, 36), PI, "AFT  /  DRAIN 04", 3, "BRIDGE HUB", 0)
	for x in [-36.0, 36.0]:
		var zone := 1 if x < 0 else 2
		var front := "CARGO  /  FUSES" if x < 0 else "AUX  /  G2 G3 G4"
		_portal(Vector3(x, 0, 0), HALF_PI if x < 0 else -HALF_PI, front, zone, "HUB  /  AIRLOCK", 0)
	for x in [-64.0, -40.0, -24.0, 24.0, 40.0, 64.0]:
		var zone := 1 if x < 0 else 2
		var sign_text := "HUB   >" if x < 0 else "<   HUB"
		_panel(Vector3(x, 3.01, -1.4), 0, sign_text, zone, 2.65)
		_panel(Vector3(x, 3.01, 1.4), PI, "HUB   >" if x > 0 else "<   HUB", zone, 2.65)
	for z in [-48.0, 48.0, -64.0, 64.0]:
		_panel(Vector3(0.0, 3.0, z), HALF_PI, "P  /  CARGO BAY", 1, 3.42)
		_panel(Vector3(0.2, 3.0, z), -HALF_PI, "S  /  ENGINE HALL", 2, 3.42)


func _sections() -> void:
	# Aft Armory occupies lower cells x 6..8, z -5..-3. Keep the central aisle clear.
	for p: Vector3 in [Vector3(48.5,-6,-39.2), Vector3(59.6,-6,-39.2)]:
		_furniture("rack", p)
	for p: Vector3 in [Vector3(46.2,-6,-22.2), Vector3(63.4,-6,-22.2), Vector3(64.0,-6,-27.2)]:
		_furniture("crate", p)
	_portal(Vector3(44.0, -6.0, -32.0), -HALF_PI, "AFT ARMORY  /  WEAPONS", 4, "PUMP DECK", 3)
	_panel(Vector3(55.6,-3.1,-36.06), 0.0, "ARMORY   /   WEAPONS + AMMO", 4, 3.5)
	_panel(Vector3(55.6,-3.1,-27.94), PI, "CAUTION   /   HULL CRAWLERS", 4, 3.5)
	# Emergency Surge Bay occupies lower cells x -8..-6, z 5..7.
	_furniture("rack", Vector3(-57.8,-6,58.75))
	for p: Vector3 in [Vector3(-46.2,-6,38.2), Vector3(-62.0,-6,38.0), Vector3(-45.8,-6,58.0)]:
		_furniture("crate", p)
	_portal(Vector3(-44.0, -6.0, 48.0), HALF_PI, "SURGE BAY  /  LIGHTS", 5, "PUMP DECK", 3)
	_panel(Vector3(-56.0,-3.1,44.06), PI, "ONE-USE LIGHT SURGE   /   14 s", 5, 3.9)


func _beacon(pos: Vector3, tone: Color, energy: float, reach: float, fade_distance: float = 0.0) -> void:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = tone
	light.light_energy = energy*.22
	light.omni_range = reach
	light.omni_attenuation = 1.12
	light.light_volumetric_fog_energy = .5
	if fade_distance > 0.0:
		light.distance_fade_enabled = true
		light.distance_fade_begin = fade_distance
		light.distance_fade_length = 5.0
	_group(pos).add_child(light)


func _quarantine() -> void:
	# The pump isolated the nest. Its transmitter doubles as the lure in the finale.
	_relay_light = _coating(Color("ffc56d"), .85)
	_model("breaker_panel", RELAY)
	_solid(RELAY + Vector3.UP * .98, Vector3(1.37,1.96,.72))
	_relay_label = _letter(RELAY + Vector3(0,2.43,.2), 0, "PUMP  /  AUX", Color("ffd185"), .24)
	_relay_label.double_sided = true
	for side: float in [-1,1]:
		_plate(RELAY + Vector3(0,1.4,.38*side),Vector3(1,.1,.04),0,_relay_light)
		_plate(RELAY + Vector3(.62*side,1.16,0),Vector3(.06,1.7,.76),0,_relay_light)
	items.append({"kind":"relay", "pos":RELAY, "use":RELAY + Vector3(0,1.35,.38), "yaw":0.})
	var belt := TorusMesh.new()
	belt.inner_radius = 5.9
	belt.outer_radius = 6.0
	_ring = MeshInstance3D.new()
	_ring.mesh = belt
	_ring.material_override = _relay_light
	_ring.position = RELAY + Vector3.UP * .13
	_ring.visible = false
	add_child(_ring)

	# The stowed riveter on a cargo crate is independent of optional weapon caches.
	_locker = (load("res://assets/models/rivet_gun.glb") as PackedScene).instantiate()
	add_child(_locker)
	_locker.position = LOCKER + Vector3(0,1.18,0)
	_locker.rotation = Vector3(0,PI/2,PI/2)
	_locker.scale = Vector3.ONE * 1.6
	for child in _locker.find_children("*","MeshInstance3D",true,false):
		(child as MeshInstance3D).material_override = _metal
	_panel(LOCKER + Vector3.UP * 2.3,0,"RESCUE   /   07",1,2.65)
	_plate(LOCKER + Vector3(0,1.08,.68),Vector3(1.29,.06,.06),0,_coating(Color("ff863e"),1.1))
	items.append({"kind":"locker", "pos":LOCKER, "use":LOCKER + Vector3(0,1.19,.31), "yaw":0.})

	# A permanent break in the baked mesh keeps both players and AI outside.
	# Only the cross-door link and the physical shutter change at runtime.
	_seal_collision = _solid(SEAL + Vector3.UP*2.1, Vector3(8.0,4.2,.48))
	_seal_link = _link(SEAL + Vector3.FORWARD*1.35, SEAL + Vector3.BACK*1.35, true)
	_seal_link.enabled = false
	_seal = Node3D.new()
	add_child(_seal)
	var steel := _coating(Color("253842"))
	var rust := _coating(Color("b24326"))
	var alarm := _coating(Color("ff512c"), .85)
	for i: int in 12:
		var rib := _plate(SEAL + Vector3((i-5.5)*.658,2.05,0),Vector3(.64,4.1,.48),0,steel)
		rib.reparent(_seal)
	for y: float in [.32, 3.7]:
		_plate(SEAL + Vector3(0,y,-.26),Vector3(7.82,.21,.09),0,rust).reparent(_seal)
		_plate(SEAL + Vector3(0,y+.14,-.28),Vector3(7.82,.04,.09),0,alarm).reparent(_seal)
	_seal_sign = _letter(SEAL + Vector3(0,2.53,-.33),PI,"Q  /  04     QUARANTINE",Color("ff9260"), .42)
	_seal_sign.reparent(_seal)
	_letter(SEAL + Vector3(0,1.62,-.33),PI,"THREE SEALS REQUIRED",Color("a4d7d6"),.25).reparent(_seal)
	items.append({"kind":"seal", "pos":SEAL, "use":SEAL + Vector3(0,1.52,-.5), "yaw":PI})
	_beacon(SEAL + Vector3(0,3,-2), Color("ff532b"),3.6,7)
	var manifest := ["VALE","LIN","REYES","ORTIZ","ION","AKIN","PARK","DIAZ","YU","VEGA"]
	for side: float in [-1,1]:
		_beacon(Vector3(side*6.5,2.8,88),Color("f55334"),4.2,12)
		for z: float in [81.5,94.5]:
			var foot := Vector3(side*5.6,0,z)
			_furniture("pillar", foot)
			for band: float in [.45,2.9]:
				_plate(foot + Vector3.UP*band,Vector3(1.49,.095,1.49),0,alarm)
		for j: int in 5:
			var x := side * (1.16 + j*1.94)
			var tank := Vector3(x,0,98.62)
			_model("pressure_valve",tank,PI)
			_solid(tank+Vector3.UP*.98,Vector3(1.4,1.96,.76))
			_plate(tank + Vector3(0,2.36,-.14),Vector3(.13,3.43,.14),0,rust)
			_plate(tank + Vector3(0,2.15,-.32),Vector3(.65,.08,.1),0,alarm)
			var slot := j + (5 if side>0 else 0)
			_letter(tank + Vector3(0,2.51,-.5),PI,"%02d  %s" % [slot+1,manifest[slot]],Color("f3b788"),.21)
	_panel(Vector3(0,3.15,98.1),PI,"ISOLATION     /     LAST WATCH",1,6.2)
	_beacon(Vector3(0,3,92),Color("4ce4cd"),3.2,9.5)
	_beacon(Vector3(0,3,75),Color("f79252"),2.0,9.5)


func set_relay(label: String, color: Color, show_ring: bool = false) -> void:
	_relay_label.text = label
	_relay_label.modulate = color
	_relay_light.emission = color
	_relay_light.albedo_color = color
	_ring.visible = show_ring


func open_seal() -> void:
	_seal_collision.set_deferred("disabled", true)
	_seal_link.enabled = true
	create_tween().tween_property(_seal,"position:y",4.5,1.1).set_trans(Tween.TRANS_SINE)
	_beacon(SEAL + Vector3(0,3,-1), Color("60ffd7"),4.0,7)



func _extensions() -> void:
	# Append after story interactables to preserve network station IDs.
	_cache("ammo_box",-112,25.5)
	_cache("ammo_box",96,33.5)
	_cache("ammo_box",-80,-22.5,1)
	_cache("ammo_box",-56,25.5,-1)
	_cache("ammo_box",56,33.5,-1)
	_cache("battery",-94.5,-56)
	_cache("battery",81.45,48)
	_cache("battery",78.55,24,1)
	_cache("battery",81.4,0,-1)
	for row: Array in [
		[Vector3(-68,0,-32),HALF_PI,"PORT  /  BALLAST  01",1],
		[Vector3(-68,0,16),HALF_PI,"PORT  /  BALLAST  02",1],
		[Vector3(68,0,32),-HALF_PI,"STBD  /  BALLAST  03",2],
		[Vector3(68,0,0),-HALF_PI,"STBD  /  BALLAST  04",2],
		[Vector3(-40,6,-28),0.0,"CABLES  /  NORTH",1],
		[Vector3(-44,-6,-32),HALF_PI,"BILGE  /  WEST",3]]:
		_portal(row[0],row[1],row[2],row[3],"RETURN  /  INNER RING",row[3])
	for p: Vector3 in [Vector3(-80,0,-32),Vector3(-104,0,-16),Vector3(-80,0,40),
			Vector3(96,0,-24),Vector3(80,0,16),Vector3(104,0,48),
			Vector3(-64,6,-48),Vector3(-16,6,-56),Vector3(80,6,16),
			Vector3(-80,-6,24),Vector3(-64,-6,0),Vector3(64,-6,0)]:
		_beacon(p+Vector3.UP*3.22,Color("ff4822") if p.x<0 else Color("42d1c6"),1.25,6.0)
		_model("fixture",p+Vector3.UP*3.55)
		# Double-sided illuminated bay IDs and striped landing marks at the
		# outer junctions. No colliders are added in the chase lanes.
		var port := p.x<0
		var band := Color("ed643d") if port else Color("3fdac5")
		var nameplate := "BILGE" if p.y<0 else ("CABLE" if p.y>0 else "BALLAST")
		var code := "%s   /   %s%02d%s%02d" % [nameplate, "P" if port else "S",
			roundi(absf(p.x)/8),"N" if p.z<0 else "A",roundi(absf(p.z)/8)]
		_plate(p+Vector3.UP*2.94,Vector3(3.18,.52,.082),0,_coating(Color("101519")))
		var edge := _coating(band,.31)
		_plate(p+Vector3.UP*2.69,Vector3(3.18,.033,.108),0,edge)
		for side: float in [-1.0,1.0]:
			var label := _letter(p+Vector3(0,2.948,.054*side),0 if side>0 else PI,code,band.lightened(.21),.217)
			label.shaded = false
			for j in 3:
				_plate(p+Vector3(side*1.32,.095 if p.y<=0 else .035,(j-1)*.26),
					Vector3(.69,.016,.11),-.52*side,edge)

func _routes() -> void:
	for cell in map_cells:
		if cell.y <= 8 and (cell.x % 3 == 0 or cell.x == -8 or cell.x == 8) and cell.y % 2 == 0:
			patrol_points.append(Vector3(cell.x * 8, 0, cell.y * 8))
	for p in [Vector3(4.5, 3.16, 7.2), Vector3(-36.95, 3.06, 2.33),
			Vector3(19.2, 3.1, 2.8), Vector3(1.96, 3.12, 44.63)]:
		var focus := Vector3(0, 1, -3)
		match _area(p):
			1: focus = Vector3(-56, 1.17, 0)
			2: focus = Vector3(27.0, 1.28, -1.76)
			3: focus = Vector3(0, 1, 30)
		cameras.append(Transform3D(Basis.IDENTITY, p).looking_at(focus, Vector3.UP))

func _lamp_fixture(p: Vector3, yaw: float, glass: StandardMaterial3D) -> MeshInstance3D:
	var piece := _model("fixture", p, yaw)
	piece.scale = Vector3(0.72, 0.86, 0.82)
	for surface in piece.mesh.get_surface_count():
		var mat := piece.mesh.surface_get_material(surface) as StandardMaterial3D
		if mat != null and mat.resource_name in ["Light", "Warm"]:
			piece.set_surface_override_material(surface, glass)
	return piece


func _lamp(pos: Vector3, yaw: float, strength: float, fault: float, index: int) -> void:
	var group := _group(pos)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("c7a676")
	glass.roughness = 0.3
	glass.emission_enabled = true
	glass.emission = LAMP_TINT
	glass.emission_energy_multiplier = 0.42 * strength
	_lamp_fixture(pos, yaw, glass)
	var turn := Basis(Vector3.UP, yaw)
	for x: float in [-0.52, -0.26, 0.0, 0.26, 0.52]:
		_plate(pos + turn * Vector3(x, -0.145, 0), Vector3(0.03, 0.03, 0.34), yaw, _lamp_iron)
	for z: float in [-0.16, 0.16]:
		_plate(pos + turn * Vector3(0, -0.145, z), Vector3(1.62, 0.026, 0.026), yaw, _lamp_iron)
	for x: float in [-0.55, 0.55]:
		_plate(pos + turn * Vector3(x, 0.40, 0), Vector3(0.035, 0.50, 0.035), 0.0, _lamp_iron)
	var light := OmniLight3D.new()
	light.position = pos + Vector3.DOWN * 0.34
	light.light_color = LAMP_TINT
	light.light_energy = strength
	light.light_specular = 0.32
	light.omni_range = 10.0
	light.omni_attenuation = 1.4
	light.shadow_enabled = false
	group.add_child(light)
	var buzz: AudioStreamPlayer3D = null
	if DisplayServer.get_name() != "headless":
		buzz = Sound.at(group, pos - Vector3.UP * 0.2, "lamp_buzz_loop", -80.0, 9.5)
		buzz.stop()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4100 + index * 7919
	var failing := fault > 0.5
	_lamps.append({
		"anchor": pos - Vector3.UP * 1.65,
		"light": light,
		"glass": glass,
		"buzz": buzz,
		"phase": rng.randf_range(0.0, TAU),
		"pitch": rng.randf_range(0.92, 1.06),
		"energy": strength,
		"glow": 0.26 * strength,
		"intact": index % 4 == 0,
		"severity": fault if failing else 0.14,
		"rate": rng.randf_range(0.19, 0.31) if failing else rng.randf_range(0.09, 0.14),
		"window": rng.randf_range(0.07, 0.12) if failing else rng.randf_range(0.018, 0.03),
		"db": -19.0 if failing else -22.0,
	})


# Reserve floor space at closed walls only. Check the footprint and the exit.
var shelters: Array[Dictionary] = []

func _alcove(point: Vector3, yaw: float, side: int) -> void:
	var frame := Basis(Vector3.UP,yaw)
	var trim := _coating(Color("85ded8"),.65)
	var panel := _coating(Color("294448"),.07)
	var span := Vector3(2.64,2.64,1.84)
	_solid(point+frame*Vector3(0,1.32,.45),span if side%2==0 else Vector3(span.z,span.y,span.x))
	for sign_x: float in [-1.,1.]:
		_plate(point+frame*Vector3(1.25*sign_x,1.3,.45),Vector3(.14,2.6,1.84),yaw,_metal)
		_plate(point+frame*Vector3(.98*sign_x,1.1,1.30),Vector3(.68,2.2,.14),yaw,panel)
		_plate(point+frame*Vector3(.66*sign_x,1.10,1.38),Vector3(.045,2.2,.055),yaw,trim)
		_plate(point+frame*Vector3(1.16*sign_x,.94,.46),Vector3(.065,.08,1.53),yaw,trim)
	_plate(point+frame*Vector3(0,2.61,.45),Vector3(2.64,.10,1.84),yaw,_metal)
	_plate(point+frame*Vector3(0,2.40,1.32),Vector3(2.64,.40,.14),yaw,_lamp_iron)
	_plate(point+frame*Vector3(0,2.19,1.32),Vector3(1.37,.053,.16),yaw,trim)
	_plate(point+frame*Vector3(0,.56,1.29),Vector3(1.30,1.12,.13),yaw,_metal)
	_plate(point+frame*Vector3(0,1.13,1.29),Vector3(1.34,.06,.19),yaw,panel)
	_plate(point+frame*Vector3(0,.10,.46),Vector3(2.38,.065,1.6),yaw,panel)
	_letter(point+frame*Vector3(0,2.39,1.40),yaw,"REFUGE   /   %03d" % (shelters.size()+1),Color("cafffa"),.175).shaded = false
	_beacon(point+frame*Vector3(0,1.98,.91),Color("a7eeff"),1.38,3.5,12.)

func _salvage() -> void:
	var bounds: Array[AABB] = []
	for tile: CollisionShape3D in _static.get_children():
		if tile.shape is BoxShape3D and tile.get_meta("role","") != "floor":
			var size: Vector3 = tile.shape.size
			bounds.append(AABB(tile.position-size*.5,size))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4312
	for deck: int in deck_cells:
		for cell: Vector2i in deck_cells[deck]:
			var base := Vector3(cell.x*8,deck*6,cell.y*8)
			if _shaft_tops.has(base) or _shaft_bases.has(base) or _ports.has(base):
				continue
			if Vector3i(cell.x,deck,cell.y) in office_cells:
				continue
			if rng.randf()<.74 or base==Vector3.ZERO:
				var pile := _model("litter_%d" % rng.randi_range(0,3),base+Vector3.UP*(.062 if deck<0 or (deck==0 and _area(base)==3) else 0.),rng.randi_range(0,3)*HALF_PI)
				pile.visibility_range_end = 21
				pile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if base.z>65 and deck==0:
				continue
			var shift := rng.randi_range(0,3)
			for j in 4:
				var side := (shift+j)%4
				if deck_cells[deck].has(cell+DIRS[side]):
					continue
				var yaw := -side*HALF_PI
				var front := Vector3.BACK.rotated(Vector3.UP,yaw)
				var point := base-front*2.87
				if shelters.any(func(v): return v.pos.distance_to(point)<12.0 and absf(v.pos.y-point.y)<1.0):
					continue
				var area := AABB(point+front*.62+Vector3(-.82,.10,-.82),Vector3(1.64,2.31,1.64)).expand(point-front*.46+Vector3.UP)
				if deck <= 0:
					var extent := Vector3(1.36,1.31,1.44) if side%2==0 else Vector3(1.44,1.31,1.36)
					area = AABB(point+front*.97+Vector3.UP*1.41-extent,extent*2.)
				if bounds.any(func(box): return box.intersects(area)):
					continue
				if items.any(func(d): return d.use.distance_to(point)<3.1):
					continue
				if deck <= 0:
					_alcove(point,yaw,side)
					shelters.append({"pos":point,"yaw":yaw,"use":point+front*1.51+Vector3.UP*1.42,"door":point+front*2.33,"kind":"refuge","room":true})
					break
				_model("refuge",point,yaw)
				_solid(point+Vector3.UP*1.18,Vector3(1.16,2.36,.91) if side%2==0 else Vector3(.91,2.36,1.16))
				_letter(point+front*.51+Vector3.UP*2.105,yaw,"HIDE  %03d" % (shelters.size()+1),Color("201a15"),.123)
				shelters.append({"pos":point,"yaw":yaw,"use":point+front*.68+Vector3.UP*1.31,"door":point+front*1.49,"kind":"refuge"})
				break

func _build_lamps() -> void:
	# Pools of amber light pick out landmarks on each deck.
	var layout: Array = [
		[Vector3(2.8, 3.56, -0.8), HALF_PI, 1.05, 0.72],
		[Vector3(-2.8, 3.56, 14.6), 0.0, 0.92, 0.0],
		[Vector3(-18.4, 3.56, 2.0), 0.0, 0.98, 0.86],
		[Vector3(-56.0, 3.56, 17.1), 0.0, 0.90, 0.0],
		[Vector3(-63.2, 3.56, -22.5), 0.0, 0.86, 0.80],
		[Vector3(24.0, 3.56, -0.8), 0.0, 0.94, 0.0],
		[Vector3(48.0, 3.56, -16.2), 0.0, 0.90, 0.78],
		[Vector3(64.0, 3.56, 0.2), 0.0, 0.92, 0.0],
		[Vector3(40.0, 3.56, 16.2), 0.0, 0.92, 0.70],
		[Vector3(-24.0, 3.56, 45.0), 0.0, 0.96, 0.0],
		[Vector3(-52.0, 3.56, 0.4), 0.0, 0.90, 0.76],
		[Vector3(2.2, 3.56, 30.2), HALF_PI, 0.92, 0.0],
		[Vector3(-30.5, 9.56, -16.8), 0.0, 0.92, 0.82],
		[Vector3(40.8, 9.56, 14.0), HALF_PI, 0.94, 0.0],
		[Vector3(-23.6, 9.56, 0.4), 0.0, 0.86, 0.88],
		[Vector3(23.6, 9.56, 0.4), 0.0, 0.86, 0.0],
		[Vector3(-24.2, -2.44, -45.2), 0.0, 0.98, 0.0],
		[Vector3(1.2, -2.44, 45.2), HALF_PI, 0.94, 0.80],
		[Vector3(-26.0, -2.44, 16.5), 0.0, 0.88, 0.74],
		[Vector3(24.2, -2.44, 16.5), 0.0, 0.88, 0.90],
		[Vector3(56.0, -2.44, -32.0), 0.0, 1.02, 0.0],
		[Vector3(65.0, -2.44, -27.4), HALF_PI, 0.92, 0.76],
		[Vector3(-57.0, -2.44, 48.0), 0.0, 1.02, 0.0],
		[Vector3(-64.6, -2.44, 54.8), 0.0, 0.92, 0.78],
		[Vector3(-104,3.56,-32),0.0,1.0,.81],
		[Vector3(104,3.56,24),0.0,.91,.72],
		[Vector3(-48,9.56,-64),HALF_PI,.92,.82],
		[Vector3(-80,-2.44,-24),0.0,.92,.83],
	]
	for i: int in layout.size():
		var row: Array = layout[i]
		_lamp(row[0], row[1], row[2], row[3], i)


func _link(a: Vector3,b: Vector3,both: bool) -> NavigationLink3D:
	var link := NavigationLink3D.new()
	link.bidirectional = both
	link.start_position = a
	link.end_position = b
	link.enter_cost = .65 if both else 1.5
	link.name = ("Ramp" if both else "Drop")+str(get_child_count())
	add_child(link)
	return link


func _connect_decks() -> void:
	for ramp: Dictionary in ramps:
		var a: Vector3 = ramp.a
		var b: Vector3 = ramp.b
		var direction := Vector3(b.x-a.x,0,b.z-a.z).normalized()
		var low := a if b.y>a.y else b
		var high := b if b.y>a.y else a
		var rise := direction if b.y>a.y else -direction
		var center := (a+b)*.5
		var yaw := atan2(rise.x,rise.z)
		_model("incline",center,yaw)
		_beacon(center+Vector3.UP*2.66,Color("ffcf92"),6.6,8.2,25.)
		for edge_sign: float in [-1.,1.]:
			for step in 5:
				var marker := center + rise*(step-2)*1.45 + Vector3.UP*(.40+(step-2)*1.0875)
				_plate(marker+Basis(Vector3.UP,yaw).x*edge_sign*2.16,Vector3(.055,.102,.38),yaw,_coating(Color("ffbf71"),1.25))
		var slope := Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,-atan2(6.,8.))
		var slab := _solid(center-slope.y*.1,Vector3(8,.2,10),"ramp")
		slab.basis = slope
		for side: float in [-1.,1.]:
			var edge := center + slope.x * (side*3.13)
			var border := _solid(edge+Vector3.UP*1.6,Vector3(1.77,4.1,10),"ramp")
			border.basis = slope
			var skin := _solid(center+slope.x*(side*3.82)+Vector3.UP*2,Vector3(.36,10.4,8),"ramp")
			skin.rotation.y = yaw
		var up := "UP   /   CABLES" if high.y>0 else "UP   /   HALLS"
		var down := "DOWN   /   PUMPS" if low.y<0 else "DOWN   /   HALLS"
		_panel(low+rise*3.52+Vector3.UP*3.0,yaw+PI,up,_area(high),3.54)
		_panel(high-rise*3.52+Vector3.UP*3.0,yaw,down,_area(low),3.54)
		ramp.link = _link(a+direction*3.17,b-direction*3.17,true)
	for hatch: Dictionary in hatches:
		var p: Vector3 = hatch.pos
		var lid := _model("drain_hatch",p)
		var collision := _solid(p-Vector3.UP*.065,Vector3(2,.13,2),"cover")
		var link := _link(p+Vector3(0,0,-1.84),p+Vector3.DOWN*Layout.STEP,false)
		var free: bool = hatch.requires==0
		hatch.cover = lid
		hatch.collision = collision
		hatch.link = link
		link.enabled = free
		collision.disabled = free
		lid.position.x += 2.12 if free else 0.0
		var label := _letter(p+Vector3(0,.041,1.62),0,"",Color("ffa64f"),.22)
		label.rotation.x = -HALF_PI
		label.modulate = Color("efb46a")
		label.text = "DROP  /  ONE WAY" if free else ("LOCK  /  VALVE" if hatch.requires==1 else "LOCK  /  BREAKER")
		hatch.label = label
	# Bake routes on every deck. Avoid assigning a patrol stop inside a shaft.
	for deck: int in [-1,1]:
		for cell: Vector2i in deck_cells[deck]:
			var p := Vector3(cell.x*8,deck*Layout.STEP,cell.y*8)
			if (cell.x+cell.y)%4==0 and not _shaft_tops.has(p):
				patrol_points.append(p)


func _services() -> void:
	var controls: Array[Vector3] = [Vector3(1.55,-6,46.8), Vector3(41.65,6,14.92)]
	for i: int in 2:
		var p := controls[i]
		var valve := i==0
		var type := "valve" if valve else "breaker"
		_model("pressure_valve" if valve else "breaker_panel",p)
		_solid(p+Vector3.UP*.98,Vector3(1.37,1.96,.72))
		var target := p+Vector3(0,1.15,.43)
		items.append({"kind":type,"pos":p,"yaw":0.,"use":target})
		var indicator := _coating(Color("fd4f36"), 0.025)
		_indicators.append(indicator)
		_plate(p+Vector3(0,1.91,.365),Vector3(.34,.058,.034),0,indicator)
		if valve:
			_wheel = _model("handwheel",target)
		else:
			_switch = _plate(target,Vector3(.32,.16,.17),0,_coating(Color("eb8937")))
		_panel(p+Vector3.UP*2.55,0,"V1   /   PRESSURE" if valve else "B1   /   G4 RELAY",_area(p),2.93)
		_panel(p+Vector3.UP*2.55+Vector3.FORWARD*.175,PI,"V1   /   PRESSURE" if valve else "B1   /   G4 RELAY",_area(p),2.93)
	# Route stencils on both sides of the two long bypasses.
	for s: float in [-1.0,1.0]:
		_panel(Vector3(0,-3.18,39.6+s*.10),0. if s<0 else PI,"V1    /   SOUTH PUMP",3,3.64)
		_panel(Vector3(31.85+s*.10,8.72,16),HALF_PI if s<0 else -HALF_PI,"B1    /   EAST RELAY",2,3.64)
	# Append new pickups AFTER valve (20) and breaker (21) so every index stays stable.
	_cache("ammo_box", 55.0, -26.0, -1)
	_cache("arc_cutter", 66.4, -33.0, -1, 0.0)
	_cache("light_surge", -65.4, 51.0, -1)
	_cache("ammo_box", -50.5, 57.5, -1)
	_cache("ammo_box", -24.0, -2.55, 0)


func activate_system(flag: int) -> void:
	if systems & flag:
		return
	systems |= flag
	var mat := _indicators[0 if flag==1 else 1]
	mat.albedo_color = Color("63f7cb")
	mat.emission = mat.albedo_color
	if flag==1:
		create_tween().tween_property(_wheel,"rotation:z",TAU,.83)
	else:
		create_tween().tween_property(_switch,"position:y",_switch.position.y+.26,.18)
	for hatch: Dictionary in hatches:
		if hatch.requires != flag:
			continue
		var lid: MeshInstance3D = hatch.cover
		var slide := create_tween()
		slide.tween_property(lid,"position:x",lid.position.x+2.12,.56).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		(hatch.collision as CollisionShape3D).set_deferred("disabled",true)
		(hatch.link as NavigationLink3D).enabled = true
		(hatch.label as Label3D).text = "DROP  /  ONE WAY"


func breach(path: Array) -> void:
	for i in path.size():
		var base: Vector3 = path[i]
		if not breach_tiles.has(base):
			_solid(base+Vector3.DOWN*.1,Vector3(8,.2,8),"floor")
			var sides := {}
			for side in 4:
				var offset := Vector3(DIRS[side].x,0,DIRS[side].y)
				sides[side] = [_solid(base+offset*3.82+Vector3.UP*2.1,Vector3(.36,4.2,8) if side%2 else Vector3(8,4.2,.36))]
			breach_tiles[base] = {"mask":15,"walls":sides,"shell":null,"new":true}
		var tile: Dictionary = breach_tiles[base]
		var before: int = tile.mask
		for j in [i-1,i+1]:
			if j<0 or j>=path.size(): continue
			var delta: Vector3 = (path[j]-base)/8.
			var side := DIRS.find(Vector2i(delta.x,delta.z))
			if side<0 or not tile.walls.has(side): continue
			for part in tile.walls[side]:
				part.queue_free()
			tile.walls.erase(side)
			tile.mask &= ~(1<<side)
		if before==tile.mask: continue
		if not tile.shell and not tile.has("new"): continue
		if tile.shell: tile.shell.queue_free()
		var mask: int = tile.mask
		for turn in 4:
			var shape_index := PATTERNS.find(mask)
			if shape_index>=0:
				tile.shell = _model(SHAPES[shape_index],base,-HALF_PI*turn)
				break
			mask = (mask>>1)|((mask&1)<<3)
