extends Node3D
## Playable geometry and the pursuit grid share the same floor and obstacle data.
## The old stage data is expanded into one shared 1-3 site; stages 4 and 5 have
## their own connected layouts.
const L := preload("res://scripts/echo_layout.gd")
const Layout := preload("res://scripts/echo21_layout.gd")
const Shuttle := preload("res://scripts/echo_shuttle.gd")
const DIRS4 := [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const K := preload("res://ui/kit.gd")
const IRON := "37444c"
const RUBBER := "18212a"
const CREAM := "abada2"
const GOLD := "cd7734"
const TINT := ["","76cfef","69edd1","ff6754","df8a57","8ca6c1"]
const WIDTH := 14
const PROPS := {
	"tank":[1.8,1.8,3.0],"surgery":[2.4,1.1,1.3],"research":[2.2,.95,1.7],
	"pod":[1.25,1.2,2.55],"bunk":[2.3,1.05,2.38],"garden":[2.2,1.0,2.3],
	"core":[3.2,2.5,3.1],"lamp":[0.,0.,0.]
}
var stage: int
var rooms := {}
var stations := {}
var grid := AStarGrid2D.new()
var env := Environment.new()
var _wall: StaticBody3D
var _floor_body: StaticBody3D
var _layout_root: Node3D
var _world_environment: WorldEnvironment
var _atmosphere: ShaderMaterial
var _batches := {}
var _mats := {}
var _water := ShaderMaterial.new()
var _ripples: Array[Vector4] = []
var _lights: Array[OmniLight3D] = []
var _bridge_signs: Array[Label3D] = []
var _evac: Array[StandardMaterial3D] = []
var _blacked_out := false
var _glow: StandardMaterial3D
var _time := 0.0
var _rand := RandomNumberGenerator.new()
var _hazard := false
var _dim := 0.
var _actors := {}
var _hull := ShaderMaterial.new()
var _cell := Vector2i.ZERO
var _human_zone_cells: Dictionary = {}
var _human_lights: Array[OmniLight3D] = []
var _human_presence := true
var _glazing: Array[Array] = []
var _departed := false
var _dismissed := {}
var _site := {}
var _blocked_link := Vector2i.ZERO
var _shift_root: StaticBody3D
var _shift_region := Rect2i()
var _shift_round := 0
var _hangar_shuttle_pos := Vector3.ZERO
var _amb := .145
var _threat_dark := false
var _lighting_scale := 1.0
var _window_no := 0
var _trap_lights: Array[OmniLight3D] = []
var _shift_shape: CollisionShape3D
var _shift_visual: Node3D
var _shift_anchor := Vector3.ZERO

func build(number: int) -> void:
	if number < 1 or number > 5:
		push_error("EchoWorld.build received unsupported stage %d" % number)
		return
	stage = number
	_rand.seed = Layout.SEED + maxi(stage, 3)
	_create_layout_root()
	_lighting()
	_build_map()


func _create_layout_root() -> void:
	if is_instance_valid(_layout_root):
		remove_child(_layout_root)
		_layout_root.free()
	_layout_root = Node3D.new()
	_layout_root.name = "GeneratedMap"
	add_child(_layout_root)
	_wall = StaticBody3D.new()
	_wall.name = "WorldCollision"
	_layout_root.add_child(_wall)
	_floor_body = StaticBody3D.new()
	_floor_body.name = "FloorCollision"
	_layout_root.add_child(_floor_body)
	rooms.clear()
	stations.clear()
	_actors.clear()
	_human_zone_cells.clear()
	_human_lights.clear()
	_lights.clear()
	_bridge_signs.clear()
	_batches.clear()
	_mats.clear()
	_ripples.clear()
	_evac.clear()
	_covered.clear()
	_shift_shape = null
	_shift_visual = null
	_shift_root = null
	_shift_anchor = Vector3.ZERO
	_shift_region = Rect2i()
	_blocked_link = Vector2i.ZERO
	_shift_round = 0
	_departed = false
	_dismissed.clear()
	_glazing.clear()
	_hangar_shuttle_pos = Vector3.ZERO
	_hazard = false
	_dim = 0.0
	_blacked_out = false
	_threat_dark = false
	_human_presence = true
	_lighting_scale = 1.0
	_window_no = 0
	_trap_lights.clear()


func _build_map() -> void:
	_site = Layout.data(stage)
	rooms = _site.rooms.duplicate()
	_configure_grid()
	for cell: Vector2i in rooms:
		_cell = cell
		var row: Array = rooms[cell]
		for station: Array in row[5]:
			if station[0] in Layout.HUMANS:
				_human_zone_cells[cell] = true
		if stage <= 3:
			if _site.decks.has(cell):
				_module(cell,row)
			else:
				_maze_module(cell,row)
		elif stage == 4:
			_tunnel_module(cell,row)
		elif cell == Layout.ARENA:
			_build_hangar_arena()
		elif cell.y != -4:
			_hangar_module(cell,row)

	for cell: Vector2i in rooms:
		_cell = cell
		for d: Vector2i in [Vector2i.RIGHT,Vector2i.DOWN]:
			var other := cell+d
			if not connected(cell,other):
				continue
			if stage == 5 and (cell == Layout.ARENA or other == Layout.ARENA):
				# The arena extends through the northern maintenance bay. Its
				# southern wall meets the sound station directly at z = -32.5.
				continue
			var gap_a := 7.0 if _site.sectors.has(cell) else 4.5
			var gap_b := 7.0 if _site.sectors.has(other) else 4.5
			var span := WIDTH-gap_a-gap_b
			var dir := Vector3(d.x,0,d.y)
			var mid := center(cell)+dir*(gap_a+span*.5)
			var yaw := -PI*.5 if d.x else PI
			if span > .1:
				_corridor(mid, yaw, rooms[cell][3],span)
			else:
				var extent := _node(Vector3(1,0,1))
				grid.fill_solid_region(Rect2i(_node(mid)-extent,extent*2+Vector2i.ONE),false)

	# Furniture follows the floor pass so portal carving can't clear solids.
	for cell: Vector2i in rooms:
		_cell = cell
		var row: Array = rooms[cell]
		for data: Array in row[4]:
			_prop(data,center(cell))
		for data: Array in row[5]:
			_prop(data.slice(1),center(cell),data[0])
			if stage == 5:
				var st: Dictionary = stations[data[0]]
				_sign(st.base+st.face*.3+Vector3.UP*2.7,atan2(st.face.x,st.face.z),
					{"tunnel_exit":"HANGAR  /  04","hangar_power":"GÜÇ  /  01","hangar_lure":"YEM  /  02",
					"hangar_trap":"KAPAN  /  03","hangar_board":"MEKİK  /  04"}[data[0]],"bff4ef",.004)
	if stage <= 3:
		_nerves()
		_add_human_zone_lights()
	elif stage == 4:
		_setup_shift_blocker()
		_add_rust_planet()
	_batch()


func connected(a: Vector2i,b: Vector2i) -> bool:
	if absi(a.x-b.x)+absi(a.y-b.y)!=1:
		return false
	var key := Layout.edge(a,b)
	return key != _blocked_link and _site.links.has(key)


func _configure_grid() -> void:
	if rooms.is_empty():
		return
	var min_cell: Vector2i = rooms.keys()[0]
	var max_cell := min_cell
	for cell: Vector2i in rooms:
		min_cell.x = mini(min_cell.x, cell.x)
		min_cell.y = mini(min_cell.y, cell.y)
		max_cell.x = maxi(max_cell.x, cell.x)
		max_cell.y = maxi(max_cell.y, cell.y)
	var margin := Vector2i(24, 24)
	var start := Vector2i(min_cell.x * 28, min_cell.y * 28) - margin
	var finish := Vector2i(max_cell.x * 28, max_cell.y * 28) + margin
	grid = AStarGrid2D.new()
	grid.region = Rect2i(start, finish - start + Vector2i.ONE)
	grid.cell_size = Vector2.ONE * 0.5
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	grid.fill_solid_region(grid.region)


func _floor_at(position: Vector3, size: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = position
	_floor_body.add_child(shape)


func _floor(p: Vector3, half: float, height: float, tone: String) -> void:
	var span := half*2.0
	var size := Vector3(span,.23,span)
	_box(p-Vector3.UP*.115,size,tone)
	_floor_at(p-Vector3.UP*.115,size)
	_box(p+Vector3.UP*(height+.11),Vector3(span,.22,span),RUBBER)
	var extent := Vector2i.ONE*(roundi(span)-1)
	grid.fill_solid_region(Rect2i(_node(p)-extent,extent*2+Vector2i.ONE),false)


func _bulkhead(p: Vector3, half: float, height: float, i: int, color: String, portal: bool) -> void:
	var yaw := -i*PI*.5
	var frame := Basis(Vector3.UP,yaw)
	var wall := p-frame.z*(half-.08)
	if not portal:
		var pos := wall+Vector3.UP*(height*.5)
		var size := Vector3(half*2.,height,.16)
		_solid(pos,_size(size,yaw),false)
		_box(pos,size,IRON,yaw)
		_box(wall+frame*Vector3(0,.66,.1),Vector3(size.x,.24,.08),RUBBER,yaw)
		_box(wall+frame*Vector3(0,height-.4,.12),Vector3(size.x-.8,.065,.06),"!"+color,yaw)
		for s in [-1.,1.]:
			_box(wall+frame*Vector3(half*.59*s,height*.5,.08),Vector3(.32,height,.32),RUBBER,yaw)
		return
	# 3.6 m clearance. Wall frame is a single layer at each side of a
	# shared doorway, with no scaled-then-rotated collision mismatch.
	for s in [-1.,1.]:
		var pos := wall+frame*Vector3(s*(half+1.8)*.5,height*.5,0)
		var size := Vector3(half-1.8,height,.16)
		_solid(pos,_size(size,yaw),false)
		_box(pos,size,IRON,yaw)
		_box(pos+frame*Vector3(0,-height*.25,.09),Vector3(size.x,.16,.1),GOLD,yaw)
		_box(wall+frame*Vector3(1.95*s,1.63,.12),Vector3(.4,3.26,.44),RUBBER,yaw)
		_box(wall+frame*Vector3(1.95*s,1.63,.35),Vector3(.08,2.4,.03),"!"+color,yaw)
	_box(wall+Vector3.UP*((height+3.1)*.5),Vector3(3.9,height-3.1,.44),RUBBER,yaw)
	_box(wall+frame*Vector3(0,.013,.18),Vector3(3.6,.026,.45),GOLD,yaw)


func _maze_module(cell: Vector2i,row: Array) -> void:
	var p := center(cell)
	var tint: String = row[3]
	var h := Layout._hash(cell)
	var data: Dictionary = Layout.SECTORS[_site.sectors[cell]]
	var height := 4.8 if h%3 else 5.8
	_floor(p,7.,height,data.floor)
	var marked := false
	for i in 4:
		var next: Vector2i = cell+DIRS4[i]
		var open := connected(cell,next)
		_bulkhead(p,7.,height,i,tint,open)
		var yaw := -i*PI*.5
		var frame := Basis(Vector3.UP,yaw)
		if open:
			for s in [-1.,1.]:
				_box(p+frame*Vector3(1.27*s,.008,-3.95),Vector3(.074,.014,5.3),GOLD,yaw)
			_box(p+frame*Vector3(0,.01,-5.6),Vector3(.8,.015,.09),"!"+tint,yaw)
			if _site.decks.has(next) or Layout.LANDMARKS.has(next):
				_sign(p+frame*Vector3(0,3.56,-6.6),yaw,rooms[next][2],"dfebde",.005)
		elif not marked and (h%5 == 0 or Layout.LANDMARKS.has(cell)):
			_box(p+frame*Vector3(0,2.72,-6.8),Vector3(5.9,.89,.15),RUBBER,yaw)
			_sign(p+frame*Vector3(0,2.74,-6.7),yaw,row[2],tint,.0047)
			marked = true
	# Distinct service lanes, pipes and contrasting lighting between sectors.
	for s in [-1.,1.]:
		_box(p+Vector3(s*3.4,height-.16,0),Vector3(.24,.32,14),IRON)
		_box(p+Vector3(s*1.24,height-.29,0),Vector3(.23,14,.23),GOLD if s<0 else RUBBER,0,PI*.5,true)
		_box(p+Vector3(0,height-.4,s*1.52),Vector3(5.8,.12,.45),RUBBER)
		_box(p+Vector3(0,height-.48,s*1.52),Vector3(4.7,.036,.18),"!"+tint)
	var sign_x := 1.0 if h%2 else -1.0
	var sign_z := 1.0 if h%3 else -1.0
	var equipment := p+Vector3(sign_x*4.53,0,sign_z*4.45)
	var other := p+Vector3(-sign_x*4.86,0,-sign_z*4.83)
	if Layout.LANDMARKS.has(cell):
		_prop(["generator",0,0,2 if sign_z > 0 else 0],equipment)
		lamp(equipment+Vector3.UP*3.8,Color(tint),2.4,9.,true)
	elif h%4 == 0:
		var pool: Array = data.props
		var chosen: String = pool[(h/11)%pool.size()]
		_prop([chosen,0,0,2 if sign_z > 0 else 0],equipment)
	else:
		var depth := 1.7+float(h%4)*.37
		_solid(equipment+Vector3.UP*depth*.5,Vector3(2.3,depth,2.3))
		if h%3 == 2:
			_box(equipment+Vector3.UP*depth*.5,Vector3(2.32,depth,2.32),IRON,0,0,true)
			for offset in [.16,.86]:
				_box(equipment+Vector3.UP*(depth*offset),Vector3(2.4,.092,2.4),"!"+tint,0,0,true)
		else:
			_box(equipment+Vector3.UP*depth*.5,Vector3(2.3,depth,2.3),RUBBER)
			for offset in [.13,.87]:
				_box(equipment+Vector3.UP*(depth*offset),Vector3(2.32,.085,2.32),GOLD)
	_solid(other+Vector3.UP*height*.5,Vector3(1.3,height,1.3))
	_box(other+Vector3.UP*height*.5,Vector3(1.3,height,1.3),IRON)
	for y in [.62,2.83]:
		_box(other+Vector3.UP*y,Vector3(1.36,.082,1.36),"!"+tint)
	if h%9 == 0:
		lamp(p+Vector3.UP*(height-.68),Color(tint),1.8,10.0,true)


func _tunnel_module(cell: Vector2i,row: Array) -> void:
	var p := center(cell)
	_floor(p,4.5,3.65,"51453e")
	var gallery := cell.y in [0,-3,-6,-9]
	for i in 4:
		var d: Vector2i = DIRS4[i]
		if gallery and d.x != 0:
			_tunnel_window_wall(p+Vector3(d.x,0,d.y)*4.5,-i*PI*.5)
		else:
			_bulkhead(p,4.5,3.65,i,row[3],connected(cell,cell+d))
	for s in [-1.,1.]:
		_box(p+Vector3(s*1.35,.013,0),Vector3(.09,.025,9),"!df8a57")
		_box(p+Vector3(s*3.65,3.33,0),Vector3(.3,.32,9),IRON)
		for z in [-3.6,3.6]:
			_box(p+Vector3(0,3.36,z),Vector3(8.8,.42,.31),RUBBER)
			_box(p+Vector3(0,3.11,z),Vector3(4.6,.046,.18),"!df8a57")
		for z in range(-3,4,2):
			_box(p+Vector3(.23*s,.019,z),Vector3(.58,.02,.09),"!df8a57",-s*.56)
	if not gallery:
		_sign(p+Vector3(0,3.36,-4.17),0,row[2],"ffd795",.004)
		var side := -1 if cell.y%2 else 1
		if cell.y < 0:
			_prop(["crate",side*3.,-2.4],p)
			_prop(["breaker_panel",-side*3.84,1.73,side],p)
	lamp(p+Vector3(0,3.03,0),Color("ffb775"),2.8 if gallery else 1.63,8.,true)


func _tunnel_window_wall(wall: Vector3,yaw: float) -> void:
	var basis := Basis(Vector3.UP,yaw)
	_solid(wall+Vector3.UP*1.825,_size(Vector3(9,3.65,.22),yaw),false)
	for s in [-1.,1.]:
		_box(wall+basis*Vector3(s*3.99,1.83,0),Vector3(1.03,3.66,.35),IRON,yaw)
		_box(wall+basis*Vector3(s*3.49,1.83,.15),Vector3(.18,3.66,.42),GOLD,yaw)
		_box(wall+basis*Vector3(s*1.58,1.83,.08),Vector3(.13,3.66,.23),RUBBER,yaw)
	_box(wall+Vector3.UP*.33,Vector3(9,.66,.45),IRON,yaw)
	_box(wall+Vector3.UP*3.42,Vector3(9,.46,.45),IRON,yaw)
	for y in [.7,3.17]:
		_box(wall+basis*Vector3(0,y,.23),Vector3(7,.12,.29),RUBBER,yaw)
		_box(wall+basis*Vector3(0,y,.392),Vector3(6.86,.024,.035),"!df8a57",yaw)
	_glass_panel(wall+Vector3.UP*1.93,_size(Vector3(7,2.54,.08),yaw))


func _hangar_module(cell: Vector2i,row: Array) -> void:
	var p := center(cell)
	var h := Layout._hash(cell)
	var color: String = "f89754" if cell.x > 1 else "8ca6c1" if cell.y > 0 else "dd5858"
	_floor(p,4.5,5.12,"485668")
	for i in 4:
		_bulkhead(p,4.5,5.12,i,color,connected(cell,cell+DIRS4[i]))
	for s in [-1.,1.]:
		_box(p+Vector3(s*3.76,4.91,0),Vector3(.56,.4,9),GOLD)
		_box(p+Vector3(s*1.17,.022,0),Vector3(.16,.03,9),"ac824a")
		_box(p+Vector3(0,4.71,s*2.6),Vector3(6.9,.14,.28),IRON)
		_box(p+Vector3(0,4.6,s*2.6),Vector3(4.6,.046,.15),"!"+color)
		var crate := p+Vector3(3.*s,0,(-3. if h%2 else 3.)*s)
		var count := 1+h%3 if s<0 else 1
		_solid(crate+Vector3.UP*(.6*count),Vector3(1.96,1.2*count,1.96))
		for j in count:
			var cp := crate+Vector3.UP*(.6+j*1.2)
			_box(cp,Vector3(1.93,1.17,1.93),"38485c" if j%2 else "754b39")
			for band in [-.68,.68]:
				_box(cp+Vector3(band,0,0),Vector3(.1,1.19,1.97),GOLD)
	if h%2 == 0:
		_sign(p+Vector3(0,3.62,-4.08),0,row[2],"c9e6ef",.0046)
	lamp(p+Vector3.UP*4.14,Color(color),2.7,10.6,true)
	if h%3 != 0:
		# The infection winds round container stacks as it spreads from the bay.
		_box(p+Vector3(2.87,3.08,-2.87),Vector3(.45,5.7,.46),"69232b",.52,.31,true)
		for j in 4:
			var bud := Vector3(2.35+.36*sin(j*4.),2.24+j*.42,-2.87+.33*cos(j*3.))
			_box(p+bud,Vector3(.19,.31,.2),"!ff633e" if j%2 else "962e30",.42,j*.63,true)


func _nerves() -> void:
	# Organic conduits run from the iris, through the ceiling and into both
	# banks of pods. Keep the central sight line and the escape route clear.
	var pulse := ShaderMaterial.new()
	pulse.shader = preload("res://shaders/lane_spore.gdshader")
	_mats["axon"] = pulse
	var origin := center(Layout.OFFSET[3])
	for side in [-1,1]:
		for strand in 12:
			var z := -17.35+.58*strand
			var start := origin + Vector3(side*.51,2.2,-16.22)
			var finish := origin + Vector3(side*(3.66+.19*sin(strand)),.07,z)
			var mid := origin + Vector3(side*(1.21+strand*.17),3.37+_rand.randf_range(-.2,.15),z-.56)
			var last := start
			for i in range(1,23):
				var t := i/22.
				var u := (t-.5)*2.
				var p := start.lerp(mid,1.-u*u) if u<0 else mid.lerp(finish,u*u)
				p.x += .135*sin(t*20.+strand)
				p.z += .16*sin(t*16.+strand*.7)
				var d := p-last
				var radius := (.14 if strand%3==0 else .064)*(1.05+.31*sin(t*47.))
				var key := ("axon" if strand%5==0 else "722725" if strand%2==0 else "351d24")+"/tube"
				if not _batches.has(key): _batches[key] = []
				var b := Basis(Quaternion(Vector3.UP,d.normalized())).scaled_local(Vector3(radius,d.length()+.063,radius))
				_batches[key].append(Transform3D(b,(p+last)*.5))
				last = p

static func center(cell: Vector2i) -> Vector3:
	return Vector3(cell.x*WIDTH,0,cell.y*WIDTH)

static func at(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x/WIDTH),roundi(p.z/WIDTH))

static func _node(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x*2),roundi(p.z*2))

