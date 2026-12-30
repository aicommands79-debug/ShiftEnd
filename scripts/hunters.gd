extends Node3D
## Host-only sensory decisions and navigation. Presentation and local audio
## run on every machine. Pulses from gameplay are expressed in audible metres.

signal caught(pid: int)
signal alert(message: String)
signal killed(breed: int, kind: int)

const Actor := preload("res://scripts/ai/hunter.gd")
const Operator := preload("res://scripts/operator.gd")
const Sound := preload("res://scripts/sound.gd")
const Kind := Actor.Kind
const Mode := Actor.Mode
const SAFE_START := 14.0
const CHASE_SOUND := ["mimic_lunge", "stalker_shriek", "watcher_ping", "breacher_roar", "crawler_screech", "brute_bellow"]
const BREEDS := [Kind.MIMIC, Kind.STALKER, Kind.WATCHER, Kind.BREACHER, Kind.CRAWLER, Kind.CRAWLER, Kind.BRUTE,
	Kind.MIMIC, Kind.STALKER, Kind.WATCHER, Kind.STALKER]

var power: int = 0
var patrol_only: bool = false
var ticks: int = 0
var received: int = 0
var actors: Array[Actor] = []
var _world: Node3D
var _squad: Node3D
var _nav: RID
var _navigation_ready: bool = false
var _clock: float = 0.0
var _next_send: float = 0.0
var _sequence: int = 0
var _is_host: bool = false


class Senses:
	var target: Operator
	var distance: float = INF
	var beam_count: int = 0
	var copy_color: Color = Color("ffb45a")
	var survivors: int = 0


func setup(world: Node3D, squad: Node3D) -> void:
	_world = world
	_squad = squad
	_is_host = multiplayer.is_server()
	_nav = get_world_3d().navigation_map
	var nests: Array[Vector3] = world.get("nests")
	var posts: Array[Vector3] = world.get("patrol_points")
	var ceiling: float = world.get("ceiling_height")
	for i: int in nests.size():
		var actor := Actor.new()
		add_child(actor)
		actors.append(actor)
		var family: int = BREEDS[i] if i < BREEDS.size() else Kind.MIMIC
		actor.setup(i, family, nests[i], ceiling)
		if _is_host:
			_set_patrol(actor, posts)


func _sector(point: Vector3) -> String:
	return _world.call("sector", point)


func _set_patrol(actor: Actor, posts: Array[Vector3]) -> void:
	# The two territorial hunters usually stay in their own wing. Noise can
	# draw them anywhere. Breacher crosses the long central arteries.
	var sector: String = _sector(actor.home)
	for p: Vector3 in posts:
		if actor.kind == Kind.BREACHER:
			if minf(absf(p.x), absf(p.z)) <= 12.0:
				actor.patrol.append(p)
		elif _sector(p) == sector:
			actor.patrol.append(p)
	actor.patrol.append(actor.home)
	actor.waypoint = actor.patrol.size() - 1
	actor.next_post()


func noise(p: Vector3, radius: float) -> void:
	if _is_host:
		for actor: Actor in actors:
			actor.hear(p, radius)


# Sample replicated enemy poses locally. Ignore other decks and solid walls.
func rear_distance(player: Operator) -> float:
	var forward := Vector3.FORWARD.rotated(Vector3.UP,player.rotation.y)
	var best := INF
	for actor: Actor in actors:
		if actor.state in [Mode.DEAD,Mode.DORMANT,Mode.STUNNED]:
			continue
		if patrol_only and actor.kind < Kind.SKITTER:
			continue
		var delta := actor.eye() - player.eye_pos()
		if absf(delta.y)>3.6 or forward.dot(delta)>=0:
			continue
		var distance := delta.length()
		if distance < minf(15.,best) and _clear(actor.eye(),player.eye_pos()):
			best = distance
	return best

