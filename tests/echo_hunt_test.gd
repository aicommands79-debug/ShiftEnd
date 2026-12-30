extends SceneTree
## Godot --headless --path . --script res://tests/echo_hunt_test.gd
## Exercise the campaign rigs on their actual maps at deterministic 60 Hz.
const Hunt := preload("res://scripts/echo_hunt.gd")
const World := preload("res://scripts/echo_world.gd")
const Walker := preload("res://scripts/echo_walker.gd")
const DT := 1.0 / 60.0

var failures := 0
var checks := 0
var world: World
var player: Walker
var enemy: Hunt
var hits: Array[float] = []
var sounds: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL %s" % label)


func _spawn(species: String, at: Vector3, grace := 0.) -> void:
	if is_instance_valid(enemy):
		enemy.free()
	hits.clear()
	sounds.clear()
	enemy = Hunt.new()
	world.add_child(enemy)
	enemy.strike.connect(func(amount: float): hits.append(amount))
	enemy.sound.connect(func(id: String, _pos: Vector3): sounds.append(id))
	_check(world.walkable(at), species + " spawn is clear")
	enemy.setup(world, species, at, grace)
	_check(sounds == [species], species + " announces its arrival")


func _advance(frames: int) -> void:
	# Use the same collision query and camera test as the game, including
	# occlusion by props. No artificial visibility changes between frames.
	for i in frames:
		var eye := enemy.position + Vector3.UP * 1.58
		var clear := player.sight(eye).is_empty()
		enemy.tick(DT, player.position, player.facing(eye) and clear, clear)


func _contact(species: String, damage: float) -> void:
	player.reset(Vector3.BACK, PI)
	_spawn(species, Vector3.ZERO, .5)
	_advance(27)
	_check(hits.is_empty() and not enemy.actor.moving, species + " spawn grace")
	# A flash applied during grace must outlast grace and prevent damage.
	enemy.stun = 1.75 if species == "koro" else 4.
	_advance(93 if species == "koro" else 228)
	_check(hits.is_empty() and enemy.position.is_zero_approx(), species + " flash stun")
	# Keep contact range but block the attack ray as the flash expires.
	for i in 18:
		enemy.tick(DT, player.position, false, false)
	_check(hits.is_empty() and enemy.stun == 0., species + " cannot hit through cover")
	_advance(6)
	_check(hits == [damage] and enemy.stun > 0., species + " strike and recoil")
	_advance(156)
	_check(hits == [damage] and enemy.stun == 0., species + " post-hit grace beyond recoil")
	_advance(72)
	_check(hits == [damage, damage], species + " attacks again after grace")


func _listener() -> bool:
	# Merged 2.1 map: use the human-free Dağıtım / Aktarma rooms.
	player.reset(Vector3(0,0,0), 0.)
	_spawn("dinleyici", Vector3(0,0,-11))
	var initial := enemy.position
	_advance(30)
	_check(enemy.position.distance_to(initial) < .8, "Listener patrols quietly")
	var before := enemy.position.distance_to(player.position)
	enemy.heard(player.position)
	_advance(60)
	_check(before - enemy.position.distance_to(player.position) > 3., "Listener pursues a footstep")
	var bait := Vector3(11,.14,-11)
	enemy.heard(bait, true)
	_check(enemy.lured > 0., "decoy takes priority")
	for i in 4:
		enemy.heard(player.position)
		_advance(60)
	_check(enemy.position.distance_to(bait) < .6 and hits.is_empty(), "noise cannot override an active decoy")
	_advance(60)
	_check(enemy.lured == 0., "decoy expires")
	enemy.heard(player.position)
	_advance(420)
	_check(hits == [40.], "Listener reacquires the player after the decoy")
	_contact("dinleyici", 40.)
	return true


func _double() -> bool:
	player.reset(Vector3(0,0,0), 0.)
	_spawn("suret", Vector3(0,0,-8))
	var initial := enemy.position
	_advance(90)
	_check(enemy.frozen and not enemy.actor.moving and enemy.position == initial, "Double freezes in view")
	player.rotation.y = PI
	_advance(60)
	_check(not enemy.frozen and enemy.position.z > initial.z + 2., "Double moves when unobserved")
	player.rotation.y = 0.
	var stop := enemy.position
	_advance(30)
	_check(enemy.frozen and enemy.position == stop, "returning gaze stops an active pursuit")
	player.reset(stop + Vector3.BACK, 0.)
	_advance(60)
	_check(hits.is_empty() and enemy.frozen, "Double cannot strike while observed")

	# Ali's occupied pod stands directly between the two characters in Uyku
	# (Sarnıç deck offset +9 cells east in the merged map).
	player.reset(World.center(Vector2i(10,1)), -PI/2)
	_spawn("suret", World.center(Vector2i(10,1)) + Vector3(3.5,0,0))
	var eye := enemy.position + Vector3.UP * 1.58
	_check(player.facing(eye) and not player.sight(eye).is_empty(), "pod obstructs the camera ray")
	enemy.heard(Vector3.ZERO, true)
	_advance(12)
	_check(not enemy.frozen and enemy.actor.moving and enemy.lured == 0., "Double moves behind cover and ignores bait")
	player.rotation.y = PI/2
	_advance(210)
	_check(hits == [40.], "Double routes around the pod")
	_contact("suret", 40.)
	return true


func _choir() -> bool:
	# Koro deck sits nine cells west of Kıyı in the merged map.
	player.reset(World.center(Vector2i(-9,3)), 0.)
	_spawn("koro", World.center(Vector2i(-9,-1)), 2.95)
	var initial := enemy.position
	_advance(165)
	_check(enemy.position == initial and enemy.danger >= .5, "Choir telegraphs the final chase")
	enemy.heard(Vector3(-14,0,0), true)
	_advance(90)
	_check(not enemy.frozen and enemy.lured == 0. and enemy.position.z > initial.z + 4., "Choir ignores gaze and bait")
	_advance(780)
	_check(hits == [100.], "Choir reaches the evacuation deck and deals lethal damage")
	_contact("koro", 100.)
	return true


func _run() -> void:
	root.size = Vector2i(1440,810)
	for stage in [1,2,3]:
		world = World.new()
		root.add_child(world)
		world.build(stage)
		# Monsters only roam after the human stations are cleared.
		world.set_human_presence(false, true)
		player = Walker.new()
		world.add_child(player)
		await physics_frame
		await physics_frame
		var test: String = ["", "_listener", "_double", "_choir"][stage]
		_check(call(test) == true, test + " completed")
		world.cleanup()
		await process_frame
	print("Echo hunt checks=", checks, " failures=", failures)
	quit(1 if failures else 0)