func walkable(p: Vector3) -> bool:
	return grid.is_in_boundsv(_node(p)) and not grid.is_point_solid(_node(p))

func _nearest(p: Vector3) -> Vector2i:
	var q := _node(p)
	for radius in range(0,8):
		for x in range(-radius,radius+1):
			for y in range(-radius,radius+1):
				var c := q+Vector2i(x,y)
				if grid.is_in_boundsv(c) and not grid.is_point_solid(c):
					return c
	return _node(center(at(p)))

func route(a: Vector3,b: Vector3) -> PackedVector3Array:
	var line := PackedVector3Array()
	for p: Vector2 in grid.get_point_path(_nearest(a),_nearest(b)):
		line.append(Vector3(p.x,0,p.y))
	return line

func _lighting() -> void:
	if _world_environment == null:
		_world_environment = WorldEnvironment.new()
		_world_environment.name = "WorldEnvironment"
		add_child(_world_environment)
		var sky := Sky.new()
		_atmosphere = ShaderMaterial.new()
		_atmosphere.shader = preload("res://shaders/echo_orbit.gdshader")
		_atmosphere.set_shader_parameter("oxide", preload("res://assets/models/oxide.png"))
		sky.sky_material = _atmosphere
		env.sky = sky
	_world_environment.environment = env
	_atmosphere.set_shader_parameter("tint", Color(TINT[stage]))
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b49a87") if stage == 4 else Color("9aafc5") if stage == 5 else Color("afc5d0")
	env.ambient_light_energy = .19 if stage == 4 else .21 if stage == 5 else .145
	_amb = env.ambient_light_energy
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.14
	env.fog_enabled = true
	env.fog_density = .009 if stage == 4 else .012 if stage == 5 else [.0,.026,.037,.033][stage]
	env.fog_sky_affect = .055
	env.fog_light_color = Color("9b5435") if stage == 4 else Color("53677b") if stage == 5 else [Color.BLACK,Color("5786a7"),Color("548886"),Color("875060")][stage]
	env.fog_light_energy = .34 if stage == 4 else .3 if stage == 5 else .22
	env.glow_enabled = true
	env.glow_bloom = .053
	env.glow_intensity = .62
	_water.shader = preload("res://shaders/overflow.gdshader")
	_water.set_shader_parameter("noise_tex",preload("res://assets/models/oxide.png"))
	_ripples.resize(6)
	_ripples.fill(Vector4.ZERO)
	_hull.shader = preload("res://shaders/aged_steel.gdshader")
	_hull.set_shader_parameter("oxide",preload("res://assets/models/oxide.png"))
	_glow = _material("!82ffe2") as StandardMaterial3D

