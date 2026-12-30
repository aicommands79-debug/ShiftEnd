extends Node3D
## A single enemy's work memory, navmesh route and presentation. Only the
## host advances routes. Remote peers interpolate the last two poses.

const Sound := preload("res://scripts/sound.gd")
enum Kind { MIMIC, STALKER, WATCHER, BREACHER, CRAWLER, BRUTE, SKITTER, MATRIARCH }
enum Mode { DORMANT, PATROL, INVESTIGATE_NOISE, STALK, CHASE, STUNNED, DEAD }

const FILES := ["mimic_warden", "blind_stalker", "ceiling_watcher", "breacher", "hull_crawler", "rust_brute", "skitter", "matriarch"]
const NAMES := ["Taklitci", "Kor Avci", "Gozetleyici", "Kirici", "Govde Surungeni", "Pas Zalimi", "Skitter", "Matriarch"]
const EYE := [1.93, 1.26, -0.44, 2.06, 0.86, 2.08, .39, 2.25]
const HIT_RADIUS := [0.68, 0.57, 0.62, 0.88, 0.46, 0.92, .44, .90]
const HEALTH := [3, 2, 2, 7, 1, 10, 1, 45]

var kind: int
var breed: int
var state: int = Mode.DORMANT
var hp: int = 1
var max_hp: int = 1
var damage_floor: int = 0
var lifetime: float = 0.0
var _core: StandardMaterial3D
var age: float = 0.0
var think_in: float = 0.0
var exposure: float = 0.0
var stun_seconds: float = 0.0
var recovery: float = 0.0
var call_cooldown: float = 0.0
var heard_at: Vector3
var heard_for: float = 0.0
var loudness: float = 0.0
var memory: float = 0.0
var destination: Vector3
var home: Vector3
var patrol: Array[Vector3] = []
var waypoint: int = 0
var route: PackedVector3Array = PackedVector3Array()
var index: int = 0
var goal: Vector3 = Vector3.INF
var repath_in: float = 0.0
var failures: int = 0
var velocity: float = 0.0
var cruise: float = 0.0
var hover: float = 0.0
var tint: Color = Color("#ffb45a")
var send_at: Dictionary[int, float] = {}
var _model: Node3D
var _animator: AnimationPlayer
var _lamp: SpotLight3D
var _visor: StandardMaterial3D
var _stride: float = 0.0
var _last_pose: int = -1
var _flash: float = 0.0
var _flashing: bool = false
var _from: Vector3
var _to: Vector3
var _from_yaw: float
var _to_yaw: float
var _blend: float = 1.0
var _interval: float = 0.0
var _drift := Vector3.ZERO
var _drift_time := 0.0
var _materials: Array[StandardMaterial3D] = []


static func finish_skin(mat: StandardMaterial3D) -> void:
	var enamel := mat.resource_name.contains("Enamel")
	var plate := mat.resource_name.contains("Metal")
	if mat.resource_name.contains("Composite") or enamel or plate:
		mat.albedo_texture = preload("res://assets/models/cuticle.png")
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3.ONE * (4.3 if enamel else 1.76)
		mat.uv1_triplanar_sharpness = 3.2
		mat.roughness = .52 if plate else (.23 if enamel else .37)
		mat.metallic_specular = .51 if enamel else .39
		# Extra triplanar lookups are reserved for organic surfaces on desktop.
		if not plate and not OS.has_feature("mobile"):
			mat.normal_enabled = true
			mat.normal_texture = preload("res://assets/models/dermis_normal.png")
			mat.normal_scale = .22 if enamel else .71
		mat.rim_enabled = true
		mat.rim = .26
		mat.rim_tint = .53

func setup(identity: int, family: int, nest: Vector3, ceiling: float) -> void:
	breed = identity
	kind = family
	hp = HEALTH[kind]
	max_hp = hp
	name = "%s_%d" % [NAMES[kind], identity]
	home = nest
	destination = home
	# Clearance under 3.14 m cable trays. Use the same height for the
	# alarm eye, hit volume, rendered body and network snapshots.
	hover = minf(3.06,ceiling-.19) if kind == Kind.WATCHER else 0.0
	global_position = nest + Vector3.UP * hover
	think_in = 0.047 * identity
	var packed: PackedScene = load("res://assets/models/%s.glb" % FILES[kind])
	_model = packed.instantiate() as Node3D
	add_child(_model)
	for child: Node in _model.find_children("*", "MeshInstance3D", true, false):
		var piece := child as MeshInstance3D
		for surface: int in piece.mesh.get_surface_count():
			var src := piece.get_active_material(surface) as StandardMaterial3D
			if src:
				var material := src.duplicate() as StandardMaterial3D
				finish_skin(material)
				if material.emission_enabled:
					material.emission_energy_multiplier = .24 if kind == Kind.WATCHER else .075
				if src.resource_name.contains("CoreChitin"):
					_core = material
				piece.set_surface_override_material(surface, material)
				_materials.append(material)
	if kind == Kind.CRAWLER:
		# Offset claws that drop slightly beneath the rigged hip baseline.
		_model.position.y = 0.28
	elif kind == Kind.MATRIARCH:
		_model.scale = Vector3.ONE * 1.31
	for child: Node in _model.find_children("*", "AnimationPlayer", true, false):
		_animator = child as AnimationPlayer
		for clip: StringName in [&"Idle", &"Walk", &"Sprint"]:
			if _animator.has_animation(clip):
				_animator.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		break
	if kind == Kind.MIMIC:
		_attach_lure()
	if kind not in [Kind.BREACHER, Kind.SKITTER, Kind.MATRIARCH]:
		transition(Mode.PATROL)
	visible = state != Mode.DORMANT and state != Mode.DEAD


