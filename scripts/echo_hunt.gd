extends Node3D
## The Listener follows noise, the Suret stops when watched, and the Koro commits to the escape route.
## The Bükücü is a warping Suret and the hangar boss an enlarged Choir copy that only
## takes damage once its trap has been armed.
const Cast := preload("res://scripts/echo_cast.gd")
const World := preload("res://scripts/echo_world.gd")

signal strike(amount: float)
signal sound(id: String, pos: Vector3)
signal warp_requested(pos: Vector3)

var actor: Node3D
var kind := ""
var warning := ""
var danger := 0.0
var stun := 0.0
var frozen := false
var lured := 0.0
var health := 100.0
var max_health := 100.0
var boss_trapped := false

var _sniff := 0.0
var _time := 0.0
var _repath := 0.0
var _path := PackedVector3Array()
var _target := Vector3.ZERO
var _grace := 0.0
var _voice := 0.0
var _patrol := 0
var _world: World
var _near := false
var _warp_timer := 0.0
var _warp_cooldown := 0.0
var _is_boss := false
var _hit_area: Area3D
var dead := false
var _patrol_cache: Array[Vector3] = []
var _patrol_left := 0
var _patrol_cursor := 0
var _patrol_path := PackedVector3Array()
var _patrol_retry := false
var _lure_active := false
var _lure_spot := Vector3.ZERO
var _lure_elapsed := 0.0
var _lure_reached := false
var _lure_fallback := false

func setup(world: World, species: String, spawn: Vector3, delay: float) -> void:
	_world = world
	kind = species
	position = spawn
	_grace = delay
	_target = spawn
	_is_boss = kind == "hangar_boss"
	# Cast.setup only accepts the five campaign kinds: the boss rides the Choir
	# rig at an enlarged scale and the Bükücü the Double rig, so no missing
	# models are ever requested.
	var rig := "koro" if _is_boss else "suret" if kind == "bukucu" else kind
	if not rig in Cast.KINDS:
		push_error("Unknown Echo hunt species: " + kind)
		return
	var cast := Cast.new()
	add_child(cast)
	cast.setup(rig)
	actor = cast
	if _is_boss:
		actor.scale = Vector3.ONE * 1.85
		health = BOSS_HP
		max_health = health
	_create_hit_area()
	if not _is_boss:
		var glint := OmniLight3D.new()
		glint.position = Vector3(0, 1.76, 0.48)
		glint.light_color = Color("b2dfed") if rig == "suret" else Color("f57462")
		glint.light_energy = 0.67
		glint.omni_range = 2.76
		add_child(glint)
	sound.emit(kind, position)

func _create_hit_area() -> void:
	_hit_area = Area3D.new()
	_hit_area.name = "HitArea"
	_hit_area.collision_layer = 2
	_hit_area.collision_mask = 0
	_hit_area.monitoring = false
	_hit_area.monitorable = true
	add_child(_hit_area)
	var shape_node := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.72 if _is_boss else 0.48
	capsule.height = 2.6 if _is_boss else 1.9
	shape_node.shape = capsule
	shape_node.position.y = capsule.height * 0.5
	_hit_area.add_child(shape_node)

func heard(pos: Vector3, decoy := false) -> void:
	if kind != "dinleyici" or (lured > 0.0 and not decoy):
		return
	_target = pos
	_sniff = 6.0
	_repath = 0.0
	if decoy:
		lured = 4.75
		sound.emit(kind, position)

func authorize_lure() -> void:
	pass # Kept for integration compatibility: heard() accepts lures directly.

func lure_to(spot: Vector3) -> void:
	if not _is_boss or health <= 0.0 or boss_trapped:
		return
	_lure_active = true
	_lure_fallback = false
	_lure_spot = spot
	_lure_elapsed = 0.0
	_lure_reached = position.distance_to(spot) <= 1.4
	_target = spot
	_path.clear()
	_repath = 0.0

func at_lure() -> bool:
	return _is_boss and _lure_active and not _lure_fallback and (_lure_reached or position.distance_to(_lure_spot) <= 1.4)

func _boss_fallback() -> void:
	# The lure only releases the boss when routing fails or its ten-second
	# window expires; otherwise it stays on script until trapped.
	_lure_active = false
	_lure_fallback = true
	_lure_reached = false
	_path.clear()
	_repath = 0.0

func _lure_route_valid(path: PackedVector3Array) -> bool:
	return path.size() > 1 and path[-1].distance_to(_lure_spot) < 3.0

