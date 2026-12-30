extends SceneTree
## Run with Godot 4.7.2:
## Godot_v4.7.2-stable_win64_console.exe --headless --path . --script tests/echo21_world_test.gd

const World := preload("res://scripts/echo_world.gd")
const Layout := preload("res://scripts/echo21_layout.gd")
const Original := preload("res://scripts/echo_layout.gd")
const PartOne := preload("res://scripts/deck_layout.gd")

const Bunker := preload("res://scripts/bunker.gd")

var _failures := 0
var _checks := 0
var _capsule := PhysicsShapeQueryParameters3D.new()


func _initialize() -> void:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.31
	shape.height = 1.74
	shape.margin = 0.0
	_capsule.shape = shape
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		print("FAIL ", message)


func _bfs_rooms(world: World, start: Vector2i) -> Dictionary:
	var visited := {start: true}
	var queue: Array[Vector2i] = [start]
	var head := 0
	while head < queue.size():
		var cell: Vector2i = queue[head]
		head += 1
		for direction: Vector2i in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
			var next := cell + direction
			if world.rooms.has(next) and world.connected(cell,next) and not visited.has(next):
				visited[next] = true
				queue.append(next)
	return visited


## The world must stay cheap: sparse lights, box colliders and batched meshes.
func _check_budget(world: World, label: String) -> void:
	var lights := 0
	var shapes := 0
	var batched := 0
	var loose := 0
	for node in world.find_children("*", "OmniLight3D", true, false):
		lights += 1
	for node in world.find_children("*", "CollisionShape3D", true, false):
		shapes += 1
	for node in world.find_children("*", "MultiMeshInstance3D", true, false):
		batched += node.multimesh.instance_count
	for node in world.find_children("*", "MeshInstance3D", true, false):
		loose += 1
	print("budget %s: lights=%d shapes=%d batched=%d loose=%d" % [label, lights, shapes, batched, loose])
	_check(lights <= 320, "%s burns %d omni lights" % [label, lights])
	_check(shapes <= 9000, "%s needs %d collision shapes" % [label, shapes])
	_check(batched <= 62000, "%s batches %d multimesh instances" % [label, batched])
	_check(loose <= 900, "%s keeps %d loose meshes" % [label, loose])


func _check_route(world: World, start: Vector3, destination: Vector3, label: String, check_physics := false) -> PackedVector3Array:
	var path := world.route(start, destination)
	_check(not path.is_empty(), "No AStar route to " + label)
	if path.is_empty():
		return path
	_check(path[0].distance_to(start) < 3.0 or path[-1].distance_to(start) < 3.0,
		"Route start is not near origin for " + label)
	for i in path.size():
		var point: Vector3 = path[i]
		_check(world.walkable(point), "AStar returned blocked cell %s for %s" % [str(point), label])
		if check_physics:
			_capsule.transform = Transform3D(Basis.IDENTITY, point + Vector3.UP * 0.91)
			var hits := world.get_world_3d().direct_space_state.intersect_shape(_capsule, 1)
			_check(hits.is_empty(), "Player capsule collides at %s on route to %s" % [str(point), label])
	return path


func _check_old_stations(world: World, start: Vector3) -> Dictionary:
	var seen := {}
	for deck: int in [1, 2, 3]:
		var offset := Layout.OFFSET[deck] as Vector2i
		for row: Array in Original.DECKS[deck]:
			for station: Array in row[5]:
				var id: String = station[0]
				_check(not seen.has(id), "Original station ID repeated: " + id)
				seen[id] = true
				_check(world.stations.has(id), "Original station missing from built world: " + id)
				if not world.stations.has(id):
					continue
				var actual: Dictionary = world.stations[id]
				var expected_cell := Vector2i(row[0], row[1]) + offset
				_check(actual.cell == expected_cell, "Station moved from its translated room: " + id)
				_check(world.station_position(id) == actual.pos, "station_position disagrees for " + id)
				var front: Vector3 = actual.pos + actual.face * 0.85
				front.y = 0.0
				_check_route(world, start, front, id, true)
	return seen