func danger(p: Vector3) -> float:
	var risk: float = 0.0
	for actor: Actor in actors:
		if actor.state == Mode.DORMANT or actor.state == Mode.STUNNED or actor.state == Mode.DEAD:
			continue
		var reach: float = 17.0 if actor.state == Mode.CHASE else 10.5
		var strength: float = 0.45 if actor.kind == Kind.WATCHER else (1.25 if actor.kind == Kind.BRUTE else 1.0)
		if actor.kind == Kind.CRAWLER:
			reach = 13.0
		risk = maxf(risk, strength * (1.0 - smoothstep(1.1, reach, p.distance_to(actor.eye()))))
	return risk


func _physics_process(delta: float) -> void:
	if _squad == null or not _is_host:
		return
	if not _navigation_ready:
		if NavigationServer3D.map_get_iteration_id(_nav) < 1:
			return
		_navigation_ready = NavigationServer3D.map_get_closest_point_owner(_nav, actors[0].home).is_valid()
		if not _navigation_ready:
			return
	_clock += delta
	for actor: Actor in actors:
		# The brood director runs its own pursuit and defence phases.
		if actor.kind >= Kind.SKITTER:
			continue
		actor.advance(delta)
		if actor.state == Mode.DEAD:
			continue
		if actor.state == Mode.DORMANT:
			if actor.kind == Kind.BREACHER and power >= 3:
				_wake(actor)
			continue
		if actor.think_in <= 0.0:
			_decide(actor)
			if is_queued_for_deletion() or not is_inside_tree():
				return
		if actor.state != Mode.STUNNED:
			actor.travel(delta)
	if _clock >= _next_send and multiplayer.get_peers().size() > 0:
		_next_send = _clock + 0.04
		_send_snapshots()


func _process(delta: float) -> void:
	if _squad == null:
		return
	if not _is_host:
		_clock += delta
	for actor: Actor in actors:
		if not _is_host:
			actor.interpolate(delta)
		actor.present(delta, _clock)


func _clear(a: Vector3, b: Vector3) -> bool:
	var sight := PhysicsRayQueryParameters3D.create(a, b, 1)
	return get_world_3d().direct_space_state.intersect_ray(sight).is_empty()


func _sense(actor: Actor) -> Senses:
	var senses := Senses.new()
	var other: Operator
	for unit: Node in _squad.get_children():
		var player := unit as Operator
		if player == null or player.hp_state != 0 or player.shelter>=0 or player.doomed>0:
			continue
		senses.survivors += 1
		var distance: float = actor.floor_position().distance_to(player.global_position)
		var lit: bool = player.lit
		var crouch: bool = player.crouching
		if actor.kind == Kind.STALKER:
			# No visual information reaches the blind hunter. Floor vibrations,
			# clothing, and the lamp ballast only carry a short distance.
			if crouch and not lit:
				continue
			var moving: bool = player.moving
			var sprint: bool = player.sprinting
			var audible: float = 2.35 if lit else 1.7
			if moving:
				audible = 24.0 if sprint else (2.7 if crouch else 6.0)
			if distance > audible:
				continue
		elif distance > 29.0:
			continue
		else:
			var eye: Vector3 = player.eye_pos()
			var ray: Vector3 = (actor.eye() - eye).normalized()
			var beam: Vector3 = player.beam_dir()
			var exposed: bool = lit and distance < 23.0 and beam.dot(ray) > 0.958
			var facing: bool = actor.global_basis.z.dot(ray) > 0.06
			var range_limit: float = 28.0 if lit else (7.0 if crouch else 14.0)
			if not exposed and (distance > range_limit or (not facing and distance > 4.1)):
				continue
			if not _clear(actor.eye(), eye):
				continue
			if exposed:
				senses.beam_count += 1
		if distance < senses.distance:
			other = senses.target
			senses.target = player
			senses.distance = distance
		else:
			other = player
	if actor.kind == Kind.MIMIC and senses.target:
		if not other:
			# Imitate someone the target expects to meet around the corner.
			for unit: Node in _squad.get_children():
				var teammate := unit as Operator
				if teammate and teammate != senses.target and teammate.hp_state == 0 and teammate.shelter<0:
					other = teammate
					break
		senses.copy_color = other.tint if other else senses.target.tint
	return senses


