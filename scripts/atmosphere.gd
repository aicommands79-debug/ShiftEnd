extends Node3D
## Local presentation only. Actor positions are the already replicated poses.
## A scrolling pool follows the active eyes, including CCTV and spectators.

const AIR := preload("res://shaders/airborne.gdshader")
const NOISE := preload("res://assets/models/oxide.png")
const Layout := preload("res://scripts/deck_layout.gd")
const COLORS := [Color("a7c4cf"), Color("b8b4bd"), Color("a0bebb"), Color("83acbe"), Color("b5acb7"), Color("a3b7b1")]
const FILL := [0.064, 0.055, 0.059, 0.051, 0.055, 0.059]
const SIGHT := [23.0, 21.0, 20.0, 18.5, 20.0, 20.0]
const VAPOR := [0.48, 0.51, 0.82, 1.0, 0.66, 0.72]
const SAMPLE_INTERVAL := 0.10
const WAVE_COUNT := 6

class Bay:
	var mount := Node3D.new()
	var mist := MultiMeshInstance3D.new()
	var air := ShaderMaterial.new()
	var contact := StandardMaterial3D.new()
	var volume: FogVolume
	var strain: float = 0.0
	var phase: float = 0.0

var _bunker: Node3D
var _hunters: Node3D
var _env: Environment
var _water: ShaderMaterial
var _pool: Array[Bay] = []
var _waves := PackedVector4Array()
var _wave_slot: int = 0
var _last_impact: Dictionary = {}
var _anchor := Vector3i(100,100,100)
var _forward_plus: bool
var _fast: bool = false
var _next: float = 0.0
var _clock: float = 0.0

func setup(world: Node3D, hunters: Node3D) -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	_bunker = world
	_hunters = hunters
	_water = world.get("_overflow") as ShaderMaterial
	_waves.resize(WAVE_COUNT)
	_env = get_world_3d().environment
	_forward_plus = RenderingServer.get_current_rendering_method() == "forward_plus"
	if _forward_plus:
		_env.volumetric_fog_length = 21.0
		_env.volumetric_fog_density = 0.004
		_env.volumetric_fog_ambient_inject = 0.0
		_env.volumetric_fog_gi_inject = 0.0
		_env.volumetric_fog_sky_affect = 0.0
		_env.volumetric_fog_anisotropy = 0.26
		_env.volumetric_fog_temporal_reprojection_amount = 0.72
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = QuadMesh.new()
	batch.instance_count = 42
	for i: int in batch.instance_count:
		batch.set_instance_transform(i,Transform3D.IDENTITY)
	batch.custom_aabb = AABB(Vector3(-4.7,-4.9,-4.0),Vector3(9.4,6.4,8.0))
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color("444548")
	iron.metallic = .72
	iron.roughness = .46
	for i: int in 9:
		var bay := Bay.new()
		_pool.append(bay)
		add_child(bay.mount)
		bay.mount.hide()
		# Suspended cable raceway, retaining straps and a cracked insulator.
		_bar(bay.mount, Vector3.ZERO, Vector3(.115,.11,2.52), iron)
		for end: float in [-1.12,1.12]:
			_bar(bay.mount, Vector3(0,.30,end), Vector3(.146,.77,.09), iron)
		bay.contact.albedo_color = Color("683b1d")
		bay.contact.emission_enabled = true
		bay.contact.emission = Color("ff8643")
		bay.contact.emission_energy_multiplier = 0.0
		_bar(bay.mount, Vector3(0,-.023,0), Vector3(.133,.109,.42), bay.contact)
		bay.air.shader = AIR
		bay.air.set_shader_parameter(&"noise_tex",NOISE)
		bay.mist.multimesh = batch
		bay.mist.material_override = bay.air
		bay.mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bay.mount.add_child(bay.mist)
		if _forward_plus:
			bay.volume = FogVolume.new()
			bay.volume.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
			bay.volume.size = Vector3(2.3,2.6,2.5)
			bay.volume.position = Vector3.DOWN * 1.1
			bay.volume.material = FogMaterial.new()
			bay.mount.add_child(bay.volume)
	set_performance(_fast)

func _bar(parent: Node3D, p: Vector3, dimensions: Vector3, mat: Material) -> void:
	var box := BoxMesh.new()
	box.size = dimensions
	var part := MeshInstance3D.new()
	part.mesh = box
	part.material_override = mat
	part.position = p
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)

func set_performance(value: bool) -> void:
	_fast = value
	if _pool.is_empty():
		return
	_pool[0].mist.multimesh.visible_instance_count = 21 if value else -1
	if _forward_plus:
		_env.volumetric_fog_enabled = not value
		for bay in _pool:
			bay.volume.visible = not value