func _test_combined_world() -> void:
	print("== shared stages 1-3 map")
	var world := World.new()
	root.add_child(world)
	world.build(1)
	await physics_frame
	await physics_frame
	_check_budget(world, "combined")
	_check(world.rooms.size() >= 630, "Combined map must contain at least 630 rooms; got %d" % world.rooms.size())

	var unique_cells := {}
	for row: Array in Layout.rows(1):
		var cell := Vector2i(row[0], row[1])
		_check(not unique_cells.has(cell), "Combined map duplicates room cell %s" % str(cell))
		unique_cells[cell] = true
	_check(unique_cells.size() == world.rooms.size(), "Built room count differs from unique layout cells")

	var spawn := Layout.spawn_cell(1)
	var reachable := _bfs_rooms(world, spawn)
	_check(reachable.size() == world.rooms.size(), "Room-graph BFS reaches %d/%d combined rooms" % [reachable.size(), world.rooms.size()])

	var stage_signatures := [world.rooms.size(), world.stations.size(), world.grid.region]
	for chapter in [2, 3]:
		world.stage = chapter
		_check(world.rooms.size() == stage_signatures[0] and world.stations.size() == stage_signatures[1]
			and world.grid.region == stage_signatures[2], "Stage %d changed shared chapter geometry" % chapter)

	var stage_spawns: Array[Vector3] = []
	for chapter in [1, 2, 3]:
		var cell: Vector2i = Layout.spawn_cell(chapter)
		var spawn_pos := world.spawn_for(chapter)
		stage_spawns.append(spawn_pos)
		_check(world.rooms.has(cell), "Stage %d spawn is not inside the combined map" % chapter)
		var spawn_path := _check_route(world, spawn_pos, World.center(cell), "stage %d spawn" % chapter)
		_check(not spawn_path.is_empty(), "Stage %d spawn path empty" % chapter)
		_check(world.walkable(spawn_pos), "Stage %d spawn is not walkable" % chapter)

	var old_ids := _check_old_stations(world, stage_spawns[0])
	_check(old_ids.size() == 27, "Expected all 27 original stations; found %d" % old_ids.size())
	for id: String in old_ids:
		_check(Original.ACTIONS.has(id), "Original station has no action: " + id)

	var der_room: Vector2i = world.stations.derya.cell
	var cem_room: Vector2i = world.stations.cem.cell
	_check(world.safe_human_zone(World.center(der_room)), "Derya room is not a safe human zone")
	_check(world.safe_human_zone(World.center(cem_room)), "Cem room is not a safe human zone")
	world.set_human_presence(true)
	for light: OmniLight3D in world._human_lights:
		_check(light.visible, "Safe-room lighting did not turn on with human presence")
	for id: String in ["derya", "cem"]:
		var actor: Node3D = world._actors[id]
		_check(actor.visible, id + " must be visible while presence is active")
		_check(world.safe_human_zone(actor.position), id + " actor is outside a protected room")
	world.set_human_presence(false)
	for light: OmniLight3D in world._human_lights:
		_check(not light.visible, "Safe-room lighting remained on with no human presence")
	for actor: Node3D in world._actors.values():
		_check(not actor.visible, "Human actor remained visible while presence disabled")

	for id in ["mirror","memory","glass"]:
		_check(not world.stations[id].model.visible,"Human silhouette remained visible at " + id)
	world.dismiss_human("glass")
	world.set_human_presence(true)
	_check(not world.stations.glass.model.visible,"Dismissed observer reappeared")
	_check(world.stations.mirror.model.visible,"Mirror did not return to its safe room")
	var bright := world.env.ambient_light_energy
	world.set_human_presence(false,true)
	world.set_threat_dark(true)
	world._process(.6)
	_check(world.env.ambient_light_energy < bright*.5,"Threat failed to reduce light")
	_check(not world.safe_human_zone(World.center(der_room)),"Departed NPC still protects room")
	world.set_threat_dark(false)
	world._process(.6)
	_check(is_equal_approx(bright,world.env.ambient_light_energy),"Ambient light not restored")

	# Human zones stay lit even while the rest of the site drops into the
	# threat blackout: presence on, dark on, safe lamps must hold their floor.
	world.set_human_presence(true)
	world.set_threat_dark(true)
	world._process(.6)
	var safe_lamps := 0
	for light: OmniLight3D in world._human_lights:
		if light.has_meta("safe"):
			safe_lamps += 1
			_check(light.visible and light.light_energy >= .9,
				"Safe-room lamp fell below its dark-mode floor")
	_check(safe_lamps >= 2, "Human zones lack tagged safe lighting")
	world.set_threat_dark(false)
	world._process(.6)

	# Compare the connected half-metre navigation samples against the full
	# floor footprint of all three original levels, including central plan,
	# offices and ballast. Counting the same X/Z on different levels matters.
	var main: Array[Vector2i] = []
	for z in Bunker.PLAN.size():
		for x in Bunker.PLAN[z].length():
			if Bunker.PLAN[z][x]=="#":
				main.append(Vector2i(x-8,z-8))
	PartOne.ballast(main)
	var count := main.size() + PartOne.galleries().size() + PartOne.drains().size() + Bunker.OFFICES.size()*2
	var part_one_area := count * PartOne.SIZE * PartOne.SIZE
	var area := _reachable_area(world,stage_spawns[0])
	var ratio := area / part_one_area
	_check(ratio>=2.9 and ratio<=3.5,"Expected ~3x navigable area. Got %.2fx" % ratio)
	print("combined rooms=%d, stations=%d, BFS=%d, connected area=%.2f m2 / %.0f m2 = %.3fx Part 1" %
	    [world.rooms.size(),world.stations.size(),reachable.size(),area,part_one_area,ratio])
	_check_links(world)
	var old_link := Vector2i.ZERO
	for p: Vector3 in [Vector3(-126,0,0),Vector3(-84,0,0),Vector3(56,0,14),Vector3(0,0,28),Vector3(126,0,28)]:
		var hunter := p+Vector3(0,0,7)
		_check(world.shift_maze(p,hunter),"No movable wall near %s" % p)
		await physics_frame
		var key := world._blocked_link
		var new_wall := World.center(key)*.5
		var a := Vector2i(floori(key.x*.5),floori(key.y*.5))
		_check(not world.connected(a,key-a),"HUD still shows blocked route")
		_check(not world.walkable(new_wall),"Displaced wall has no nav collision")
		_check(world.walkable(p),"Moving wall crushed the player")
		_check(new_wall.distance_to(hunter)>3.5,"Moving wall crushed the hunter")
		_capsule.transform = Transform3D(Basis.IDENTITY,new_wall+Vector3.UP*.91)
		_check(not world.get_world_3d().direct_space_state.intersect_shape(_capsule,1).is_empty(),"Missing bulkhead collider")
		if old_link != Vector2i.ZERO:
			_check(world.walkable(World.center(old_link)*.5),"Old passage not reopened")
		old_link = key
		_check(_bfs_rooms(world,spawn).size()==world.rooms.size(),"Bükücü isolated a district")
		for id: String in world.stations:
			var station: Dictionary = world.stations[id]
			var front: Vector3 = station.pos + station.face*.85
			front.y = 0
			_check(not world.route(p,front).is_empty(),"Bükücü sealed station " + id)
	world.queue_free()
	await process_frame


