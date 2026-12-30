extends SceneTree

const Touch := preload("res://ui/touch.gd")
const Brood := preload("res://scripts/brood.gd")
var failures := 0
var shots := false

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, msg: String) -> void:
	if not ok:
		failures += 1
		push_error(msg)

func snap(label: String) -> void:
	if shots:
		for i in 3:
			await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/touch_"+label+".png")==OK,label)

func finger(index: int, pos: Vector2, pressed: bool=true, canceled: bool=false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = pos
	event.pressed = pressed
	event.canceled = canceled
	root.push_input(event,true)

func drag(index: int, pos: Vector2, delta: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = pos
	event.relative = delta
	root.push_input(event,true)

func tap(pos: Vector2) -> void:
	finger(7,pos)
	finger(7,pos,false)

func _run() -> void:
	shots = "--shots" in OS.get_cmdline_user_args()
	if "--touch" not in OS.get_cmdline_user_args():
		push_error("Run with -- --touch [--shots]")
		quit(1)
		return
	var app := preload("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await snap("menu")
	check(app.menu.mobile and app.menu.performance,"default mobile mode")
	app.menu.settings()
	app.menu.licenses()
	await snap("licenses")
	app._back()
	check(app.menu.page=="settings","licenses return")
	app._back()
	check(app.menu.page=="home","settings return")
	app.handle("solo")
	for i in 240:
		await physics_frame
		if app.stage=="active":
			break
	if app.stage!="active":
		quit(1)
		return
	var game = app.shift
	var me = game.me
	var pad: Touch = app.touch
	for i in 6:
		await physics_frame
	await snap("spawn")
	var origin: Vector3 = me.position
	finger(0,Touch.STICK)
	drag(0,Touch.STICK-Vector2(0,127),Vector2(0,-127))
	finger(1,Vector2(850,460))
	drag(1,Vector2(910,425),Vector2(60,-35))
	finger(2,pad._buttons.use.get_center())
	for i in 4:
		await physics_frame
	check(me.touch_run and me.sprinting and me._axis.y<-.9 and me.position.distance_to(origin)>.01,"drag sprint")
	check(me.holding and me._aim.x<-.1 and me._aim.y>.1,"simultaneous hold + aim")
	finger(2,Vector2.ZERO,false)
	finger(1,Vector2.ZERO,false)
	await physics_frame
	check(not me.holding and me.touch_run,"release unrelated finger")
	finger(0,Vector2.ZERO,false,true)
	check(me.touch_axis==Vector2.ZERO and not me.touch_run,"cancel stick")
	tap(pad._buttons.low.get_center())
	check(me.touch_low,"crouch")
	tap(Touch.LOG.get_center())
	check(pad.log_open and game.hud.touch_log,"log")
	tap(Touch.LOG.get_center())
	check(not pad.log_open,"dismiss log")
	tap(pad._buttons.light.get_center())
	check(not me.lit,"lamp")
	finger(1,Touch.STICK)
	finger(2,pad._buttons.use.get_center())
	tap(Touch.PAUSE.get_center())
	check(paused and app.menu.page=="pause" and not me.touch_use and pad._roles.is_empty(),"pause cancels pointers")
	await snap("pause")
	app.menu.settings()
	await snap("settings")
	app._back()
	app._back()
	check(not paused and not game.locked,"resume")
	me.position = game.items[game.TERMINAL].use + Vector3(0,-.5,1.2)
	game._feed(0)
	await process_frame
	await process_frame
	tap(pad._buttons.next.get_center())
	check(game.feed==1,"CCTV next")
	tap(pad._buttons.previous.get_center())
	check(game.feed==0,"CCTV previous")
	await snap("camera")
	tap(pad._buttons.close.get_center())
	check(game.feed==-1,"close feed")
	game.set_physics_process(false)
	var ally = app._operator({"id":2,"nick":"Crew","tint":Color.CYAN,"start":me.position+Vector3(.75,0,0)})
	app.squad.add_child(ally)
	ally.hp_state = 1
	finger(5,pad._buttons.use.get_center())
	await physics_frame
	await physics_frame
	game._work(me,1.3)
	check(me.progress>.45 and ally.hp_state==1,"revive hold")
	game._work(me,1.4)
	check(ally.hp_state==0,"revive completed")
	finger(5,Vector2.ZERO,false)
	me.hp_state = 2
	await process_frame
	await process_frame
	tap(pad._buttons.cycle.get_center())
	check(game._spectator==0 and game._watch.current,"cycle survivor")
	me.hp_state = 0
	me.camera.make_current()
	me._rig.visible = false
	ally.free()
	me.position = origin
	me._aim = Vector2.ZERO
	me.lit = true
	game.brood.phase = Brood.Phase.HUNT
	game.target = -1
	game._guide()
	game.brood.record_left = 0
	me.weapon = 0
	me.equip(me.Slot.RIVETER)
	me.ammo = 20
	me.has_cutter = true
	me.echo_ammo = 6
	me.chitin = 1
	game.surge_state = 1
	await process_frame
	await process_frame
	tap(pad._buttons.slot0.get_center())
	check(me.hand==0 and me.lit,"touch lamp slot")
	tap(pad._buttons.slot1.get_center())
	for i in 3:
		await physics_frame
	check(me.hand==1 and not me.lit and me._wrench.visible and not me._torch.visible,"touch wrench slot hides lamp")
	tap(pad._buttons.slot2.get_center())
	for i in 3:
		await physics_frame
	check(me.hand==2 and me._rivet_vm.visible and not me._wrench.visible and not me._torch.visible,"touch riveter slot")
	finger(3,pad._buttons.fire.get_center())
	check(me.ammo==19,"fire command")
	var aim: Vector2 = me._aim
	drag(3,Vector2(1270,600),Vector2(-41,33))
	check(aim.distance_to(me._aim)>.1,"aim while firing")
	finger(3,Vector2.ZERO,false)
	tap(pad._buttons.slot3.get_center())
	check(me.weapon==1,"swap cutter")
	for i in 10:
		await physics_frame
	await snap("armed")
	app._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(paused and app.menu.page=="pause","suspend pauses solo")
	app._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(not paused,"back resumes")
	app.handle("leave")
	app._ambience.stop()
	await create_timer(.2).timeout
	print("Touch checks complete, failures=",failures)
	quit(1 if failures else 0)