func _material(id: String) -> Material:
	if not _mats.has(id):
		if id.begins_with("!"):
			var mat := StandardMaterial3D.new()
			mat.emission_enabled = true
			mat.emission = Color(id.substr(1))
			mat.albedo_color = mat.emission
			mat.emission_energy_multiplier = 2.4
			_mats[id] = mat
		else:
			var hull := ShaderMaterial.new()
			hull.shader = preload("res://shaders/echo_hull.gdshader")
			hull.set_shader_parameter("paint",Color(id))
			hull.set_shader_parameter("oxide",preload("res://assets/models/oxide.png"))
			hull.set_shader_parameter("wet",1. if stage==2 else .0)
			_mats[id] = hull
	return _mats[id]

func _box(p: Vector3, size: Vector3, id: String, yaw := 0., roll := 0., tube := false) -> void:
	var key := id+("/tube" if tube else "")
	if stage <= 3:
		# Split industrial halls into render batches so distant geometry can
		# be culled as a unit, including during a blackout.
		key += "@%d,%d" % [floori(p.x/70.),floori(p.z/70.)]
	if not _batches.has(key):
		_batches[key] = []
	var basis := Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,roll)
	_batches[key].append(Transform3D(basis.scaled_local(size),p))

func _batch() -> void:
	for key: String in _batches:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var mesh: PrimitiveMesh
		var shape_key := key.get_slice("@",0)
		if shape_key.ends_with("/tube"):
			var cyl := CylinderMesh.new()
			cyl.height = 1
			cyl.radial_segments = 10
			cyl.rings = 0
			mesh = cyl
		else:
			mesh = BoxMesh.new()
		mesh.material = _material(shape_key.get_slice("/",0))
		mm.mesh = mesh
		mm.instance_count = _batches[key].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i,_batches[key][i])
		var m := MultiMeshInstance3D.new()
		m.multimesh = mm
		if stage <= 3:
			m.visibility_range_end = 110.
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_layout_root.add_child(m)
	_batches.clear()

