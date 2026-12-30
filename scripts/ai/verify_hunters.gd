extends SceneTree
## Run after import with godot --headless --path . --script res://scripts/ai/verify_hunters.gd
## A flat navigation surface isolates perception from the procedural bunker layout.

const Director := preload("res://scripts/hunters.gd")
const Operator := preload("res://scripts/operator.gd")
const Unit := preload("res://scenes/operator.tscn")
const Actor := preload("res://scripts/ai/hunter.gd")
const Mode := Actor.Mode

class RangeFloor extends Node3D:
	var ceiling_height: float = 4.2
	var surge: bool = false
	var nests: Array[Vector3] = [Vector3(26, 0, 28), Vector3(-28, 0, -37),
		Vector3(38, 0, -49), Vector3(-17, 0, 24),
		Vector3(14, 0, -14), Vector3(18, 0, -18), Vector3(-24, 0, 12)]
	var patrol_points: Array[Vector3] = [Vector3(-28, 0, -31), Vector3(26, 0, 36),
		Vector3(38, 0, -36), Vector3(-17, 0, 37),
		Vector3(10, 0, -10), Vector3(-20, 0, 16)]

	func sector(p: Vector3) -> String:
		return str(p.x > 0) + str(p.z > 0)

var director: Director
var squad: Node3D
var catches: Array[int] = []
var alerts: Array[String] = []
var failures: int = 0


func _initialize() -> void:
	_verify.call_deferred()


func _check(success: bool, reason: String) -> void:
	if not success:
		push_error("Hunter check failed — " + reason)
		failures += 1


func _advance(frames: int) -> void:
	for frame: int in frames:
		director._physics_process(1.0 / 60.0)
		director._process(1.0 / 60.0)


func _player(pid: int, pos: Vector3, tint: Color) -> Operator:
	var player := Unit.instantiate() as Operator
	player.configure({"id": pid, "nick": str(pid), "start": pos, "tint": tint})
	squad.add_child(player)
	return player