func _decide(actor: Actor) -> void:
	ticks += 1
	actor.think_in = 0.15
	if actor.state == Mode.STUNNED:
		if actor.age < actor.stun_seconds:
			return
		actor.transition(Mode.PATROL)
	if patrol_only and actor.state not in [Mode.DORMANT,Mode.PATROL]:
		actor.transition(Mode.PATROL)
	var senses: Senses = _sense(actor)
	if senses.distance < 12.0 or actor.state == Mode.CHASE:
		actor.think_in = 0.095
	elif senses.distance > 30.0:
		actor.think_in = 0.23
	var needed: int = 2 if actor.kind == Kind.BREACHER and senses.survivors > 1 else 1
	if senses.beam_count >= needed:
		actor.exposure += actor.think_in
	else:
		actor.exposure = maxf(0.0, actor.exposure - actor.think_in * 2.1)
	if _clock >= SAFE_START and not patrol_only:
		match actor.kind:
			Kind.MIMIC:
				_mimic(actor, senses)
			Kind.STALKER:
				_stalker(actor, senses)
			Kind.WATCHER:
				_watcher(actor, senses)
			Kind.BREACHER:
				_breacher(actor, senses)
			Kind.CRAWLER:
				_crawler(actor, senses)
			Kind.BRUTE:
				_brute(actor, senses)
	if actor.state == Mode.STUNNED:
		return
	if not patrol_only and actor.state == Mode.CHASE and actor.age > 0.41 and senses.target:
		var reach: float = 1.65 if actor.kind == Kind.BRUTE else (1.53 if actor.kind == Kind.BREACHER else (1.12 if actor.kind == Kind.CRAWLER else 1.23))
		if senses.distance <= reach and _clear(actor.eye(), senses.target.eye_pos()):
			_stun(actor, 4.2)
			caught.emit(senses.target.pid)
			return
	_update_intent(actor)
	actor.plan(_nav)


func _mimic(actor: Actor, senses: Senses) -> void:
	if actor.state == Mode.CHASE and actor.age > 4.5:
		_stun(actor, 2.2)
		return
	if senses.target:
		actor.tint = senses.copy_color
		actor.destination = senses.target.global_position
		actor.memory = 2.4
		if senses.distance < 5.4 or actor.exposure >= 0.24:
			_attack(actor)
		elif actor.state != Mode.CHASE:
			actor.transition(Mode.STALK)


func _stalker(actor: Actor, senses: Senses) -> void:
	if actor.state == Mode.CHASE and actor.age > 7.2:
		_stun(actor, 2.7)
		return
	if senses.target:
		actor.destination = senses.target.global_position
		actor.memory = 2.9
		if senses.distance < 3.5 or senses.target.sprinting or actor.state == Mode.CHASE:
			_attack(actor)
		else:
			actor.transition(Mode.STALK)
	elif actor.heard_for > 0.0 and actor.loudness >= 16.0:
		actor.destination = actor.heard_at
		actor.memory = actor.heard_for
		_attack(actor)


func _watcher(actor: Actor, senses: Senses) -> void:
	if actor.exposure >= 0.14:
		_event(Kind.WATCHER, actor.eye(), false)
		noise(actor.floor_position(), 62.0)
		_stun(actor, 7.6)
	elif senses.target:
		actor.transition(Mode.STALK)
		actor.destination = senses.target.global_position
		actor.memory = 4.7