func _solid(p: Vector3, size: Vector3, obstacle := true, body: StaticBody3D = null) -> void:
	var shape := CollisionShape3D.new()
	var block := BoxShape3D.new()
	block.size = size
	shape.shape = block
	shape.position = p
	(body if body else _wall).add_child(shape)
	if obstacle:
		var min_point := _node(p-size*.5-Vector3(.34,0,.34))
		var max_point := _node(p+size*.5+Vector3(.34,0,.34))
		grid.fill_solid_region(Rect2i(min_point,max_point-min_point+Vector2i.ONE))

func lamp(p: Vector3, tint: Color, energy: float, reach: float, flicker := false) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = p
	light.light_color = tint
	light.light_energy = energy
	light.light_specular = .6
	light.omni_range = reach
	light.omni_attenuation = 1.24
	light.light_cull_mask = 1
	light.distance_fade_enabled = true
	light.distance_fade_begin = 23.
	light.distance_fade_length = 7.
	_layout_root.add_child(light)
	light.set_meta("base",energy)
	light.set_meta("flicker",flicker)
	_lights.append(light)
	return light

func _sign(p: Vector3, yaw: float, caption: String, color: String, scale_px: float) -> Label3D:
	var label := Label3D.new()
	if caption=="KÖPRÜ 04":
		_bridge_signs.append(label)
	label.text = caption
	label.font = K.HEAD
	label.font_size = 80
	label.outline_size = 0
	label.modulate = Color(color)
	label.pixel_size = scale_px
	label.position = p
	label.rotation.y = yaw
	label.visibility_range_end = 29
	_layout_root.add_child(label)
	return label

static func _size(s: Vector3, yaw: float) -> Vector3:
	return Vector3(s.z,s.y,s.x) if absf(sin(yaw))>.5 else s

func _module(cell: Vector2i,row: Array) -> void:
	var p := center(cell)
	var tint: String = row[3]
	var special := cell==Vector2i(0,2) or (cell.y==-1 and cell.x==0)
	var floor_mat := "57626b" if _site.decks[cell]!=3 else "624e4c"
	_box(p-Vector3.UP*.115,Vector3(9,.23,9),floor_mat)
	_floor_at(p-Vector3.UP*.115,Vector3(9,.23,9))
	_box(p+Vector3.UP*3.76,Vector3(9,.22,9),RUBBER)
	grid.fill_solid_region(Rect2i(_node(p)-Vector2i(8,8),Vector2i(17,17)),false)
	for x in [-3.76,-2.4,2.4,3.76]:
		_box(p+Vector3(x,3.49,0),Vector3(.24,.39,9),IRON)
		_box(p+Vector3(x,.002,0),Vector3(.115,.008,8.99),RUBBER)
	for side in [-1,1]:
		for j in 4:
			_box(p+Vector3(side*1.47,3.57,-3.32+j*2.21),Vector3(.62,.24,2.13),IRON)
		_box(p+Vector3(side*.87,3.52,0),Vector3(.15,8.9,.15),GOLD if side==-1 else CREAM,PI*.5,PI*.5,true)
		for z in [-2.38,2.38]:
			_box(p+Vector3(side*1.46,3.415,z),Vector3(.25,.039,1.87),"!"+tint)
			for j in 5:
				_box(p+Vector3(side*1.46,3.39,z-.82+.41*j),Vector3(.38,.046,.041),RUBBER)
			_box(p+Vector3(side*3.69,.01,z),Vector3(.64,.015,2.36),IRON)
			for n in 14:
				_box(p+Vector3(side*3.69,.023,z-1.05+.16*n),Vector3(.54,.012,.083),RUBBER)
	lamp(p+Vector3(-.92,3.02,-1.86),Color(tint),2.38,7.7,true)
	lamp(p+Vector3(1.33,2.98,2.14),Color(tint),1.08,6.3)
	for i in 4:
		var delta: Vector2i = [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT][i]
		var yaw := -i*PI*.5
		var wall := p+Vector3(delta.x,0,delta.y)*4.5
		if connected(cell,cell+delta):
			_port(wall,yaw,rooms[cell+delta][2],tint)
		else:
			_closed(wall,yaw,(special or (i!=2 and (cell.x!=0 or i==0))) and _site.decks[cell]!=2,row[2])
	if _site.decks.get(_cell,0) == 2:
		_pool(p,Vector2(9,9))
	if (cell.x+cell.y+int(_site.decks[cell]))%2==0:
		_model("litter_%d" % _rand.randi_range(0,3),p,PI*.5*_rand.randi_range(0,3))

