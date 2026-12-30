extends SceneTree
const Brood := preload("res://scripts/brood.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)
	else:
		print("PASS ", label)

func shot(label: String) -> void:
	if DisplayServer.get_name()=="headless":
		return
	for i in 5:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/v15-"+label+".png")

func _run() -> void:
	var app := preload("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	# A hidden render window can receive a mobile focus-loss pause.
	var resume_on_focus_loss := func():
		if is_instance_valid(app) and app.menu.page=="pause":
			app.handle("resume")
	process_frame.connect(resume_on_focus_loss)
	app.menu._choose("solo")
	check(app.menu.page=="briefing" and not app.shift,"briefing before game")
	app.menu.briefing("solo",true)
	await shot("intro")
	app.menu._screen.get_child(-3).pressed.emit()
	for i in 300:
		await physics_frame
		if app.stage == "active":
			break
	if app.stage != "active":
		quit(1)
		return
	for i in 30:
		await physics_frame
	var g = app.shift
	var p = g.me
	var h = g.hud
	check(p.health==100 and p.headlight.visible,"helmet at spawn")
	await shot("start")
	for i in 3000:
		h._update_ghost(.2,g.guide)
	check(h._ghost_pos.is_finite() and h._ghost_color()==h.ROUTE,"ten minutes of continuous guidance")
	p.position = Vector3(0,0,-1.2)
	p._aim = Vector2(0,-.04)
	for i in 90:
		await physics_frame
		if g.target==18 and g.arrived and g._focus.visible:
			break
	check(g.arrived and g.target==18 and g.guide.y>g.items[18].use.y and g._focus.visible,"recorder beacon stays on target")
	await shot("target")
	g.hunters.set_physics_process(false)
	g.set_physics_process(false)
	g.brood.record_left = 0
	var bug = g.brood.pack[0]
	bug.transition(Brood.Mode.CHASE)
	bug.position = p.position+Vector3.BACK*9.
	g.rear = g.hunters.rear_distance(p)
	check(h._ghost_color()==h.CAUTION,"distant rear warning")
	bug.position = p.position+Vector3.BACK*3.
	g.rear = g.hunters.rear_distance(p)
	check(h._ghost_color()==h.URGENT,"urgent rear warning")
	await shot("rear")
	bug.position = p.position+Vector3.FORWARD*1.
	check(not is_finite(g.hunters.rear_distance(p)),"no front false alarm")
	bug.transition(Brood.Mode.STUNNED)
	check(not is_finite(g.hunters.rear_distance(p)),"no stunned warning")
	bug.transition(Brood.Mode.DORMANT)
	g.brood._stage(Brood.Phase.HUNT)
	p.grace = 0.
	g.damage_operator(p.pid)
	check(p.health==50,"hunter damage")
	check(g.items.filter(func(d): return d.kind=="medkit").size()==4,"four kits")
	check(g.items.filter(func(d): return d.kind=="battery").size()==8,"eight cells")
	var kit := 7
	p.position = g.items[kit].use+Vector3.BACK*1.65
	p.position.y = .02
	p._aim = Vector2(0,-.35)
	for i in 15:
		await physics_frame
	g.target = g.find_target(p)
	check(g.target==kit,"medkit reachable")
	g.rear = INF
	g._guide()
	await shot("kit")
	p.health = 100
	g.command("use")
	check(not g.taken.has(kit),"no waste at full health")
	g.elapsed += 1.
	p.health = 50
	g.command("use")
	check(p.health==65 and g.taken.has(kit) and not g.models[kit].visible,"50 plus 15 equals 65")
	check(g.world.shelters.all(func(d): return d.get("room",false)==(d.pos.y<=0)),"rooms only on lower and mid decks")
	check(g.haunt.mark(p),"reachable shelter")
	var key: int = p.marked
	if key<0:
		quit(1)
		return
	var room: Dictionary = g.items[key]
	p.position = room.door+Vector3.BACK.rotated(Vector3.UP,room.yaw)*1.2
	p._aim = Vector2(room.yaw,-.07)
	g.rear = 3.
	g._guide()
	for i in 18:
		await physics_frame
	g.target = g.find_target(p)
	check(g.target==key and g.arrived and h._ghost_color()==Color.WHITE and g._focus.visible,"white overrides red at shelter")
	await shot("white")
	g.haunt.supplies[key] = 1
	g.elapsed += 1.
	g.command("use")
	check(p.shelter==key and p.health==80 and not g.haunt.infested(key),"safe room with first aid")
	g.haunt._search_room(p,key)
	check(p.health==80,"no repeated loot")
	g.haunt.supplies[key] = 3
	p.cells = 4
	g.haunt._search_room(p,key)
	check(g.haunt.supplies[key]==3 and p.cells==4,"full belt leaves battery for team")
	await shot("inside")
	if p.shelter>=0:
		g.haunt.leave(p)
	p.health = 65
	for i in 2:
		p.grace = 0
		g.brood._injure(p)
	check(p.health==1 and p.hp_state==0,"kit buys an extra skitter hit")
	p.wound = .01
	for i in 4:
		await physics_frame
	check(p.health==50,"partial recovery after evasion")
	app.handle("leave")
	app._ambience.stop()
	process_frame.disconnect(resume_on_focus_loss)
	app.queue_free()
	await create_timer(.8).timeout
	print("Guide checks completed, failures=",failures)
	quit(0 if failures==0 else 1)