func _reachable_area(world: World, start: Vector3) -> float:
	var a := World._node(start)
	var queue: Array[Vector2i] = [a]
	var visited := {a:true}
	var grid := world.grid
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d: Vector2i in World.DIRS4:
			var n := c+d
			if not visited.has(n) and grid.is_in_boundsv(n) and not grid.is_point_solid(n):
				visited[n]=true
				queue.append(n)
	for cell: Vector2i in world.rooms:
		_check(visited.has(world._nearest(World.center(cell))),"Isolated room %s" % cell)
	return float(visited.size())*grid.cell_size.x*grid.cell_size.y


func _check_links(world: World) -> void:
	for key: Vector2i in world._site.links:
		var a := Vector2i(floori(key.x*.5),floori(key.y*.5))
		var b := key-a
		var path := _check_route(world,World.center(a),World.center(b),"%s / %s" % [a,b],true)
		_check(path.size()<51,"Mapped doorway blocked: %s / %s" % [a,b])


func _test_later_maps() -> void:
	print("== tunnel and hangar")
	var tunnel := World.new()
	root.add_child(tunnel)
	tunnel.build(4)
	await physics_frame
	await physics_frame
	_check(tunnel.rooms.size() == Layout.rows(4).size(), "Tunnel room count differs from authored layout")
	var tunnel_reachable := _bfs_rooms(tunnel, Layout.spawn_cell(4))
	_check(tunnel_reachable.size() == tunnel.rooms.size(), "Tunnel is disconnected")
	_check(tunnel.stations.has("tunnel_exit"), "Tunnel exit station missing")
	_check(tunnel.find_child("RustPlanet", true, false) != null, "Tunnel planet surface is missing")
	_check(tunnel.find_children("TunnelWindow*", "MeshInstance3D", true, false).size() >= 8,
		"Tunnel must have multiple transparent planet-view windows")
	var tunnel_start := tunnel.spawn_for(4)
	# A shift request far outside the tube has no movable wall and must be
	# refused without disturbing the current barrier.
	_check(not tunnel.shift_maze(Vector3(0,0,140)), "Tunnel shift accepted a point outside the tube")
	_check_budget(tunnel, "tunnel")
	var exit_station: Dictionary = tunnel.stations.get("tunnel_exit", {})
	if not exit_station.is_empty():
		var exit_front: Vector3 = exit_station.pos + exit_station.face * 0.85
		exit_front.y = 0.0
		_check_route(tunnel, tunnel_start, exit_front, "tunnel_exit", true)
	_check(tunnel.get_world_3d().direct_space_state != null, "Tunnel world physics space unavailable")
	var old_world: Vector3 = tunnel._shift_shape.global_position
	_check(not tunnel.walkable(old_world), "Initial shifting blocker is missing from navigation")
	_capsule.transform = Transform3D(Basis.IDENTITY, old_world)
	_check(not tunnel.get_world_3d().direct_space_state.intersect_shape(_capsule, 1).is_empty(),
		"Initial shifting blocker has no physical collision")
	_check(tunnel.shift_maze(tunnel_start), "Tunnel maze shift was rejected at its control point")
	await physics_frame
	_check(tunnel.walkable(old_world), "Maze shift did not clear the old navigation blocker")
	_capsule.transform = Transform3D(Basis.IDENTITY, old_world)
	_check(tunnel.get_world_3d().direct_space_state.intersect_shape(_capsule, 1).is_empty(),
		"Maze shift left collision at its old location")
	var new_world: Vector3 = tunnel._shift_shape.global_position
	_check(not tunnel.walkable(new_world), "Maze shift did not block the new navigation cell")
	_capsule.transform = Transform3D(Basis.IDENTITY, new_world)
	_check(not tunnel.get_world_3d().direct_space_state.intersect_shape(_capsule, 1).is_empty(),
		"Maze shift blocker did not move its physical collision")
	for id: String in tunnel.stations:
		var station: Dictionary = tunnel.stations[id]
		var front: Vector3 = station.pos + station.face * 0.85
		front.y = 0.0
		_check_route(tunnel, tunnel_start, front, id + " after shift")
	tunnel.queue_free()
	await process_frame

	var hangar := World.new()
	root.add_child(hangar)
	hangar.build(5)
	await physics_frame
	await physics_frame
	_check(hangar.rooms.size() >= 40, "Hangar must have at least 40 traversable rooms; got %d" % hangar.rooms.size())
	var hangar_reachable := _bfs_rooms(hangar, Layout.spawn_cell(5))
	_check(hangar_reachable.size() == hangar.rooms.size(), "Hangar is disconnected")
	var hangar_start := hangar.spawn_for(5)
	_check_links(hangar)
	for spawn in [Vector3(42,0,56),Vector3(-42,0,14),Vector3(0,0,-28),Vector3(0,0,-42)]:
		_check(hangar.walkable(spawn),"Bad hangar patrol point %s" % spawn)
	var maze_path := hangar.route(hangar_start,hangar.hangar_shuttle_position())
	_check(maze_path.size()>650,"A shortcut bypasses the freight maze")
	var crossed_power := false
	for p:Vector3 in maze_path:
		if World.at(p)==hangar.stations.hangar_power.cell:
			crossed_power=true
	_check(crossed_power,"Shuttle reachable without crossing power station")
	print("hangar maze path samples=",maze_path.size())
	for id: String in ["hangar_power", "hangar_lure", "hangar_trap", "hangar_board"]:
		_check(hangar.stations.has(id), "Hangar station missing: " + id)
		if hangar.stations.has(id):
			var station: Dictionary = hangar.stations[id]
			var front: Vector3 = station.pos + station.face * 0.85
			front.y = 0.0
			_check_route(hangar, hangar_start, front, id, true)
	_check(hangar._hangar_shuttle_pos != Vector3.ZERO, "Visible shuttle platform is not built")
	_check(hangar.find_child("HangarShuttle", true, false) != null, "Recognizable shuttle mesh is missing")
	var arena := hangar.find_child("HangarArenaFloor", true, false) as MeshInstance3D
	_check(arena != null and arena.position.y < 0.0, "Hangar arena is missing a floor below the ship")
	_check(hangar.station_position("hangar_board") != Vector3.ZERO, "Hangar board station has no real position")
	_check(hangar.hangar_shuttle_position() == hangar._hangar_shuttle_pos, "Shuttle position API disagrees with its built platform")
	_check(hangar.get_node_or_null("GeneratedMap") != null, "Hangar geometry root missing")
	_check(hangar._floor_body.get_child_count() > 40, "Hangar floor does not have real collision surfaces")
	# The hangar has no shiftable walls: the maze is fixed freight, so the
	# request must be refused instead of silently doing nothing.
	_check(not hangar.shift_maze(hangar_start), "Hangar shift should be refused")
	_check_budget(hangar, "hangar")
	print("tunnel rooms=%d | hangar rooms=%d, stations=%d" % [tunnel_reachable.size(), hangar_reachable.size(), hangar.stations.size()])
	hangar.queue_free()
	await process_frame


func _run() -> void:
	await _test_combined_world()
	await _test_later_maps()
	print("ECHO21_WORLD_TEST: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures else 0)