func _closed(w: Vector3, a: float, window: bool, text: String) -> void:
	var b := Basis(Vector3.UP,a)
	_solid(w+b*Vector3(0,1.82,-.09),_size(Vector3(9,3.66,.25),a),false)
	_box(w+b*Vector3(0,.33,-.06),Vector3(9,.66,.3),IRON,a)
	_box(w+b*Vector3(0,3.35,-.06),Vector3(9,.65,.3),IRON,a)
	for j in 6:
		var x := j*1.5-3.75
		if not window or j==0 or j==5:
			_box(w+b*Vector3(x,1.8,-.115),Vector3(1.55,2.74,.26),RUBBER,a)
			_box(w+b*Vector3(x,1.86,.015),Vector3(1.465,2.39,.16),CREAM if stage!=3 else "927c6c",a)
			_box(w+b*Vector3(x,1.03,.102),Vector3(1.465,.19,.034),GOLD,a)
			for k in 3:
				_box(w+b*Vector3(x,2.64+k*.071,.11),Vector3(.96,.042,.03),IRON,a)
			_box(w+b*Vector3(x,1.91,.12),Vector3(.06,.32,.05),IRON,a)
	for h in [.58,3.04]:
		_box(w+b*Vector3(0,h,.122),Vector3(9.01,.17,.31),RUBBER,a)
		_box(w+b*Vector3(0,h+.03,.282),Vector3(8.7,.022,.02),"!"+TINT[stage],a)
	for x in [-4.4,-3.,0.,3.,4.4]:
		_box(w+b*Vector3(x,1.8,.08),Vector3(.18,3.6,.38),IRON,a)
		for h in [.43,3.18]:
			_box(w+b*Vector3(x, h,.13),Vector3(.32,.77,.45),RUBBER,a)
	if not window:
		_box(w+b*Vector3(0,2.11,.185),Vector3(3.46,.62,.22),RUBBER,a)
		_sign(w+b*Vector3(0,2.11,.31),a,text,TINT[stage],.0056)

func _port(w: Vector3,a: float,caption: String,tint: String) -> void:
	var b := Basis(Vector3.UP,a)
	for side in [-1,1]:
		var p := w+b*Vector3(3.085*side,1.83,-.07)
		_solid(p,_size(Vector3(2.83,3.66,.32),a),false)
		_box(p,Vector3(2.83,3.66,.32),IRON,a)
		for j in 3:
			_box(p+b*Vector3((j-1)*.78,0,.206),Vector3(.75,3.09,.17),CREAM,a)
		_box(p+b*Vector3(0,-.76,.307),Vector3(2.61,.17,.05),GOLD,a)
		_box(w+b*Vector3(1.77*side,1.56,.12),Vector3(.4,3.2,.52),RUBBER,a)
		_box(w+b*Vector3(1.79*side,1.62,.393),Vector3(.072,1.77,.048),"!"+tint,a)
		_box(w+b*Vector3(1.52*side,2.71,.12),Vector3(.32,.87,.49),IRON,a,side*PI*.25)
		_box(w+b*Vector3(1.87*side,.33,.16),Vector3(.54,.66,.56),GOLD,a)
	_box(w+b*Vector3(0,3.31,0),Vector3(3.95,.77,.65),RUBBER,a)
	_box(w+b*Vector3(0,3.5,.344),Vector3(2.92,.02,.03),"!"+tint,a)
	_sign(w+b*Vector3(0,3.228,.338),a,caption,"e9ede4",.0051)
	_box(w+b*Vector3(0,.01,.12),Vector3(3.44,.018,.58),IRON,a)
	for j in 14:
		_box(w+b*Vector3(-1.55+j*.238,.024,.13),Vector3(.114,.01,.42),GOLD,a+.38)

func _corridor(p: Vector3,a: float,tint: String,length := 5.) -> void:
	var b := Basis(Vector3.UP,a)
	var ext := _node(_size(Vector3(1.,0,length*.5+.5),a))
	grid.fill_solid_region(Rect2i(_node(p)-ext,ext*2+Vector2i.ONE),false)
	_box(p-Vector3.UP*.115,Vector3(3.6,.23,length),IRON,a)
	_floor_at(p-Vector3.UP*.115,_size(Vector3(3.6,.23,length),a))
	_box(p+Vector3.UP*3.17,Vector3(3.6,.26,length),RUBBER,a)
	if _site.decks.get(_cell,0) == 2:
		var dims := _size(Vector3(3.6,0,length),a)
		_pool(p,Vector2(dims.x,dims.z))
	for s in [-1,1]:
		var q := p+b*Vector3(1.83*s,1.56,0)
		_box(q,Vector3(.32,3.2,length),IRON,a)
		_solid(q,_size(Vector3(.32,3.2,length),a),false)
		_box(p+b*Vector3(1.21*s,.008,0),Vector3(.086,.014,length),GOLD,a)
		_box(p+b*Vector3(1.5*s,.21,0),Vector3(.062,.056,length),"!"+tint,a)
		for j in 3:
			_box(p+b*Vector3(1.56*s,1.95+j*.23,0),Vector3(.14,length,.14),GOLD if j==1 else RUBBER,a+PI*.5,PI*.5,true)
		for j in 3:
			var z := (j-1)*length*.33
			_box(p+b*Vector3(1.52*s,1.5,z),Vector3(.24,3,.22),RUBBER,a)
			_box(p+b*Vector3(1.28*s,2.71,z),Vector3(.24,.89,.22),RUBBER,a,s*PI*.25)
			_box(p+b*Vector3(0,3.,z),Vector3(3.1,.23,.22),IRON,a)
	_box(p+Vector3.UP*2.85,Vector3(1.48,.06,.12),"!"+tint,a)
	if int(roundi(p.x / WIDTH) * 3 + roundi(p.z / WIDTH) * 5) % 7 == 0:
		lamp(p+Vector3.UP*2.6,Color(tint),.52,4.4,true)

func _pool(p: Vector3,s: Vector2) -> void:
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = s
	mesh.mesh = plane
	mesh.material_override = _water
	mesh.position = p+Vector3.UP*.072
	_layout_root.add_child(mesh)


func _glass_panel(p: Vector3, size: Vector3) -> void:
	var panel := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	panel.mesh = mesh
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.44, 0.68, 0.72, 0.105)
	material.metallic = 0.34
	material.roughness = 0.18
	material.emission_enabled = true
	material.emission = Color(0.24, 0.37, 0.39)
	material.emission_energy_multiplier = 0.3
	panel.material_override = material
	_window_no += 1
	panel.name = "TunnelWindow%d" % _window_no
	panel.position = p
	_layout_root.add_child(panel)


func _add_rust_planet() -> void:
	# A sawtooth ridge at the horizon, folded rock close to the windows.
	# One continuous terrain mesh keeps parallax correct as the player moves.
	var noise := FastNoiseLite.new()
	noise.seed = Layout.SEED
	noise.frequency = .031
	noise.fractal_octaves = 5
	var mesh_builder := SurfaceTool.new()
	mesh_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stride := 155
	var rows := 197
	for row in rows:
		for col in stride:
			var x := float(col-77)*2.
			var z := float(row-132)*2.
			var r := absf(x)
			var v := noise.get_noise_2d(x,z)
			var ridges := smoothstep(24.,134.,r)
			var y := -2.7 + smoothstep(5.,30.,r)*(v*4.+sin(z*.18+x*.45)*.43)
			y += ridges*(20.+v*33.+8.*sin(z*.097))
			var rock := Color("542924").lerp(Color("eea05f"),clampf(.58+v*.96-y*.015,.05,.93))
			mesh_builder.set_color(rock)
			mesh_builder.add_vertex(Vector3(x,y,z))
			if col > 0 and row > 0:
				var idx := row*stride+col
				for index in [idx-stride-1,idx-stride,idx,idx-stride-1,idx,idx-1]:
					mesh_builder.add_index(index)
	mesh_builder.generate_normals()
	var planet := MeshInstance3D.new()
	planet.name = "RustPlanet"
	planet.mesh = mesh_builder.commit()
	var terrain := ShaderMaterial.new()
	terrain.shader = Shader.new()
	terrain.shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D oxide: repeat_enable,filter_linear_mipmap;