func _patrol_point() -> Vector3:
	# Keep a distance-sorted room list; validate at most two candidates per
	# choice and reuse the winning path instead of routing every room.
	_patrol_path.clear()
	_patrol_retry = false
	if _patrol_cache.is_empty() or _patrol_left <= 0:
		_patrol_cache = _reachable_rooms()
		_patrol_cursor = 0
		_patrol_left = maxi(4, _patrol_cache.size())
	if _patrol_cache.is_empty():
		return _target
	_patrol_left -= 1
	var count := _patrol_cache.size()
	var attempts := 0
	var checked := 0
	var best_partial := PackedVector3Array()
	var fallback_spot := _patrol_cache[_patrol_cursor % count]
	while attempts < 2 and checked < count:
		var index := _patrol_cursor % count
		_patrol_cursor = (index + 1) % count
		_patrol = index
		checked += 1
		var spot: Vector3 = _patrol_cache[_patrol]
		fallback_spot = spot
		if spot.distance_to(position) < 0.8 or _is_safe(spot):
			continue
		if not is_instance_valid(_world):
			continue
		attempts += 1
		var path := _world.route(position, spot)
		if path.size() > 1 and path[-1].distance_to(spot) < 3.0:
			_patrol_path = path.duplicate()
			return spot
		if path.size() > best_partial.size():
			best_partial = path.duplicate()
	if best_partial.size() > 1:
		_patrol_path = best_partial
		return best_partial[best_partial.size() - 1]
	# Nothing reachable in this pair: advance the cursor and retry next tick so
	# a dead end cannot pin the Listener to one room.
	_patrol_retry = true
	return fallback_spot

func _reachable_rooms() -> Array[Vector3]:
	var points: Array[Vector3] = []
	if not is_instance_valid(_world) or not _world.get("rooms") is Dictionary:
		return points
	var rooms: Dictionary = _world.rooms
	for cell: Vector2i in rooms:
		var spot := World.center(cell)
		if spot.distance_to(position) < 3.0 or _is_safe(spot):
			continue
		points.append(spot)
	points.sort_custom(func(a: Vector3, b: Vector3) -> bool:
		return a.distance_squared_to(position) < b.distance_squared_to(position))
	return points