func _verify() -> void:
	var floor_node := RangeFloor.new()
	root.add_child(floor_node)
	var surface := NavigationRegion3D.new()
	var mesh := NavigationMesh.new()
	mesh.set_vertices(PackedVector3Array([Vector3(-72,0,-72), Vector3(72,0,-72),
		Vector3(72,0,72), Vector3(-72,0,72)]))
	mesh.add_polygon(PackedInt32Array([0, 3, 2, 1]))
	surface.navigation_mesh = mesh
	floor_node.add_child(surface)
	squad = Node3D.new()
	root.add_child(squad)
	var player: Operator = _player(1, Vector3.ZERO, Color.ORANGE)
	var friend: Operator = _player(2, Vector3(-57, 0, 48), Color.CYAN)
	director = Director.new()
	root.add_child(director)
	director.set_physics_process(false)
	director.set_process(false)
	director.setup(floor_node, squad)
	director.caught.connect(func(pid: int) -> void: catches.append(pid))
	director.alert.connect(func(message: String) -> void: alerts.append(message))
	for frame: int in 90:
		await physics_frame
		director._physics_process(1.0 / 60.0)
		if director._navigation_ready:
			break
	_check(director._navigation_ready, "navigation map never became ready")
	var mimic: Actor = director.actors[0]
	var stalker: Actor = director.actors[1]
	var watcher: Actor = director.actors[2]
	var breacher: Actor = director.actors[3]
	for actor: Actor in director.actors:
		_check(actor._animator != null, actor.name + " missing rig")
		if actor._animator:
			for clip: StringName in [&"Idle", &"Walk", &"Sprint"]:
				_check(actor._animator.has_animation(clip), actor.name + " missing " + clip)
	_check(mimic._visor != null, "mimic visor material")
	_advance(175)
	for actor: Actor in [mimic, stalker, watcher]:
		_check(actor.floor_position().distance_to(actor.home) > 1.0, actor.name + " patrol")
	_check(breacher.state == Mode.DORMANT, "breacher should be asleep")
	player.global_position = mimic.global_position
	_advance(40)
	_check(catches.is_empty(), "safe start")
	director._clock = 15.0
	player.global_position = mimic.global_position + Vector3.BACK * 9.0
	_advance(48)
	_check(mimic.state == Mode.CHASE and mimic.tint == friend.tint, "beam lunge and borrowed color")
	_advance(140)
	_check(catches.has(1), "mimic catch")
	player.lit = false
	player.crouching = true
	player.global_position = stalker.global_position + Vector3.RIGHT * 0.55
	_advance(54)
	_check(stalker.state == Mode.PATROL, "dark crouch should bypass blind stalker")
	var target: Vector3 = stalker.global_position + Vector3.RIGHT * 12.0
	var start: Vector3 = stalker.global_position
	director.noise(target, 16.0)
	_advance(95)
	_check(stalker.state == Mode.CHASE and stalker.global_position.distance_to(start) > 4.0, "sound chase")
	player.lit = true
	player.crouching = false
	player.global_position = watcher.floor_position() + Vector3.BACK * 8.0
	player.head.look_at(watcher.eye())
	_advance(48)
	_check(watcher.state == Mode.STUNNED and alerts.size() == 1, "watcher alarm")
	director.power = 3
	_advance(10)
	_check(breacher.visible and breacher.state == Mode.STUNNED and alerts.size() == 2, "breacher wakes")
	player.global_position = breacher.floor_position() + Vector3.BACK * 13.0
	player.head.look_at(breacher.eye())
	friend.global_position = player.global_position + Vector3.RIGHT
	friend.head.look_at(breacher.eye())
	_advance(266)
	_check(breacher.state == Mode.STUNNED and breacher.recovery > 0.0, "combined beams stagger breacher")
	var crawler: Actor = director.actors[4]
	var brute: Actor = director.actors[6]
	_check(crawler.kind == Actor.Kind.CRAWLER and crawler.hp == 1, "crawler spawned")
	_check(brute.kind == Actor.Kind.BRUTE and brute.hp == 10, "brute spawned")
	var dead_hits: Array[int] = []
	director.killed.connect(func(_b: int, k: int) -> void: dead_hits.append(k))
	var shot_pos := crawler.floor_position() + Vector3.BACK * 6.0 + Vector3.UP * 0.7
	var shot_dir := (crawler.floor_position() + Vector3.UP * 0.7 - shot_pos).normalized()
	var res := director.hitscan(shot_pos, shot_dir, 20.0, 1, 0.1)
	_check(res.hit and res.killed and res.kind == Actor.Kind.CRAWLER and director.actors[res.breed].state == Mode.DEAD and dead_hits.has(Actor.Kind.CRAWLER), "hitscan kills crawler")
	var brute_start_hp := brute.hp
	var b_pos := brute.floor_position() + Vector3.BACK * 6.0 + Vector3.UP * 1.2
	var b_dir := (brute.floor_position() + Vector3.UP * 1.2 - b_pos).normalized()
	var bres := director.hitscan(b_pos, b_dir, 20.0, 3, 0.5)
	_check(bres.hit and not bres.killed and brute.hp == brute_start_hp - 3, "arc hitscan damages brute")
	for stream: String in ["heartbeat_loop", "generator_loop", "ambience_loop", "lamp_buzz_loop", "rivet_shot", "arc_shot", "surge_on", "surge_off", "crawler_screech", "brute_bellow"]:
		var wav: AudioStreamWAV = load("res://assets/audio/%s.wav" % stream)
		_check(wav != null, stream + " loaded")
		if stream.ends_with("_loop"):
			_check(wav.loop_mode == AudioStreamWAV.LOOP_FORWARD, stream + " loop marker")
	print("Hunter validation  •  ", director.ticks, " decisions, ", catches.size(),
		" catches, ", alerts.size(), " warnings, ", failures, " failures")
	director.queue_free()
	squad.queue_free()
	floor_node.queue_free()
	await create_timer(.25).timeout
	quit(0 if failures == 0 else 1)