varying vec3 ground;
varying vec3 norm;
void vertex() { ground = VERTEX; norm = NORMAL; }
void fragment() {
	float light = .39 + .94 * max(0., dot(normalize(norm),normalize(vec3(.22,.51,-.83))));
	float dust = texture(oxide,ground.xz * .022).g + texture(oxide,ground.xz * .22).b*.34;
	ALBEDO = COLOR.rgb * light * (.46+dust*.76);
}
"""
	terrain.set_shader_parameter("oxide",preload("res://assets/models/oxide.png"))
	planet.material_override = terrain
	_layout_root.add_child(planet)
	var stone := SphereMesh.new()
	stone.radial_segments = 7
	stone.rings = 3
	var dust := StandardMaterial3D.new()
	dust.albedo_color = Color("914f34")
	dust.emission_enabled = true
	dust.emission = Color("512318")
	stone.material = dust
	for i in 123:
		var side := 1. if i%2 else -1.
		var rock := MeshInstance3D.new()
		rock.mesh = stone
		rock.position = Vector3(side*_rand.randf_range(8.,33.),-2.35,_rand.randf_range(-180.,42.))
		rock.scale = Vector3(_rand.randf_range(1.,6.),_rand.randf_range(.7,3.4),_rand.randf_range(1.,5.))
		rock.rotation = Vector3(.2,_rand.randf()*PI,_rand.randf_range(-.3,.3))
		_layout_root.add_child(rock)
	for i in 7:
		var p := Vector3((-1. if i%2 else 1.)*(17.+i),-3.,-i*21.+4.)
		_box(p+Vector3.UP*5.,Vector3(.42,11.,.42),"6f4336",0,.12,true)
		_box(p+Vector3(-.56,8.69,0),Vector3(.52,.34,5.1),"ab633c",0,.12)
		_box(p+Vector3(-.63,10.55,0),Vector3(.31,.46,.31),"!ff6938",0,0,true)
	# A broken crawler lies below the second observation gallery.
	var wreck := Vector3(-13.,-1.94,-41.)
	_box(wreck,Vector3(2.5,1.6,4.15),"b87c41",.47,.25)
	_box(wreck+Vector3.UP*1.05,Vector3(2.19,.71,2.22),"34373b",.47,.25)
	for s in [-1.,1.]:
		for z in [-1.25,1.25]:
			var pos := wreck+Vector3(s*1.54,-.15,z).rotated(Vector3.UP,.47)
			_box(pos,Vector3(1.45,.78,1.45),RUBBER,.47,PI*.5,true)


func _build_hangar_arena() -> void:
	# A single walkable service floor. The shuttle and cranes hang overhead
	# so the boss never falls through a pit or intersects the fuselage.
	var p := center(Layout.ARENA)
	_hangar_shuttle_pos = p
	var floor_center := p+Vector3(0,-.16,-4.5)
	var floor_size := Vector3(26,.32,28)
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.name = "HangarArenaFloor"
	floor_mesh.mesh = BoxMesh.new()
	(floor_mesh.mesh as BoxMesh).size = floor_size
	floor_mesh.material_override = _material("465366")
	floor_mesh.position = floor_center
	_layout_root.add_child(floor_mesh)
	_floor_at(floor_center,floor_size)
	grid.fill_solid_region(Rect2i(_node(p)+Vector2i(-25,-36),Vector2i(51,55)),false)
	grid.fill_solid_region(Rect2i(_node(p)+Vector2i(-2,18),Vector2i(5,3)),false)
	_box(p+Vector3(0,14.32,-4.5),Vector3(26,.48,28),RUBBER)
	var ship := Shuttle.build()
	ship.name = "HangarShuttle"
	ship.position = p
	_layout_root.add_child(ship)
	for s in [-1.,1.]:
		var side := p+Vector3(s*13.,7.,-4.5)
		_box(side,Vector3(.25,14.,28.),IRON)
		_solid(side,Vector3(.25,14.,28.),false)
		var split := p+Vector3(s*7.4,7.,9.5)
		_box(split,Vector3(11.2,14.,.23),IRON)
		_solid(split,Vector3(11.2,14.,.23),false)
		_box(p+Vector3(s*9.75,6.23,3.96),Vector3(6.95,.64,1.42),GOLD)
		_box(p+Vector3(s*8.6,6.69,3.9),Vector3(3.2,.24,1.67),"!ffb064")
		_box(p+Vector3(s*7.4,9.82,3.93),Vector3(.58,7.4,.58),RUBBER)
		_box(p+Vector3(s*9.17,13.96,-4.5),Vector3(1.6,.44,28.),IRON)
		for j in 7:
			var z := -16.8+4.1*j
			_box(p+Vector3(s*12.56,7.,z),Vector3(.82,14.,.83),RUBBER)
			_box(p+Vector3(s*12.11,7.,z),Vector3(.09,10.,.19),"!94dfee")
			_box(p+Vector3(s*10.5,.02,z),Vector3(.14,.03,2.8),GOLD)
			_box(p+Vector3(s*6.6,13.68,z),Vector3(4.1,.11,.33),"!b3d5de")
		lamp(p+Vector3(s*5.2,10.6,4.5),Color("bcd9ee"),8.,15.,true)
		lamp(p+Vector3(s*6.,5.,-6.45),Color("ff7145"),6.,13.,true)
		# Lift rails terminate at the shuttle's rear hatch.
		_box(p+Vector3(s*1.07,6.1,7.62),Vector3(.14,.14,1.56),"!f9b05c")
		_box(p+Vector3(s*.98,3.12,7.06),Vector3(.1,5.99,.1),GOLD)
	var back := p+Vector3(0,7.,-18.5)
	_box(back,Vector3(26.,14.,.29),IRON)
	_solid(back,Vector3(26.,14.,.29),false)
	_sign(p+Vector3(0,5.6,-18.2),0,"04   /   KIYI","9bd8ee",.031)
	_box(p+Vector3(0,8.57,9.5),Vector3(3.6,11.12,.24),IRON)
	_box(p+Vector3(0,.033,7.88),Vector3(2.25,.055,2.2),"94a8b0")
	for i in 44:
		var a := TAU*i/44.
		var radial := Vector3(sin(a),0,cos(a))
		_box(p+radial*5.+Vector3.UP*.018,Vector3(.63,.034,.18),GOLD,a)
		_box(p+radial*2.77+Vector3.UP*.023,Vector3(.32,.04,.13),"!fb573b",a)
		if i%4==0:
			_box(p+radial*3.72+Vector3.UP*.022,Vector3(.26,.043,1.4),RUBBER,a)
	for s in [-1.,1.]:
		var red := lamp(p+Vector3(s*2.5,1.36,0),Color("ff3219"),2.3,6.6)
		red.light_cull_mask = 1
		_trap_lights.append(red)
	redraw_trap(false)


func redraw_trap(armed: bool) -> void:
	for light in _trap_lights:
		light.visible = armed


func _add_human_zone_lights() -> void:
	for cell: Vector2i in _human_zone_cells:
		var safe_light := lamp(center(cell) + Vector3.UP * 2.9, Color("ffe0b6"), 3.2, 13.0)
		safe_light.set_meta("safe", true)
		safe_light.visible = _human_presence
		_human_lights.append(safe_light)


func _model(kind: String,p: Vector3,a: float) -> Node3D:
	var m := (load("res://assets/models/"+kind+".glb") as PackedScene).instantiate() as Node3D
	_layout_root.add_child(m)
	m.position = p
	m.rotation.y = a
	for part: MeshInstance3D in m.find_children("*","MeshInstance3D",true,false):
		part.visibility_range_end = 33
		for i in part.mesh.get_surface_count():
			var mat := part.mesh.surface_get_material(i)
			if mat and mat.resource_name=="Hull":
				part.set_surface_override_material(i,_hull)
	return m

func _prop(data: Array, origin: Vector3, id := "") -> void:
	var kind: String = data[0]
	var p := origin+Vector3(data[1],0,data[2])
	var a := float(data[3])*PI*.5 if data.size()>3 else 0.
	var face := Vector3.BACK.rotated(Vector3.UP,a)
	var model: Node3D
	var dims := Vector3(.57,1.8,.57)
	if PROPS.has(kind):
		model = (load("res://scripts/echo_props.gd") as Script).new()
		_layout_root.add_child(model)
		model.position = p
		model.rotation.y = a
		model.call("setup",kind)
		if kind == "pod":
			for part: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
				for index in part.mesh.get_surface_count():
					if part.mesh.surface_get_material(index).resource_name == "Glass":
						_glazing.append([part,index,part.get_surface_override_material(index)])
		var size: Array = PROPS[kind]
		dims = Vector3(size[0],size[2],size[1])
		if kind in ["tank","pod","core"]:
			lamp(p+Vector3.UP*(2.24 if kind=="pod" else 1.86)+face*.79,Color("ff2824" if kind=="core" else "69ecff"),1.36 if kind!="pod" else .57,4.1)
	elif kind in ["derya","cem"]:
		var npc := preload("res://scripts/echo_cast.gd").new()
		_layout_root.add_child(npc)
		npc.position = p
		npc.rotation.y = a
		npc.setup(kind)
		model = npc
		_actors[id] = npc
		if not _human_zone_cells.has(_cell):
			npc.visible = false
		_human_lights.append(lamp(p+Vector3.UP*2.16+face*.55,Color("ffdcc0"),.82,3.7))
	elif kind=="kit":
		model = _model("cache",p,a)
		dims = Vector3(1.13,.84,1.)
		_box(p+Vector3.UP*.87,Vector3(.49,.015,.135),"!b5ff8e")
		_box(p+Vector3.UP*.87,Vector3(.135,.018,.49),"!b5ff8e")
	elif kind=="gate":
		model = _model("blast_gate",p,a)
		dims = Vector3(5.92,3.44,.49)
		for s in [-1,1]:
			_box(p+face*.45+Vector3(s*1.62,1.62,0),Vector3(.087,2.83,.045),"!76eecd")
		_box(p+face*.48+Vector3.UP*2.34,Vector3(3.02,.51,.06),RUBBER,a)
		var caption: String = {"escape":"YÜZEY HATTI","lift":"KORO   /   13","shuttle":"SARNIÇ   /   12","tunnel_exit":"HANGAR   /   04"}.get(id,"TRANSFER")
		_sign(p+face*.53+Vector3.UP*2.34,a,caption,"91f6d4",.005)
	else:
		model = _model(kind,p,a)
		if kind!="player_unit":
			var part := model.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
			dims = part.get_aabb().size
	if dims.x>0:
		_solid(p+Vector3.UP*dims.y*.5,_size(dims,a))
	if id.is_empty():
		return
	var target := p+face*dims.z*.5+Vector3.UP*minf(dims.y*.76,1.48)
	if kind in ["derya","cem","player_unit"]:
		target = p+Vector3.UP*1.49
	var led := MeshInstance3D.new()
	var beacon := TorusMesh.new()
	beacon.inner_radius = .085
	beacon.outer_radius = .109
	beacon.rings = 18
	beacon.ring_segments = 6
	led.mesh = beacon
	led.material_override = _glow
	led.position = target+face*.15-Vector3.UP*(.32 if kind=="core" else 0.)
	led.rotation = Vector3(PI*.5,a,0)
	led.visible = not kind in ["derya","cem","player_unit"]
	_layout_root.add_child(led)
	if id in preload("res://scripts/echo_story.gd").MINIGAMES:
		_box(target+face*.035,Vector3(1.04,.635,.112),IRON,a)
		_box(target+face*.096,Vector3(.956,.548,.016),"0d1915",a)
		for j in 4:
			_box(target+face*.108+Vector3.UP*(.085-j*.055),Vector3(.49-j*.079,.012,.006),"!4e9a84",a)
		led.position = target+face*.115+Vector3.UP*.16
		led.scale = Vector3.ONE*.46
	stations[id] = {"id":id,"model":model,"led":led,"pos":target,"position":p,"cell":_cell,"face":face,"base":p,"dims":dims,"collider":_wall.get_child(-1)}
	if id=="ali":
		_sign(p+face*.75+Vector3.UP*2.32,a,"06","ffce81",.005)
	if id=="band":
		for x in [-.14,.14]:
			_box(p+Vector3(x,.91,0),Vector3(.15,.09,.45),"!4799ff")


func converse(who: String) -> void:
	for id: String in _actors:
		_actors[id].talking = id==who

func aim_actors(pos: Vector3,dt: float) -> void:
	for npc: Node3D in _actors.values():
		var delta := pos-npc.position
		if delta.length_squared()<42:
			npc.rotation.y = lerp_angle(npc.rotation.y,atan2(delta.x,delta.z),minf(dt*3.1,1.))

func step(pos: Vector3) -> void:
	if stage==2:
		_ripples.pop_back()
		_ripples.push_front(Vector4(pos.x,.072,pos.z,.01))

func lights_out(hold: float) -> void:
	_dim = hold

func repeat_bridge(second: bool) -> void:
	for label in _bridge_signs:
		label.text = "SENİ GÖRDÜM" if second else "03.17"
		label.modulate = Color("ff6448")
	if not stations.has("memory"):
		return
	var unit: Node3D = stations.memory.model
	unit.rotation.y += PI
	if second:
		dismiss_human("memory")

func alarm() -> void:
	_hazard = true
	for light in _lights:
		light.light_color = Color("ff3e20")
	for label in _bridge_signs:
		label.text = "TAHLİYE"
	for i in 4:
		var mat := StandardMaterial3D.new()
		mat.emission_enabled = true
		mat.emission = Color("ff4918")
		mat.albedo_color = Color("8b311d")
		_evac.append(mat)
	# A moving strip of V-shaped floor lights points south through each door.
	for i in 36:
		for side in [-1,1]:
			var chevron := MeshInstance3D.new()
			var strip := BoxMesh.new()
			strip.size = Vector3(.57,.012,.096)
			strip.material = _evac[i%4]
			chevron.mesh = strip
			chevron.position = center(Layout.OFFSET[3])+Vector3(side*.21,.056,-10.+1.5*i)
			chevron.rotation.y = side*.69
			_layout_root.add_child(chevron)

func _process(dt: float) -> void:
	_time += dt
	_dim = maxf(0,_dim-dt)
	var dark := _dim>0. or _threat_dark
	var level := .085 if _dim>0. else .31 if dark else 1.0
	if absf(level-_lighting_scale)>.001:
		_lighting_scale = move_toward(_lighting_scale,level,dt*3.5)
		for id: String in _mats:
			if id.begins_with("!") and _mats[id]!=_glow:
				_mats[id].emission_energy_multiplier = 2.4*_lighting_scale
		env.ambient_light_energy = _amb*_lighting_scale
	for i in _evac.size():
		_evac[i].emission_energy_multiplier = 3.3 if int(_time*6.)%4==i else .34
	if _glow:
		_glow.emission_energy_multiplier = 1.6+sin(_time*3.)*.82
	for i in _lights.size():
		var light := _lights[i]
		var power := _lighting_scale
		if _hazard:
			power *= .55+.91*absf(sin(_time*3.6+i*.32))
		elif light.get_meta("flicker") and i%3==2 and sin(_time*1.3+i*51.)>.88:
			power *= .62+.24*sin(_time*28.+i)
		light.light_energy = float(light.get_meta("base"))*power
	if stage==2 and not _ripples.is_empty():
		for i in _ripples.size():
			if _ripples[i].w>0:
				_ripples[i].w += dt
		_water.set_shader_parameter("ripples",_ripples)


func cleanup() -> void:
	if DisplayServer.get_name()=="headless":
		for label in find_children("*","Label3D",true,false):
			label.free()
	queue_free()


func spawn_for(number: int) -> Vector3:
	return Layout.spawn_for(number)


func spawn_position(number: int) -> Vector3:
	return spawn_for(number)


func station_position(id: String) -> Vector3:
	return stations[id].pos if stations.has(id) else Vector3.ZERO


func safe_human_zone(pos: Vector3) -> bool:
	return not _departed and _human_zone_cells.has(at(pos))


func dismiss_human(id: String) -> void:
	if not stations.has(id) or id not in Layout.HUMANS:
		return
	_dismissed[id] = true
	stations[id].model.hide()
	stations[id].collider.disabled = true
	_human_zone_cells.erase(stations[id].cell)


func set_human_presence(active: bool, departed := false) -> void:
	if _departed == departed and _human_presence == active:
		return
	_departed = departed
	_human_presence = active
	var show_humans := active and not departed
	for id: String in Layout.HUMANS:
		if not stations.has(id) or id == "ali":
			continue
		var show := show_humans and not _dismissed.has(id)
		stations[id].model.visible = show
		stations[id].collider.disabled = not show
	for pane: Array in _glazing:
		# Privacy louvers close over the cryopods during a breach.
		var mesh: MeshInstance3D = pane[0]
		mesh.set_surface_override_material(pane[1],pane[2] if show_humans else _material(RUBBER))
	for light: OmniLight3D in _human_lights:
		light.visible = show_humans


func set_threat_dark(active: bool) -> void:
	_threat_dark = active


func hangar_shuttle_position() -> Vector3:
	return _hangar_shuttle_pos


# Only non-bridge edges can be closed. Opening the previous wall first
# restores the baseline graph, so this local check remains valid forever.
func _has_bypass(key: Vector2i) -> bool:
	var from := Vector2i(floori(key.x*.5),floori(key.y*.5))
	var to := key-from
	var seen := {from:true}
	var queue: Array[Vector2i] = [from]
	var index := 0
	while index < queue.size():
		var cur := queue[index]
		index += 1
		for d: Vector2i in DIRS4:
			var next := cur+d
			var link := Layout.edge(cur,next)
			if link == key or seen.has(next) or not _site.links.has(link):
				continue
			if next==to:
				return true
			queue.append(next)
			seen[next] = true
	return false


func shift_maze(pos: Vector3, hunter := Vector3.INF) -> bool:
	if stage==4:
		return _shift_tunnel(pos,hunter)
	if stage>3:
		return false
	var candidates: Array[Vector2i] = []
	var cells := at(pos)
	for size in [2,5,12]:
		for z in range(cells.y-size,cells.y+size+1):
			for x in range(cells.x-size,cells.x+size+1):
				var cell := Vector2i(x,z)
				if not rooms.has(cell):
					continue
				for d: Vector2i in [Vector2i.DOWN,Vector2i.RIGHT]:
					if not connected(cell,cell+d):
						continue
					var key := Layout.edge(cell,cell+d)
					var middle := center(key)*.5
					if middle.distance_squared_to(pos)<14. or middle.distance_squared_to(hunter)<14.:
						continue
					if not walkable(middle):
						continue
					candidates.append(key)
		candidates.sort_custom(func(a: Vector2i,b: Vector2i) -> bool:
			return (center(a)*.5).distance_squared_to(pos)<(center(b)*.5).distance_squared_to(pos))
		for key: Vector2i in candidates:
			if _has_bypass(key):
				var target := center(key)*.5
				var yaw := PI*.5 if key.x%2 else 0.
				_position_wall(target,yaw,3.61)
				_blocked_link = key
				_shift_round += 1
				return true
		candidates.clear()
	return false


func _setup_shift_blocker() -> void:
	_shift_anchor = center(Layout.spawn_cell(4))+Vector3.BACK*1.5
	_position_wall(_shift_anchor+Vector3.LEFT*1.85,0.,5.24,false)


func _shift_tunnel(pos: Vector3,hunter: Vector3) -> bool:
	# Alternate which side of a service bay is open. Nothing can seal the
	# tunnel: the narrowest remaining gap is wider than a sprinting player.
	var cell := at(pos).y
	for z: int in [cell,cell-1,cell+1,cell-2,cell+2]:
		if z < -10 or z > 1:
			continue
		var anchor := Vector3(0,0,z*WIDTH+1.5)
		var side := 1. if _shift_round%2==0 else -1.
		var target := anchor+Vector3.RIGHT*side*1.85
		if absf(pos.z-target.z)<1.23 or absf(hunter.z-target.z)<1.23:
			continue
		_position_wall(target,0.,5.24)
		_shift_round += 1
		return true
	return false


var _slide_tween: Tween
var _covered: Array[Vector2i] = []


func _position_wall(p: Vector3,yaw: float,width: float, animate := true) -> void:
	for c: Vector2i in _covered:
		grid.set_point_solid(c,false)
	_covered.clear()
	var size := Vector3(width,3.09,.34)
	if not _shift_root:
		_shift_root = StaticBody3D.new()
		_shift_root.name = "ShiftingBarrier"
		_layout_root.add_child(_shift_root)
		_shift_shape = CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		_shift_shape.shape = shape
		_shift_shape.position.y = size.y*.5
		_shift_root.add_child(_shift_shape)
		_shift_visual = Node3D.new()
		_shift_root.add_child(_shift_visual)
		for j in 6:
			var skin := MeshInstance3D.new()
			var panel := BoxMesh.new()
			panel.size = Vector3(width,.516,.34)
			skin.mesh = panel
			skin.position.y = .257+.515*j
			skin.material_override = _material(IRON if j%2 else RUBBER)
			_shift_visual.add_child(skin)
			var lip := MeshInstance3D.new()
			var strip := BoxMesh.new()
			strip.size = Vector3(width,.044,.37)
			lip.mesh = strip
			lip.position.y = .055+.515*j
			lip.material_override = _material("!ff5125")
			_shift_visual.add_child(lip)
	_shift_root.position = p
	_shift_root.rotation.y = yaw
	var ext := _size(size,yaw)*.5+Vector3(.31,0,.31)
	var first := _node(p-ext)
	var last := _node(p+ext)
	_shift_region = Rect2i(first,last-first+Vector2i.ONE)
	for z in range(first.y,last.y+1):
		for x in range(first.x,last.x+1):
			var c := Vector2i(x,z)
			if not grid.is_point_solid(c):
				grid.set_point_solid(c,true)
				_covered.append(c)
	if animate and is_inside_tree():
		if _slide_tween and _slide_tween.is_valid():
			_slide_tween.kill()
		_shift_visual.position.y = 3.15
		_slide_tween = create_tween()
		_slide_tween.tween_property(_shift_visual,"position:y",0.,.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _load_tunnel_stage(number: int) -> void:
	if number == 4 and stage != number:
		build(number)


func _load_hangar_stage(number: int) -> void:
	if number == 5 and stage != number:
		build(number)
