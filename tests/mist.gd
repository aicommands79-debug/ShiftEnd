extends SceneTree

const Startle := preload("res://scripts/startle.gd")
const Phase := preload("res://scripts/brood.gd").Phase
var failures := 0
var shots := false

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func snap(label: String) -> void:
	if not shots:
		return
	for frame in 4:
		await RenderingServer.frame_post_draw
	var dir := "res://evidence/current/fast/" if "--performance" in OS.get_cmdline_user_args() else "res://evidence/current/tests/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	check(root.get_texture().get_image().save_png(dir+label+".png")==OK,"save "+label)

func _run() -> void:
	shots = "--shots" in OS.get_cmdline_user_args()
	var app := preload("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await snap("menu")
	app.handle("solo")
	for i in 240:
		await physics_frame
		if app.stage=="active":
			break
	if app.stage!="active":
		quit(1)
		return
	var game = app.shift
	game.me.grace = 999
	game.preferences(.0024,true,"--performance" in OS.get_cmdline_user_args())
	for i in 18:
		await physics_frame
	await snap("bridge")
	game.set_process(false)
	for i in 6:
		var next: int = game._next_fuse()
		check(next>=0 and not game.taken.has(next),"reachable fuse %d" % i)
		game.taken[next] = true
	game.taken.clear()
	game._fuse_goal = -1
	var s: Startle = game.startle
	# Deterministic timing in tests only. Live sessions use a per-player RNG.
	s._rng.seed = 2791
	s._next_distance = 14.0
	s.rest = 0.0
	s.fired.clear()
	for i in 120:
		s.tick(.1,Vector3(i,0,16),Phase.PUMP,false,1.0)
	check(s.face==-1 and s.fired.is_empty(),"no hallucinations in combat")
	for i in 120:
		s.tick(.1,Vector3(i,0,16),Phase.DUEL,false,0)
	check(s.face==-1 and s.fired.is_empty(),"boss battle protected")
	s.tick(65,Vector3.ZERO,Phase.PUMP,false,0)
	s.tick(65,Vector3.ZERO,Phase.PUMP,false,0)
	check(s.face==-1,"waiting and teleports don't trigger events")
	var order: Array[int] = []
	var delays: Array[float] = []
	var pos := Vector3.ZERO
	for pass_id in 8:
		for i in 60:
			pos.x += 1.0
			s.tick(.2,pos,Phase.HUNT,false,0)
			if s.face >= 0:
				break
		check(s.face >= 0 and s.face not in order,"unique draw %d" % pass_id)
		if s.face < 0:
			break
		order.append(s.face)
		check(s.rest >= 26 and s.rest <= 58,"rest range")
		delays.append(s.rest)
		for i in 24:
			s.tick(.033,pos,Phase.HUNT,false,0)
			if shots:
				await RenderingServer.frame_post_draw
			if s.impact:
				break
		check(s.impact and s._image.visible,"impact")
		await snap("impact_%d" % s.face)
		for i in 32:
			s.tick(.033,pos,Phase.HUNT,false,0)
		check(s.face==-1 and not s._image.visible,"clear overlay")
		s.tick(5.0,pos,Phase.PUMP,true,0)
		check(s.face==-1,"cooldown")
		s.tick(60,pos,Phase.HUNT,false,0)
	check(s.fired.size()==8,"all eight encounters")
	check(delays.max()!=delays.min(),"cooldown varies")
	if order.size()==8:
		check(s._draw()!=order.back(),"no back-to-back at shuffle boundary")
	print("Draw order ",order,", varied rest ",delays)
	var monitor_misses := 0
	var monitor_hits := 0
	for trial in 24:
		s.rest = 0
		s.tick(.01,pos,Phase.PUMP,true,0)
		check(s.face==-1,"no instant CCTV jump")
		s.tick(5,pos,Phase.PUMP,true,0)
		if s.face >= 0:
			monitor_hits += 1
		else:
			monitor_misses += 1
		s.tick(.01,pos,Phase.PUMP,false,0)
		check(s.face==-1,"leaving feed cancels")
	check(monitor_hits>0 and monitor_misses>0,"CCTV is probabilistic")
	s._trigger("passage",Startle.Face.LISTENER)
	game.lock(true)
	check(s.face==-1,"pause cancels")
	game.lock(false)
	s.fired.clear()
	s.rest = 0
	s._next_distance = .5
	game.preferences(.0024,true,false,Startle.Intensity.OFF)
	s.tick(.1,pos+Vector3.RIGHT,Phase.PUMP,false,.0)
	check(s.face==-1 and s.fired.is_empty(),"disabled mode")
	game.preferences(.0024,true,false,Startle.Intensity.REDUCED)
	s.tick(.1,pos,Phase.PUMP,false,.0)
	for i in 20:
		s.tick(.033,pos,Phase.PUMP,false,0)
		if s.impact:
			break
	check(s.impact and s._shade.modulate.a<.3 and s._lens.rotation.z==0,"reduced mode")
	s.tick(.01,Vector3(0,0,16),Phase.PUMP,false,.92)
	check(s.face==-1 and not s._shade.visible,"danger interrupts an active scare")
	game.preferences(.0024,true,"--performance" in OS.get_cmdline_user_args())
	game.set_process(true)
	if shots:
		game.me.position = Vector3(-104,.05,-18)
		for i in 24:
			await physics_frame
		await snap("ballast_lane")
	app.handle("leave")
	app._ambience.stop()
	await create_timer(.35).timeout
	print("Mist checks completed, failures=",failures)
	quit(1 if failures else 0)
