extends SceneTree
## Run Godot --headless --path . --script res://tests/echo_world_test.gd
## Check each interaction from the front of its model, including sight lines,
## a walkable route from the arrival room and player clearance on that route.

const World := preload("res://scripts/echo_world.gd")
const Layout := preload("res://scripts/echo_layout.gd")

var _failures: int = 0
var _seen: Dictionary[Vector3, bool] = {}
var _player := PhysicsShapeQueryParameters3D.new()


func _initialize() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = .31
	capsule.height = 1.74
	_player.shape = capsule
	_run.call_deferred()


func _check(ok: bool, description: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL ", description)


func _route(world: World, start: Vector3, finish: Vector3, label: String) -> PackedVector3Array:
	var path := world.route(start, finish)
	_check(not path.is_empty(), "No path to " + label)
	var space := world.get_world_3d().direct_space_state
	for p: Vector3 in path:
		if _seen.has(p):
			continue
		_seen[p] = true
		_check(world.walkable(p), "Blocked grid cell at %s on route to %s" % [p, label])
		_player.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * .875)
		_check(space.intersect_shape(_player, 1).is_empty(), "Blocked capsule at %s on route to %s" % [p, label])
	return path


func _check_station(world: World, start: Vector3, st: Dictionary) -> void:
	var target: Vector3 = st.pos
	var front: Vector3 = target + st.face * .85
	front.y = 0
	var path := _route(world, start, front, st.id)
	if path.is_empty():
		return
	var eye := path[-1] + Vector3.UP * 1.59
	_check(eye.distance_to(target) < 1.65, "Out of reach " + st.id)
	_check((eye-target).dot(st.face) > .29, "Approach from behind " + st.id)
	# Actor targets sit inside the actor's own collision, unlike machinery.
	var shown: Vector3 = target + st.face * (.36 if st.dims.x < .7 else .15)
	var query := PhysicsRayQueryParameters3D.create(eye, shown)
	var hit := world.get_world_3d().direct_space_state.intersect_ray(query)
	_check(hit.is_empty(), "Blocked view of " + st.id)


func _check_bounds(world: World) -> void:
	# Floor, perimeter walls and bulkheads are built before the furniture.
	var placed: Array[String] = []
	for row: Array in Layout.DECKS[world.stage]:
		for item: Array in row[4] + row[5]:
			if not item.has("lamp"):
				placed.append("%s %s" % [row[2], item])
	var shapes := world._wall.get_children()
	var first := shapes.size() - placed.size()
	var bounds: Array[AABB] = []
	for i in shapes.size():
		var part := shapes[i] as CollisionShape3D
		var box := part.shape as BoxShape3D
		var volume := AABB(part.position - box.size * .5, box.size)
		if i >= first:
			for j in range(1, i):
				var overlap := volume.intersection(bounds[j])
				if overlap.has_volume():
					var other := placed[j - first] if j >= first else "wall"
					_check(false, "%s overlaps %s by %s" % [placed[i - first], other, overlap.size])
		bounds.append(volume)


func _run() -> void:
	var ids := {}
	for stage: int in Layout.DECKS:
		_seen.clear()
		var world := World.new()
		root.add_child(world)
		world.build(stage)
		await physics_frame
		await physics_frame
		var start := World.center(Vector2i(0, 3 if stage == 3 else 2))
		_check_bounds(world)
		for cell: Vector2i in world.rooms:
			var finish := World.center(cell)
			var path := _route(world, start, finish, world.rooms[cell][2])
			if not path.is_empty():
				_check(path[-1].distance_to(finish) < .6, "Unreachable room " + str(cell))
			# The path between neighbouring modules must cross their shared
			# corridor, even if the map also offers a longer way around.
			for direction: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
				var neighbor := cell + direction
				if not world.rooms.has(neighbor):
					continue
				var label := "%s / %s" % [world.rooms[cell][2],world.rooms[neighbor][2]]
				var next := World.center(neighbor)
				var crossing := _route(world, finish, next, label)
				var halfway := finish.lerp(next,.5)
				var nearest := INF
				for p: Vector3 in crossing:
					nearest = minf(nearest, p.distance_to(halfway))
				_check(nearest < 1.2, "Blocked corridor " + label)
		for id: String in world.stations:
			_check(not ids.has(id), "Duplicate station " + id)
			ids[id] = true
			_check_station(world, start, world.stations[id])
		print(Layout.TITLES[stage], " rooms=", world.rooms.size(), " stations=", world.stations.size(), " tested cells=", _seen.size())
		world.cleanup()
		await process_frame
	for id: String in Layout.ACTIONS:
		_check(ids.has(id), "Missing station " + id)
	print("Echo world failures=", _failures)
	quit(1 if _failures else 0)