func _breacher(actor: Actor, senses: Senses) -> void:
	if actor.exposure >= 1.24 and actor.recovery <= 0.0:
		_stun(actor, 3.3)
		actor.recovery = 11.0
		return
	if senses.target:
		actor.destination = senses.target.global_position
		actor.memory = 4.5
		if senses.distance < 17.0 or actor.state == Mode.CHASE:
			_attack(actor)
		else:
			actor.transition(Mode.STALK)


func _crawler(actor: Actor, senses: Senses) -> void:
	if actor.state == Mode.CHASE and actor.age > 5.5:
		_stun(actor, 1.4)
		return
	if senses.target:
		actor.destination = senses.target.global_position
		actor.memory = 3.2
		if senses.distance < 11.5 or actor.exposure >= 0.15 or actor.state == Mode.CHASE:
			_attack(actor)
		else:
			actor.transition(Mode.STALK)
	elif actor.heard_for > 0.0 and actor.loudness >= 14.0:
		actor.destination = actor.heard_at
		actor.memory = actor.heard_for
		_attack(actor)


func _brute(actor: Actor, senses: Senses) -> void:
	if actor.state == Mode.CHASE and actor.age > 9.0:
		_stun(actor, 2.1)
		return
	if senses.target:
		actor.destination = senses.target.global_position
		actor.memory = 5.0
		if senses.distance < 15.0 or actor.state == Mode.CHASE:
			_attack(actor)
		else:
			actor.transition(Mode.STALK)
	elif actor.heard_for > 0.0 and actor.loudness >= 18.0:
		actor.destination = actor.heard_at
		actor.memory = actor.heard_for
		_attack(actor)


func hitscan(origin: Vector3, dir: Vector3, max_range: float, damage: int, stagger: float, deep_shot: bool = false) -> Dictionary:
	var direction := dir.normalized()
	var far_pt := origin + direction * max_range
	var wall_query := PhysicsRayQueryParameters3D.create(origin, far_pt, 1)
	var wall_hit := get_world_3d().direct_space_state.intersect_ray(wall_query)
	var end_pos: Vector3 = wall_hit.position if not wall_hit.is_empty() else far_pt
	var best_dist: float = origin.distance_to(end_pos)
	var best_actor: Actor = null
	var best_point: Vector3 = end_pos
	for actor: Actor in actors:
		if actor.state == Mode.DORMANT or actor.state == Mode.DEAD:
			continue
		var radius: float = Actor.HIT_RADIUS[actor.kind] + 0.16
		var hit_dist := INF
		if actor.kind == Kind.WATCHER:
			var center := actor.global_position + Vector3.DOWN * 0.5
			var to_c := center - origin
			var proj := clampf(to_c.dot(direction), 0.0, best_dist)
			var closest := origin + direction * proj
			if closest.distance_to(center) <= radius + 0.18:
				hit_dist = proj
		else:
			var feet := actor.floor_position()
			var height: float = 1.35 if actor.kind == Kind.CRAWLER else (2.45 if actor.kind == Kind.BRUTE else (2.35 if actor.kind == Kind.BREACHER else 2.05))
			if actor.kind == Kind.SKITTER:
				height = .83
			elif actor.kind == Kind.MATRIARCH:
				height = 3.23
			# Sample along the body axis for a reliable vertical capsule check.
			for k: int in 5:
				var sample_pt := feet + Vector3.UP * lerpf(0.35, height - 0.25, float(k) / 4.0)
				var to_s := sample_pt - origin
				var proj := clampf(to_s.dot(direction), 0.0, best_dist)
				var closest := origin + direction * proj
				if closest.distance_to(sample_pt) <= radius and proj < hit_dist:
					hit_dist = proj
		if hit_dist < best_dist:
			best_dist = hit_dist
			best_actor = actor
			best_point = origin + direction * hit_dist
	if best_actor == null:
		return {"hit": false, "end": end_pos, "breed": -1, "kind": -1, "killed": false, "hp": 0}
	var hp_before := best_actor.hp
	if best_actor.kind == Kind.MATRIARCH:
		# Only the deep emitter couples to the Matriarch, even when staggered.
		if best_actor.state == Mode.STUNNED:
			damage = 8 if deep_shot else 0
		else:
			damage = 5 if deep_shot else 0
	var dead := damage > 0 and best_actor.take_damage(damage)
	if dead:
		best_actor.send_at.clear()
		if multiplayer.get_peers().size() > 0:
			_died.rpc(best_actor.breed)
		killed.emit(best_actor.breed, best_actor.kind)
	else:
		if best_actor.kind < Kind.SKITTER and stagger > 0.0 and best_actor.state != Mode.STUNNED:
			_stun(best_actor, stagger)
		best_actor.hear(origin, 48.0)
	return {"hit": true, "end": best_point, "breed": best_actor.breed, "kind": best_actor.kind, "killed": dead, "hp": best_actor.hp, "dealt":hp_before-best_actor.hp}