func tick(dt: float, player: Vector3, visible_to_player: bool, clear: bool) -> void:
	if health <= 0.0:
		return
	var to_player := player - position
	var dist := to_player.length()
	var player_safe := _is_safe(player)
	_time += dt
	_grace = maxf(0.0, _grace - dt)
	stun = maxf(0.0, stun - dt)
	lured = maxf(0.0, lured - dt)
	_sniff = maxf(0.0, _sniff - dt)
	_voice -= dt
	_repath -= dt
	var speed := 0.0
	var luring := false
	var warped := false
	warning = ""
	frozen = kind == "suret" and visible_to_player
	danger = clampf((20.0 - dist) / 18.0, 0.0, 1.0)
	if not clear and kind != "koro":
		danger *= 0.65
	if dist < 9.0 and not _near:
		_near = true
		sound.emit(kind, position)
	elif dist > 12.0:
		_near = false
	if _voice <= 0.0 and dist < 14. and not player_safe and not frozen:
		_voice = randf_range(8.0, 14.0)
		sound.emit(kind, position)
	match kind:
		"dinleyici":
			if dist < 2.3 and clear and lured <= 0.0 and not player_safe:
				heard(player)
			if _sniff <= 0.0:
				if _patrol_retry or position.distance_to(_target) < 0.8 or _time > 8.0:
					_patrol_retry = false
					_target = _patrol_point()
					_time = 0.0
					if not _patrol_path.is_empty():
						_path = _patrol_path.duplicate()
						_patrol_path.clear()
						if _path.size() > 1:
							_path.remove_at(0)
						else:
							_path.clear()
						_repath = 0.36
					elif _patrol_retry:
						_path.clear()
						_repath = maxf(_repath, 0.36)
				speed = 1.31
			else:
				speed = 4.35 if lured <= 0.0 else 5.2
			if dist < 14.0 or _sniff > 0.0:
				warning = "DİNLEYİCİ    /    " + ("Yemin peşinde" if lured > 0.0 else "Seni duydu" if _sniff > 0.0 else "Çömel, ses çıkarma")
		"suret":
			_target = player
			speed = 2.42 if _world.stage == 2 else 2.95
			if dist > 17.0:
				speed = 3.77
			if dist < 16.0:
				warning = "SURET    /    " + ("Bakışını koru" if frozen else "Ona bak")
		"koro":
			_target = player
			speed = 4.18
			danger = maxf(0.51, danger)
			warning = "KORO    /    Kırmızı ışıklardan güneye koş"
		"bukucu":
			_target = player
			speed = 2.9 if dist > 8.0 else 1.8
			if dist < 18.0:
				warning = "BÜKÜCÜ    /    Duvarların içinden yaklaşır"
			_warp_cooldown = maxf(0.0, _warp_cooldown - dt)
			if not player_safe and dist < 25.0:
				_warp_timer += dt
				if _warp_timer >= 5.0 and _warp_cooldown <= 0.0:
					warp_requested.emit(position)
					_path.clear()
					_repath = 0.0
					_warp_timer = 0.0
					_warp_cooldown = 13.0
					warped = true
			else:
				_warp_timer = 0.0
		"hangar_boss":
			if boss_trapped:
				_target = _lure_spot if _lure_active else player
				speed = 0.0
				frozen = true
				warning = "ANAÇ    /    ÇEKİRDEK AÇIK"
			else:
				if _lure_active and not _lure_reached:
					_lure_elapsed += dt
					if _lure_elapsed >= 10.0:
						_boss_fallback()
				if _lure_active and not _lure_reached:
					luring = true
					_target = _lure_spot
					speed = _boss_phase_speed()
					warning = "ANAÇ    /    YEME GİDİYOR"
				elif _lure_active and _lure_reached:
					_target = _lure_spot
					speed = 0.0
					warning = "ANAÇ    /    YEMDE BEKLİYOR"
				else:
					_target = player
					if player_safe:
						speed = 0.0
						warning = "ANAÇ    /    SIĞINAKTA GÜVENLİ"
					else:
						speed = _boss_phase_speed()
						warning = _boss_phase_warning(dist)
	if stun > 0.0 or frozen or _grace > 0.0 or (player_safe and not luring):
		speed = 0.0
		if stun > 0.0:
			warning = "SERSEMLEDİ    /    %.1f s" % stun
	if _is_boss and luring and _repath <= 0.0:
		_repath = 0.36
		var lure_path := PackedVector3Array()
		if is_instance_valid(_world):
			lure_path = _world.route(position, _lure_spot)
		if _lure_route_valid(lure_path):
			_path = lure_path
			if _path.size() > 1:
				_path.remove_at(0)
			else:
				_path.clear()
			if not _path.is_empty() and _path[_path.size() - 1].distance_to(_lure_spot) > 0.01:
				_path.append(_lure_spot)
		else:
			luring = false
			_boss_fallback()
			if player_safe:
				speed = 0.0
				warning = "ANAÇ    /    SIĞINAKTA GÜVENLİ"
			elif stun > 0.0 or frozen or _grace > 0.0:
				speed = 0.0
			else:
				speed = _boss_phase_speed()
				warning = _boss_phase_warning(dist)
	if not warped and speed > 0.0 and _repath <= 0.0:
		_repath = 0.36 if kind != "bukucu" else 0.28
		_path = _world.route(position, _target)
		if _path.size() > 1:
			_path.remove_at(0)
		elif _path.size() == 1:
			_path.clear()
		if player_safe:
			while not _path.is_empty() and _is_safe(_path[-1]):
				_path.remove_at(_path.size() - 1)
	if speed > 0.0 and _path.is_empty():
		speed = 0.0
	if luring and position.distance_to(_lure_spot) <= 1.4:
		_lure_reached = true
		luring = false
		_path.clear()
		speed = 0.0
	var start := position
	if speed > 0.0:
		var left := speed * dt
		while not _path.is_empty() and left > 0.0:
			var next_position := position.move_toward(_path[0], left)
			if luring and next_position.distance_to(_lure_spot) <= 1.4:
				position = next_position
				_lure_reached = true
				luring = false
				_path.clear()
				break
			if not luring and _is_safe(next_position):
				_path.clear()
				break
			left -= position.distance_to(next_position)
			position = next_position
			if position.distance_squared_to(_path[0]) < 0.001:
				_path.remove_at(0)
			else:
				break
	if actor != null:
		actor.set("moving", start.distance_squared_to(position) > 0.000001)
	var look := to_player if dist < 4.0 and lured <= 0.0 else position - start
	if look.length_squared() > 0.000001:
		rotation.y = lerp_angle(rotation.y, atan2(look.x, look.z), minf(1.0, dt * 10.0))
	var can_strike := false
	if clear and not player_safe and _grace <= 0.0 and stun <= 0.0 and not frozen:
		if _is_boss:
			can_strike = dist <= 1.4 and _boss_has_line_of_sight(player, dist)
		else:
			can_strike = dist < 1.39
	if can_strike:
		_grace = 2.2 if _is_boss else 3.65
		if _is_boss:
			strike.emit(55.0 if health / max_health < 0.32 else 35.0 if health / max_health < 0.66 else 22.0)
		else:
			stun = 2.5
			strike.emit(100.0 if kind == "koro" else 40.0)