func _recenter(center: Vector3i) -> void:
	_anchor = center
	var decks: Dictionary = _bunker.get("deck_cells")
	var cells: Array = decks.get(center.y,[])
	for x: int in range(center.x-1,center.x+2):
		for z: int in range(center.z-1,center.z+2):
			var bay := _pool[posmod(x,3) + posmod(z,3)*3]
			bay.mount.visible = cells.has(Vector2i(x,z))
			if not bay.mount.visible:
				continue
			var p := Vector3(x*Layout.SIZE,center.y*Layout.STEP,z*Layout.SIZE)
			var zone: int = _bunker.call("_area",p)
			var phase := float(posmod(x*29+z*41+center.y*11,71))/71.0
			var steam := float(VAPOR[zone]) * lerpf(.52,1.0,phase)
			if center.y<0:
				steam = maxf(steam,.71)
			elif center.y>0:
				steam *= .78
			if _bunker._ports.has(p) or zone in [0,3] and phase>.60:
				steam *= 1.65
			var mount_position := p + Vector3(1.4 if phase < .5 else -1.4,3.36,0)
			if bay.mount.position != mount_position:
				bay.strain = 0.0
				bay.mount.position = mount_position
			bay.phase = phase
			bay.air.set_shader_parameter(&"phase",phase)
			bay.air.set_shader_parameter(&"vapor",steam)
			bay.air.set_shader_parameter(&"tint",COLORS[zone])
			if bay.volume:
				var fog := bay.volume.material as FogMaterial
				fog.albedo = COLORS[zone]
				fog.density = .21 * steam
				fog.edge_fade = 2.4

func _process(dt: float) -> void:
	if _pool.is_empty():
		return
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	_clock += dt
	var pos := camera.global_position
	var deck := clampi(roundi((pos.y-1.85)/Layout.STEP),-1,1)
	var cell := Vector3i(roundi(pos.x/Layout.SIZE),deck,roundi(pos.z/Layout.SIZE))
	if cell != _anchor:
		_recenter(cell)
		_next = 0.0
	var zone: int = clampi(int(_bunker.call("_area",pos)), 0, COLORS.size() - 1)
	var weight := 1.0-exp(-dt*3.0)
	var fill: float = FILL[zone]
	var sight: float = SIGHT[zone]
	# Lit transfer bays give way to darker stretches between junctions.
	var light_pool := 0.
	for ramp: Dictionary in _bunker.ramps:
		var nearest := Geometry3D.get_closest_point_to_segment(pos-Vector3.UP*1.6,ramp.a,ramp.b)
		light_pool = maxf(light_pool,1.-smoothstep(2.,10.,pos.distance_to(nearest)))
	for hub: Vector3 in [Vector3.ZERO,Vector3(0,0,24),Vector3(-64,-6,48),Vector3(56,-6,-32)]:
		light_pool = maxf(light_pool,1.-smoothstep(3.,12.,pos.distance_to(hub)))
	var dim := smoothstep(.45,.93,sin(pos.x*.115+pos.z*.083+deck*2.))
	fill = lerpf(fill*(1.07-.48*dim),.145,light_pool)
	sight -= 5.0*light_pool
	if bool(_bunker.get("surge")):
		_env.ambient_light_color = _env.ambient_light_color.lerp(Color("ffd9ad"), minf(1.0, dt * 8.0))
		_env.ambient_light_energy = lerpf(_env.ambient_light_energy, 0.31, minf(1.0, dt * 8.0))
		_env.fog_depth_end = lerpf(_env.fog_depth_end, 46.0, minf(1.0, dt * 6.0))
	else:
		_env.ambient_light_color = _env.ambient_light_color.lerp(COLORS[zone],weight)
		_env.ambient_light_energy = lerpf(_env.ambient_light_energy,fill + .004 * _bunker.get("power_level"),weight)
		_env.fog_depth_end = lerpf(_env.fog_depth_end,sight+deck*2.5,weight)
	if _forward_plus and not _fast:
		_env.volumetric_fog_albedo = _env.ambient_light_color
		_env.volumetric_fog_density = lerpf(_env.volumetric_fog_density,.007+.012*float(VAPOR[zone])-.003*deck+.017*light_pool,weight)
	if _clock >= _next:
		_next = _clock+SAMPLE_INTERVAL
		_sample(pos,deck)
	var live := false
	for i: int in _waves.size():
		if _waves[i].w>0.0 and _waves[i].w<1.85:
			_waves[i].w += dt
			live = true
	if live:
		_water.set_shader_parameter(&"ripples",_waves)

func _sample(pos: Vector3, deck: int) -> void:
	var nearby: Array[Vector3] = []
	var actors: Array = _hunters.get("actors")
	for actor: Node3D in actors:
		if not actor.visible or actor.global_position.distance_squared_to(pos)>20.0*20.0:
			continue
		var feet: Vector3 = actor.call("floor_position")
		if absf(feet.y-deck*Layout.STEP)>2.85:
			continue
		nearby.append(feet)
		# Overhead observers shake dust loose but do not tread in the water.
		if actor.global_position.y-feet.y>.8 or deck>0:
			continue
		if deck==0 and _bunker.call("_area",feet)!=3:
			continue
		var last: Vector3 = _last_impact.get(actor,Vector3.INF)
		if feet.distance_squared_to(last)>.82:
			_last_impact[actor] = feet
			_waves[_wave_slot] = Vector4(feet.x,feet.y,feet.z,.001)
			_wave_slot = (_wave_slot+1)%WAVE_COUNT
	for bay in _pool:
		if not bay.mount.visible:
			continue
		var nearest := 8.0
		var foot := bay.mount.global_position - Vector3.UP*3.36
		for origin: Vector3 in nearby:
			nearest = minf(nearest,foot.distance_to(origin))
		bay.strain = maxf(bay.strain-.09,1.0-smoothstep(1.0,7.5,nearest))
		var surge := sin(_clock*17.+bay.phase*84.) + sin(_clock*8.21)
		bay.contact.emission_energy_multiplier = .15*bay.strain*smoothstep(-.6,1.2,surge)
		bay.air.set_shader_parameter(&"disturbance",bay.strain)