func _attach_lure() -> void:
	_lamp = SpotLight3D.new()
	add_child(_lamp)
	_lamp.position = Vector3(0.0, 1.92, -0.24)
	_lamp.rotation.x = -0.11
	_lamp.spot_angle = 15.0
	_lamp.spot_range = 10.0
	_lamp.light_indirect_energy = 0.0
	_lamp.spot_attenuation = 0.76
	_lamp.light_cull_mask = 1
	_lamp.shadow_enabled = false
	for child: Node in _model.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		for i: int in mesh.mesh.get_surface_count():
			var mat: Material = mesh.get_active_material(i)
			if mat != null and mat.resource_name.contains("Visor"):
				_visor = mat.duplicate() as StandardMaterial3D
				_visor.emission_enabled = true
				mesh.set_surface_override_material(i, _visor)
				return


func eye() -> Vector3:
	return global_position + Vector3.UP * float(EYE[kind])


func floor_position() -> Vector3:
	return global_position - Vector3.UP * hover


func take_damage(amount: int) -> bool:
	if state == Mode.DEAD:
		return false
	hp = maxi(damage_floor, hp - amount)
	hit_flash()
	if hp == 0:
		transition(Mode.DEAD)
		return true
	return false


func hit_flash() -> void:
	_flash = 0.16
	_flashing = true
	if _model and kind != Kind.WATCHER:
		_model.rotation.z = 0.22


func kill_remote() -> void:
	hp = 0
	transition(Mode.DEAD)


func transition(next: int) -> void:
	if state == next:
		return
	state = next
	age = 0.0
	visible = state != Mode.DORMANT and state != Mode.DEAD
	repath_in = 0.0
	goal = Vector3.INF
	route.clear()
	index = 0
	failures = 0
	if state == Mode.STUNNED:
		velocity = 0.0
		cruise = 0.0
		exposure = 0.0
		heard_for = 0.0
		memory = 0.0
	elif state == Mode.PATROL:
		heard_for = 0.0
		memory = 0.0
		next_post()


func next_post() -> void:
	if patrol.is_empty():
		destination = home
		return
	waypoint = (waypoint + 1) % patrol.size()
	if patrol[waypoint].distance_squared_to(floor_position()) < 4.0:
		waypoint = (waypoint + 1) % patrol.size()
	destination = patrol[waypoint]
	failures = 0


func hear(at: Vector3, radius: float) -> void:
	if state == Mode.DORMANT or state == Mode.STUNNED or state == Mode.DEAD:
		return
	var adjusted: float = radius if kind == Kind.STALKER else radius * 0.71
	var dist: float = floor_position().distance_to(at)
	if dist > adjusted or (kind != Kind.STALKER and radius < 12.0):
		return
	# Preserve the leading edge of a loud event over quieter simultaneous steps.
	if heard_for > 6.5 and radius < loudness * 0.6:
		return
	heard_at = at
	heard_for = 7.0 if radius >= 16.0 else 2.8
	loudness = radius


func advance(delta: float) -> void:
	age += delta
	think_in -= delta
	repath_in -= delta
	call_cooldown -= delta
	recovery -= delta
	memory -= delta
	heard_for -= delta


func plan(nav_map: RID) -> void:
	if repath_in > 0.0 or cruise <= 0.0:
		return
	var chasing: bool = state == Mode.CHASE
	repath_in = 0.23 if chasing else 0.47
	if index < route.size() and destination.distance_squared_to(goal) < (0.36 if chasing else 2.25):
		return
	goal = destination
	var start: Vector3 = floor_position()
	if start.distance_squared_to(goal) < 0.12:
		route.clear()
		return
	route = NavigationServer3D.map_get_path(nav_map, start, goal, true)
	index = 0
	if route.size() < 2 or route[route.size() - 1].distance_squared_to(start) < 0.04:
		failures += 1
	else:
		failures = 0


func travel(delta: float) -> void:
	var feet: Vector3 = floor_position()
	while index < route.size() and feet.distance_squared_to(route[index]) < 0.036:
		index += 1
	var wanted: float = cruise if index < route.size() else 0.0
	velocity = move_toward(velocity, wanted, delta * (25.0 if state == Mode.CHASE else 8.5))
	if index < route.size() and velocity > 0.0:
		var heading: Vector3 = route[index] - feet
		global_position = feet.move_toward(route[index], delta * velocity) + Vector3.UP * hover
		_face(heading, delta)
	elif state == Mode.STALK or state == Mode.CHASE:
		_face(destination - feet, delta)
	elif state == Mode.INVESTIGATE_NOISE:
		rotation.y += delta * 1.45


