extends SceneTree
var failed := 0
func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ",label)
	if not ok:
		failed += 1

func run() -> void:
	var app := preload("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	app.handle("solo")
	for i in 100:
		await physics_frame
	var g = app.shift
	var p = g.me
	p.grace = 999
	var world = g.world
	check(world.desks.size()==6 and world.desks.filter(func(d): return d.kind=="purge").size()==1,"one power room")
	for desk in world.desks:
		var front := Vector3.BACK.rotated(Vector3.UP,desk.yaw)
		var at: Vector3 = desk.pos+front*2.4
		var route := NavigationServer3D.map_get_path(g.get_world_3d().navigation_map,world.spawns[0],at,true)
		check(not route.is_empty() and route[-1].distance_to(at)<.6,"reachable "+str(at))
		p.position = desk.pos+front*6.65+Vector3.UP*.03
		p._aim = Vector2(desk.yaw,-.07)
		for i in 4:
			await physics_frame
		var hit = p.move_and_collide(-front*4.25)
		check(p.position.distance_to(at)<.2,"walk through doorway")
		for i in 6:
			await physics_frame
		check(g.target>=0 and g.items[g.target]==desk,"panel targeted")
		if desk.kind=="monitor":
			g.command("use")
			for i in 5:
				await physics_frame
			check(g.feed==0,"local CCTV stays open")
			g._feed(1)
			g.close_feed()
			check(p.camera.current and not p.blocked,"movement restored")
		else:
			p.cells = 3
			g.command("use")
			check(p.cells==3 and world.restored<0,"reject partial charge")
			var point: Vector3 = [Vector3.ZERO,Vector3(-32,0,0),Vector3(32,0,0),Vector3(0,0,24),Vector3(56,-6,-32),Vector3(-56,-6,48)][g.purge_zone]
			var bug = g.brood.pack[0]
			g.brood._wake(bug,point,p.position)
			var other = g.brood.pack[1]
			g.brood._wake(other,Vector3.ZERO if g.purge_zone else Vector3(32,0,0),p.position)
			g.elapsed += 1
			p.cells = 4
			g.command("use")
			check(p.cells==0 and world.restored==g.purge_zone and bug.hp==0 and other.hp>0,"regional purge")
			p.cells = 4
			g.elapsed += 1
			g.command("use")
			check(p.cells==4,"single use")
	app.handle("leave")
	app._ambience.stop()
	await create_timer(.25).timeout
	print("Room failures=",failed)
	quit(1 if failed else 0)