func _boss_phase_speed() -> float:
	var fraction := health / max_health
	return 2.6 if fraction > 0.66 else 3.6 if fraction > 0.32 else 4.8

func _boss_phase_warning(dist: float) -> String:
	if dist >= 18.0:
		return ""
	var fraction := health / max_health
	return "ANAÇ    /    FAZ %d" % (1 if fraction > 0.66 else 2 if fraction > 0.32 else 3)

func _boss_has_line_of_sight(player: Vector3, dist: float) -> bool:
	if dist <= 0.05:
		return true
	if is_instance_valid(_world):
		for method_name: String in ["has_line_of_sight", "line_of_sight", "has_los", "los_clear"]:
			if _world.has_method(method_name):
				return bool(_world.call(method_name, position, player))
		for method_name: String in ["wall_between", "has_wall_between"]:
			if _world.has_method(method_name):
				return not bool(_world.call(method_name, position, player))
	var physical := _physics_wall_between(player)
	if physical >= 0:
		return physical == 0
	if not is_instance_valid(_world):
		return true
	var probe := _world.route(position, player)
	if probe.size() < 2:
		# Distinguish a blocked route from a world stub with no routing at all.
		return _world.route(position, position).is_empty()
	var route_length := 0.0
	var previous := position
	for point: Vector3 in probe:
		route_length += previous.distance_to(point)
		previous = point
	return route_length <= dist + maxf(0.35, dist * 0.25)

func _physics_wall_between(player: Vector3) -> int:
	# 1 = solid wall hit, 0 = clear, -1 = physics is unavailable right now.
	if not is_inside_tree() or not Engine.is_in_physics_frame():
		return -1
	var space_world := get_world_3d()
	if space_world == null:
		return -1
	var space := space_world.direct_space_state
	if space == null:
		return -1
	var query := PhysicsRayQueryParameters3D.create(position + Vector3.UP * 0.9, player + Vector3.UP * 0.9)
	var excluded: Array[RID] = []
	if _hit_area != null:
		excluded.append(_hit_area.get_rid())
	query.exclude = excluded
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return 0
	var collider := hit.get("collider") as Node3D
	if collider == null:
		return 0
	if collider is CharacterBody3D or collider is RigidBody3D or collider is Area3D:
		return 0
	if collider.is_in_group("player"):
		return 0
	return 1

func _is_safe(pos: Vector3) -> bool:
	if is_instance_valid(_world) and _world.has_method("safe_human_zone"):
		return bool(_world.call("safe_human_zone", pos))
	return false

func flash_stun(duration: float) -> void:
	if health > 0.0 and not boss_trapped:
		stun = maxf(stun, duration)

func warp_to(pos: Vector3) -> void:
	# The integration worker answers warp_requested with world.shift_maze, then
	# drops the creature on the far side of the new geometry.
	position = pos
	_path.clear()
	_repath = 0.0
	_warp_timer = 0.0

const BOSS_HP := 300.0

static func hit_damage(amount: float, weapon: String) -> float:
	var factor := 1.15 if weapon == "rivet" else (.8 if weapon == "melee" else 1.)
	return maxf(0.,amount)*factor

func take_hit(amount: float, weapon := "rivet") -> bool:
	if amount <= 0.0 or dead:
		return dead
	if _is_boss and not boss_trapped:
		return false # The warden shrugs everything off until its trap is armed.
	var damage := hit_damage(amount,weapon)
	if weapon == "arc":
		stun = maxf(stun, 1.6)
	health = maxf(0.0, health - damage)
	if health <= 0.0:
		dead = true
		frozen = true
		warning = ""
		danger = 0.0
		visible = false
		if _hit_area != null:
			_hit_area.collision_layer = 0
		sound.emit(kind, position)
		return true
	return false

func enable_boss_trap(enable: bool = true) -> void:
	if not _is_boss or health <= 0.0:
		return
	boss_trapped = enable
	if enable:
		frozen = true
		_path.clear()
		warning = "ANAÇ    /    ÇEKİRDEK AÇIK"