@rpc("authority", "call_remote", "reliable")
func _died(breed: int) -> void:
	if breed >= 0 and breed < actors.size():
		actors[breed].kill_remote()


func _stun(actor: Actor, seconds: float) -> void:
	actor.transition(Mode.STUNNED)
	actor.stun_seconds = seconds


func _wake(actor: Actor) -> void:
	_stun(actor, 2.5)
	actor.call_cooldown = 7.0
	_event(actor.kind, actor.eye(), true)


func _attack(actor: Actor) -> void:
	if actor.state == Mode.CHASE:
		return
	actor.transition(Mode.CHASE)
	if actor.call_cooldown <= 0.0:
		actor.call_cooldown = 6.0
		_event(actor.kind, actor.eye(), false)


func _update_intent(actor: Actor) -> void:
	var investigating: bool = actor.state == Mode.INVESTIGATE_NOISE
	if actor.state == Mode.STALK or actor.state == Mode.CHASE:
		if actor.memory <= 0.0:
			actor.transition(Mode.INVESTIGATE_NOISE)
	elif actor.heard_for > 0.0 and _clock >= SAFE_START:
		actor.destination = actor.heard_at
		actor.transition(Mode.INVESTIGATE_NOISE)
	elif investigating and actor.age > 3.0:
		actor.transition(Mode.PATROL)
	var arrived: bool = actor.floor_position().distance_squared_to(actor.destination) < 1.0
	if actor.failures >= 3:
		if actor.state != Mode.PATROL:
			actor.transition(Mode.PATROL)
		else:
			actor.next_post()
	match actor.state:
		Mode.PATROL:
			if arrived:
				actor.next_post()
			actor.cruise = 1.25 if actor.kind == Kind.BRUTE else (2.3 if actor.kind == Kind.CRAWLER else (1.72 if actor.kind == Kind.BREACHER else 1.46))
		Mode.INVESTIGATE_NOISE:
			actor.cruise = 0.0 if arrived else (2.4 if actor.kind == Kind.BRUTE else (3.6 if actor.kind == Kind.CRAWLER else 2.96))
		Mode.STALK:
			actor.cruise = 1.68 if actor.kind == Kind.MIMIC else (1.9 if actor.kind == Kind.BRUTE else (3.4 if actor.kind == Kind.CRAWLER else 2.61))
		Mode.CHASE:
			# A wind-up gives the squad a warning before each committed rush.
			if actor.age < 0.31:
				actor.cruise = 0.0
			elif actor.kind == Kind.MIMIC:
				actor.cruise = 9.1 if actor.age < 1.17 else 4.82
			elif actor.kind == Kind.STALKER:
				actor.cruise = 6.86 if actor.age < 3.8 else 5.55
			elif actor.kind == Kind.CRAWLER:
				actor.cruise = 6.9 if actor.age < 2.2 else 5.6
			elif actor.kind == Kind.BRUTE:
				actor.cruise = 3.7 if actor.age < 3.0 else 3.15
			else:
				actor.cruise = 4.82 if actor.age < 2.33 else 3.38
	if _world and bool(_world.get("surge")) and actor.state != Mode.PATROL:
		actor.cruise *= 0.84


