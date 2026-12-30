extends SceneTree
## godot --headless --path . --script res://tools/environment_check.gd -- --bake
## Omit --bake to validate the checked-in NavigationMesh files without rewriting them.
## Each deck is baked into its own NavigationMesh. Ramps and hatches are separate NavigationLink3D nodes.

const Bunker := preload("res://scripts/bunker.gd")
const Level := preload("res://scenes/bunker.tscn")
const Layout := preload("res://scripts/deck_layout.gd")
var world: Bunker
var failed: int = 0
var checked: int = 0


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	NavigationServer3D.map_set_use_async_iterations(root.world_3d.navigation_map, false)
	world = Level.instantiate() as Bunker
	root.add_child(world)
	if "--bake" in OS.get_cmdline_user_args():
		_rebuild()
		for frame in 4:
			await physics_frame
	for deck: int in [-1,0,1]:
		if world.regions[deck].navigation_mesh == null:
			push_error("Deck %d needs a navigation bake." % deck)
			failed += 1
	if failed:
		print("Navigation resources missing.")
		quit(1)
		return
	for frame in 30:
		await physics_frame
	var map := world.get_world_3d().navigation_map
	for frame in 30:
		await physics_frame
		if NavigationServer3D.map_get_iteration_id(map) == 1:
			continue
		var ready := true
		for deck: int in [-1,0,1]:
			var probe := Vector3(24, deck * Layout.STEP, -32)
			if not NavigationServer3D.map_get_closest_point_owner(map, probe).is_valid() or NavigationServer3D.map_get_closest_point(map, probe).distance_to(probe) > 3.0:
				ready = false
		if ready:
			break
	var closed_path := NavigationServer3D.map_get_path(map, world.spawns[0], world.NEST, true)
	_require(closed_path.is_empty() or closed_path[-1].distance_to(world.NEST)>10.0,"sealed nest unreachable")
	world.open_seal()
	NavigationServer3D.map_force_update(map)
	for i in 4:
		await physics_frame
	for deck: int in [-1,0,1]:
		for cell: Vector2i in world.deck_cells[deck]:
			var center := Vector3(cell.x * 8, deck * Layout.STEP, cell.y * 8)
			# Upper shaft cells leave a physical two-metre hole. Check the grate beside it.
			if world._shaft_tops.has(center):
				center.x += 2.75
			_check(map, center, 0.83, "deck %d bay" % deck)
	for cell: Vector2i in world.map_cells:
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			if world.map_cells.has(cell + step):
				var target := Vector3(cell.x * 8 + step.x * 4, 0, cell.y * 8 + step.y * 4)
				if target == world.SEAL:
					_check(map,world.NEST,.83,"open shutter")
					continue
				if target == Vector3(0,0,-4):
					# The power console divides this opening into two aisles.
					_check(map,target+Vector3.RIGHT*2.8,0.83,"east aisle")
					_check(map,target+Vector3.LEFT*2.8,0.83,"west aisle")
				else:
					_check(map, target, 0.83, "doorway")
	var counts := [0,0,0]
	for cabinet: Dictionary in world.shelters:
		counts[world.deck_at(cabinet.pos)+1] += 1
		_check(map,cabinet.door,.72,"refuge")
	print("Shelters (lower / mid / upper): ",counts)
	_require(counts.min()>0,"Every deck has refuges")
	for p in world.spawns:
		_check(map, p, 0.49, "player")
	for p in world.nests:
		_check(map, p, 0.49, "entity")
	for p in world.patrol_points:
		_check(map, p, 0.73, "patrol")
	for item in world.items:
		var pos: Vector3 = item.use
		var reach := Vector3(pos.x, item.pos.y, pos.z)
		if item.kind in ["generator", "terminal", "gate", "relay", "locker", "seal"]:
			reach += Vector3.BACK.rotated(Vector3.UP, item.yaw) * 1.0
		_check(map, reach, 1.48 if item.kind in ["fuse", "battery", "medkit", "ammo_box", "arc_cutter", "light_surge"] else 0.65, item.kind)
	var links := world.find_children("*","NavigationLink3D",true,false)
	var ramps := 0
	var drops := 0
	var open_drops := 0
	for node: Node in links:
		var link := node as NavigationLink3D
		if link.bidirectional:
			ramps += 1
		else:
			drops += 1
			if link.enabled:
				open_drops += 1
	var expected_ramps: int = world.ramps.size() + 1 # incl. quarantine door
	var expected_drops: int = world.hatches.size()
	_require(ramps == expected_ramps and drops == expected_drops, "navigation links %d ramps, %d drops" % [ramps,drops])
	_require(open_drops == 2, "two hatches start open, %d found" % open_drops)
	_require(world.ramps.all(func(ramp: Dictionary) -> bool: return ramp.link is NavigationLink3D and ramp.link.enabled), "ramp links enabled")
	# One-way hatch routes must appear only after the required valve or breaker opens them.
	world.activate_system(1)
	NavigationServer3D.map_force_update(map)
	world.activate_system(2)
	NavigationServer3D.map_force_update(map)
	var open_after := 0
	for hatch: Dictionary in world.hatches:
		if hatch.link.enabled:
			open_after += 1
	_require(open_after == expected_drops, "valve and breaker open every hatch")
	for hatch: Dictionary in world.hatches:
		var top: Vector3 = hatch.pos
		var bottom: Vector3 = top + Vector3.DOWN * Layout.STEP
		_check(map, bottom, 0.83, "hatch landing")
	print("Navigation %d checks, %d failed, %d bays (%d mid, %d lower, %d upper), polygons mid %d / lower %d / upper %d." % [
		checked, failed, world.deck_cells[0].size()+world.deck_cells[-1].size()+world.deck_cells[1].size(), world.deck_cells[0].size(), world.deck_cells[-1].size(), world.deck_cells[1].size(),
		world.regions[0].navigation_mesh.get_polygon_count(),
		world.regions[-1].navigation_mesh.get_polygon_count(),
		world.regions[1].navigation_mesh.get_polygon_count()])
	if "--shots" in OS.get_cmdline_user_args():
		await _capture()
	quit(1 if failed else 0)


