extends SceneTree
## Reproducible in-engine portraits, using the actual first-person camera and actors.
## Freeze navigation for staging. Keep the production lighting, rigs, HUD and post effects.
const Actor := preload("res://scripts/ai/hunter.gd")
const Phase := preload("res://scripts/brood.gd").Phase
var app
var game
var dir := "res://evidence/current/"
var args := OS.get_cmdline_user_args()
var failed := 0
const Startle := preload("res://scripts/startle.gd")
const K := preload("res://ui/kit.gd")
const NAMES := ["TAKLİTÇİ","KÖR AVCI","GÖZETLEYİCİ","KIRICI","GÖVDE SÜRÜNGENİ","PAS ZALİMİ","SKITTER","MATRIARCH"]
const FACES := [Startle.Face.MIMIC,Startle.Face.LISTENER,Startle.Face.WATCHER,Startle.Face.BREACHER,
	Startle.Face.CRAWLER,Startle.Face.BRUTE,Startle.Face.INSECT,Startle.Face.QUEEN]
var cut: ColorRect
var slate: Control
var title: Label
var chapter: Label
var movie := false
const POSES := [
	# Player on deck, distance, height to aim at, camera yaw, creature yaw offset.
	[Vector3(-80,0,-28),2.37,1.26,0.0,.26],
	[Vector3(104,0,21),2.25,1.06,PI,-.24],
	[Vector3(-48,6,-64),1.89,2.57,PI/2,.16],
	[Vector3(0,0,-58),2.47,1.35,0.0,-.29],
	[Vector3(54,-6,-32),1.95,.84,-PI/2,.32],
	[Vector3(-59,-6,48),2.54,1.32,-PI/2,.19],
	[Vector3(-104,0,-21),1.48,.43,0.0,-.26],
	[Vector3(0,0,85),3.28,1.87,PI,-.17],
]

func _initialize() -> void:
	call_deferred("_run")

func frames(count: int) -> void:
	for i in count:
		await RenderingServer.frame_post_draw

func snap(id: String) -> void:
	if root.get_texture().get_image().save_png(dir+id+".png")!=OK:
		failed += 1

func _run() -> void:
	if "--before" in args:
		dir += "before/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	app = preload("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	movie = "--reel" in args
	if movie:
		cut = ColorRect.new()
		slate = Control.new()
		var film := CanvasLayer.new()
		film.layer = 36
		root.add_child(film)
		film.add_child(slate)
		slate.position = Vector2(45,518)
		K.box(slate,Rect2(0,0,400,103),Color("060d10e8"))
		K.box(slate,Rect2(0,0,5,103),K.AMBER)
		chapter = K.label(slate,Rect2(22,7,355,32),"",K.MONO,18,K.AMBER)
		title = K.label(slate,Rect2(20,36,370,58),"",K.HEAD,44)
		slate.hide()
		film.add_child(cut)
		cut.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cut.color = Color.BLACK
		AudioServer.set_bus_volume_db(0,linear_to_db(.84))
		await frames(3)
	elif "--after" in args:
		app.menu.settings()
		await frames(6)
		snap("settings")
		app.menu.home()
	app.handle("solo")
	for i in 240:
		await physics_frame
		if app.stage=="active":
			break
	if app.stage!="active":
		quit(1)
		return
	game = app.shift
	game.preferences(.0024,true,false)
	game.me.grace = 999
	game.hunters.set_physics_process(false)
	game.set_physics_process(false)
	game.brood.record_left = 0.0
	game.brood.phase = Phase.HUNT
	for actor in game.hunters.actors:
		actor.transition(Actor.Mode.DORMANT)
	await frames(10)
	for i in POSES.size():
		await portrait(i)
	print("Captured eight rigs, failures=",failed)
	await frames(18)
	app.handle("leave")
	app._ambience.stop()
	app._ambience.stream = null
	await create_timer(.45).timeout
	await frames(10)
	quit(1 if failed else 0)

func portrait(kind: int) -> void:
	var actor: Actor = game.hunters.actors.filter(func(a): return a.kind==kind)[0]
	var row: Array = POSES[kind]
	var eye: Vector3 = row[0]
	var here := eye+Vector3.FORWARD.rotated(Vector3.UP,row[3])*float(row[1])
	game.set_process(true)
	if movie:
		chapter.text = "USV-04    /    %02d  /  08" % (kind+1)
		title.text = NAMES[kind]
	game.me.position = eye+Vector3.UP*.01
	game.me._aim = Vector2(row[3],atan2(row[2]-1.62,row[1]))
	game.me.weapon = 0
	game.me.ammo = 12
	game.me.lit = true
	game.brood.phase = Phase.DUEL if kind==Actor.Kind.MATRIARCH else Phase.HUNT
	game._guide()
	game.startle.rest = 999
	actor.position = here+Vector3.UP*actor.hover
	actor.rotation.y = row[3]+PI+row[4]
	actor.transition(Actor.Mode.STALK if kind!=Actor.Kind.MIMIC else Actor.Mode.CHASE)
	actor.velocity = 0.0
	if movie:
		await frames(3)
		slate.show()
		for frame in 13:
			cut.color.a = 1.0-smoothstep(0,12,frame)
			await frames(1)
		await frames(29)
	else:
		await frames(24)
	snap(Actor.FILES[kind])
	if "--before" not in args:
		# The montage pairs each hunter with its independent hallucination.
		# Ignore normal combat/cooldown checks only in this recording harness.
		if movie:
			await frames(17)
			slate.hide()
		game.set_process(false)
		var s: Startle = game.startle
		s._trigger("take_%d"%kind,FACES[kind])
		var shot: Array = Startle.SHOTS[FACES[kind]]
		var peak := ceili((float(shot[4])+float(shot[5]))*30.0/s._speed)
		for frame in 44:
			s._animate(1.0/30.0)
			await frames(1)
			if frame == peak:
				snap(Actor.FILES[kind]+"_impact")
			if s.face < 0:
				break
		if s.face!=-1:
			failed += 1
			s.cancel()
		if movie:
			for frame in 12:
				cut.color.a = smoothstep(0,11,frame)
				await frames(1)
			await frames(5)
	actor.transition(Actor.Mode.DORMANT)