func _send_snapshots() -> void:
	_sequence += 1
	for peer: int in multiplayer.get_peers():
		var player := _squad.get_node_or_null(str(peer)) as Node3D
		if player == null:
			continue
		var here: String = _sector(player.global_position)
		var batch := PackedByteArray()
		batch.resize(4)
		batch.encode_u32(0, _sequence)
		for actor: Actor in actors:
			if actor.send_at.get(peer, 0.0) > _clock:
				continue
			var step: float = 0.44
			if player.global_position.distance_squared_to(actor.global_position) < 361.0:
				step = 0.09
			elif _sector(actor.global_position) == here:
				step = 0.20
			if actor.kind >= Kind.SKITTER and actor.state not in [Mode.DORMANT, Mode.DEAD]:
				step = .045 if player.global_position.distance_squared_to(actor.global_position) < 625 else .24
			if actor.state == Mode.DORMANT or actor.state == Mode.DEAD:
				step = 1.0
			actor.send_at[peer] = _clock + step
			var offset := batch.size()
			batch.resize(offset + 18)
			batch[offset] = actor.breed
			batch[offset+1] = actor.state
			for i in 3:
				batch.encode_s16(offset+2+i*2, clampi(roundi(actor.global_position[i]*100), -32768, 32767))
			batch.encode_half(offset+8, actor.rotation.y)
			batch.encode_half(offset+10, actor.velocity)
			batch.encode_u32(offset+12, actor.tint.to_rgba32())
			batch.encode_half(offset+16, step)
		if batch.size() > 4:
			_pose.rpc_id(peer, batch)


@rpc("authority", "call_remote", "unreliable")
func _pose(batch: PackedByteArray) -> void:
	if batch.size() < 4 or (batch.size()-4) % 18 != 0:
		return
	var seq := batch.decode_u32(0)
	for offset in range(4, batch.size(), 18):
		var breed := batch[offset]
		if breed >= actors.size():
			continue
		var pos := Vector3(batch.decode_s16(offset+2),batch.decode_s16(offset+4),batch.decode_s16(offset+6)) * .01
		actors[breed].receive(seq, pos, batch.decode_half(offset+8), batch[offset+1],
			batch.decode_half(offset+10), Color.hex(batch.decode_u32(offset+12)), batch.decode_half(offset+16))
		received += 1


func _event(kind: int, pos: Vector3, awakening: bool) -> void:
	_cue(kind, pos, awakening)
	if multiplayer.get_peers().size() > 0:
		_cue.rpc(kind, pos, awakening)


@rpc("authority", "call_remote", "reliable")
func _cue(kind: int, pos: Vector3, awakening: bool) -> void:
	if awakening:
		Sound.flat(self, "breacher_roar", -7.5)
		alert.emit("BREACHER ACTIVE   /   HOLD BEAMS TO STUN")
		return
	if kind == Kind.WATCHER:
		# The existing replicated alert drives a single local red pulse.
		var flash := OmniLight3D.new()
		flash.light_color = Color("ff1409")
		flash.light_energy = 7.0
		flash.light_indirect_energy = 0.0
		flash.omni_range = 6.5
		flash.shadow_enabled = true
		add_child(flash)
		flash.global_position = pos + Vector3.DOWN * 0.55
		var fade := flash.create_tween()
		fade.tween_property(flash, "light_energy", 0.0, 0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		fade.tween_callback(flash.queue_free)
		Sound.flat(self, "radio_static", -3.0)
		alert.emit("WATCHER PING   /   VACATE THE SECTOR")
	Sound.at(self, pos, CHASE_SOUND[kind], -1.0, 47.0)