func _face(heading: Vector3, delta: float) -> void:
	if heading.length_squared() > 0.003:
		rotation.y = lerp_angle(rotation.y, atan2(-heading.x, -heading.z), minf(delta * 9.0, 1.0))


func receive(sequence: int, pos: Vector3, yaw: float, mode: int, speed: float, color: Color, period: float) -> void:
	if sequence <= _last_pose:
		return
	_drift = Vector3.ZERO
	_drift_time = 0.0
	if _last_pose >= 0 and mode == state and speed > 0.0 and period <= .2 and pos.distance_to(_to) < 2.0:
		_drift = ((pos - _to) / maxf(period, .05 * (sequence - _last_pose))).limit_length(speed)
	if _last_pose == -1 or global_position.distance_squared_to(pos) > 35.0:
		global_position = pos
		rotation.y = yaw
	_from = global_position
	_from_yaw = rotation.y
	_to = pos
	_to_yaw = yaw
	_interval = period
	_blend = 0.0
	_last_pose = sequence
	if mode != state:
		state = mode
		age = 0.0
		visible = mode != Mode.DORMANT and mode != Mode.DEAD
	velocity = speed
	tint = color


func interpolate(delta: float) -> void:
	age += delta
	if _blend < 1.0:
		_blend = minf(1.0, _blend + delta / _interval)
		global_position = _from.lerp(_to, _blend)
		rotation.y = lerp_angle(_from_yaw, _to_yaw, _blend)
	elif _drift_time < .09:
		_drift_time = minf(.09, _drift_time + delta)
		global_position = _to + _drift * _drift_time


func present(delta: float, clock: float) -> void:
	if state == Mode.DORMANT or state == Mode.DEAD:
		visible = false
		return
	visible = true
	if kind == Kind.MIMIC:
		# A broken ballast blinks off twice, then the decoy goes dark on attack.
		var phase: float = fposmod(clock, 3.97)
		var on: bool = state != Mode.CHASE and state != Mode.STUNNED
		on = on and phase > 0.076 and (phase < 0.157 or phase > 0.218)
		_lamp.light_color = tint
		_lamp.light_energy = 1.1 if on else 0.0
		if _visor:
			_visor.albedo_color = tint.darkened(0.42)
			_visor.emission = tint if state != Mode.CHASE else Color("ff310d")
			_visor.emission_energy_multiplier = 0.12 if on else 0.025
	if kind == Kind.WATCHER:
		_model.position.y = sin(clock * 4.2) * 0.053
		_model.rotation.z = cos(clock * 2.3) * 0.057
	else:
		var stagger: float = 0.19 * sin(17.0 * age) * exp(-2.2 * age) if state == Mode.STUNNED else 0.0
		_model.rotation.z = lerpf(_model.rotation.z, stagger, minf(delta * 12.0, 1.0))
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta)
		var energy := (_flash / 0.16) * 1.15
		for mat: StandardMaterial3D in _materials:
			mat.emission_enabled = true
			mat.emission = Color("ff783b")
			mat.emission_energy_multiplier = maxf(energy, 0.045 if mat.resource_name.contains("Core") or mat.resource_name.contains("Visor") else 0.0)
	elif _flashing:
		_flashing = false
		for mat: StandardMaterial3D in _materials:
			if mat.resource_name.contains("Core") or mat.resource_name.contains("Visor"):
				mat.emission_energy_multiplier = .24 if kind == Kind.WATCHER else .075
			else:
				mat.emission_energy_multiplier = 0.0
				mat.emission_enabled = false
	if _core and _flash <= 0.0:
		var color := Color("5bf9d0")
		if state == Mode.STUNNED:
			color = Color("8aeaff")
		elif kind == Kind.MATRIARCH:
			color = Color("ff400a") if state == Mode.CHASE else Color("ffbc49")
		_core.emission_enabled = true
		_core.emission = color
		_core.albedo_color = color
		_core.emission_energy_multiplier = .88 + .32 * sin(clock * (15.0 if state == Mode.CHASE else 5.0))
	if kind in [Kind.BREACHER, Kind.BRUTE, Kind.MATRIARCH] and velocity > 0.2:
		_stride += delta * velocity
		if _stride >= (1.86 if kind == Kind.BREACHER else 2.28):
			_stride = 0.0
			Sound.at(self, global_position + Vector3.UP * 0.3, "breacher_step", -2.0 if kind == Kind.BREACHER else -6.0, 31.0)
	if _animator:
		var clip: StringName = &"Sprint" if velocity > 3.8 else (&"Walk" if velocity > 0.2 else &"Idle")
		if _animator.current_animation != clip and _animator.has_animation(clip):
			_animator.play(clip, 0.16)
		# Avoid synchronised breathing and jaw snaps among broodmates.
		var idle_rate := .88 + .24 * fposmod(float(breed) * .618, 1.0)
		_animator.speed_scale = clampf(velocity / (5.5 if clip == &"Sprint" else 2.1), 0.62, 1.65) if velocity > 0.2 else idle_rate