func _require(ok: bool, label: String) -> void:
	checked += 1
	if not ok:
		print("Navigation failure: ", label)
		failed += 1


func _rebuild() -> void:
	var floors: Dictionary = {-1:[],0:[],1:[]}
	var obstacles: Dictionary = {-1:[],0:[],1:[]}
	for child: Node in world.get_node("Static").get_children():
		var collider := child as CollisionShape3D
		var shape := collider.shape as BoxShape3D
		if shape == null:
			continue
		var role := str(collider.get_meta("role","obstacle"))
		if role in ["ramp","cover","shaft"]:
			continue
		var deck := int(collider.get_meta("deck",0))
		if not floors.has(deck):
			continue
		var size := shape.size
		if role == "floor":
			floors[deck].append([collider.position + Vector3.UP * size.y * 0.5, size])
		elif collider.position.y >= deck * Layout.STEP - 0.02:
			obstacles[deck].append([collider.position, size])
	for deck: int in [-1,0,1]:
		var geo := NavigationMeshSourceGeometryData3D.new()
		for piece: Array in floors[deck]:
			var top: Vector3 = piece[0]
			var size: Vector3 = piece[1]
			var x := size.x * 0.5
			var z := size.z * 0.5
			var a := top + Vector3(-x, 0, -z)
			var b := top + Vector3(x, 0, -z)
			var c := top + Vector3(x, 0, z)
			var d := top + Vector3(-x, 0, z)
			geo.add_faces(PackedVector3Array([a, b, c, c, d, a]), Transform3D.IDENTITY)
		for piece: Array in obstacles[deck]:
			var p: Vector3 = piece[0] - Vector3.UP * (deck * Layout.STEP)
			var size: Vector3 = piece[1]
			var x := size.x * 0.5
			var z := size.z * 0.5
			p.y = 0.0
			var contour := PackedVector3Array([
				p + Vector3(-x, 0, -z), p + Vector3(x, 0, -z),
				p + Vector3(x, 0, z), p + Vector3(-x, 0, z)])
			geo.add_projected_obstruction(contour, -0.25, size.y + 0.5, false)
		var nav := NavigationMesh.new()
		nav.agent_radius = 0.5
		nav.agent_height = 2.0
		nav.cell_size = 0.25
		nav.cell_height = 0.25
		nav.agent_max_climb = 0.25
		nav.agent_max_slope = 42.0
		nav.region_min_size = 3.0
		nav.edge_max_error = 1.0
		nav.edge_max_length = 6.0
		NavigationServer3D.bake_from_source_geometry_data(nav, geo)
		# Recast rounds upward by whole height cells. Place the slab on its deck plane.
		var vertices := nav.get_vertices()
		for i: int in vertices.size():
			vertices[i].y = deck * Layout.STEP
		nav.set_vertices(vertices)
		world.regions[deck].navigation_mesh = nav
		var path: String = Layout.NAV[deck]
		var result := ResourceSaver.save(nav, path, ResourceSaver.FLAG_COMPRESS)
		if result != OK:
			push_error("Bake could not be saved: %s %d" % [path, result])
			failed += 1
		print("Deck %d baked: %d floors, %d obstacles, %d polygons." % [deck, floors[deck].size(), obstacles[deck].size(), nav.get_polygon_count()])


func _check(map: RID, p: Vector3, tolerance: float, label: String) -> void:
	var path := NavigationServer3D.map_get_path(map, world.spawns[0], p, true)
	checked += 1
	if path.is_empty() or path[-1].distance_to(p) > tolerance:
		print("Navigation failure: ", label, " ", p, " nearest ", path[-1] if path.size() else "empty")
		failed += 1


func _capture() -> void:
	var camera := Camera3D.new()
	world.add_child(camera)
	camera.current = true
	var poses: Array[Transform3D] = [Transform3D(Basis.IDENTITY, world.spawns[0] + Vector3.UP * 1.65)]
	poses.append_array(world.cameras)
	for i in poses.size():
		camera.transform = poses[i]
		for frame in 4:
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://bay_%d.png" % i)
