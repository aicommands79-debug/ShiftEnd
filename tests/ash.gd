extends SceneTree
const Operator := preload("res://scripts/operator.gd")
const Phase := preload("res://scripts/brood.gd").Phase
const Startle := preload("res://scripts/startle.gd")
var failed := 0
var shots := false
var game
var p: Operator
var app

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool,msg: String) -> void:
	print("PASS " if ok else "FAIL ",msg)
	if not ok:
		failed += 1

func frames(n:int) -> void:
	for i in n:
		await physics_frame

func snap(label:String) -> void:
	if not shots:
		return
	for i in 4:
		await RenderingServer.frame_post_draw
	var dest := "res://evidence/ash/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dest))
	check(root.get_texture().get_image().save_png(dest+label+".png")==OK,label)

func begin() -> void:
	app.handle("solo")
	for i in 300:
		await physics_frame
		if app.stage=="active":
			break
	game = app.shift
	p = game.me
	p.grace = 1000
	game.preferences(.0024,true,app.menu.mobile,0)
	game.brood.record_left = 0
	game.haunt.rng.seed = 45
	await frames(30)

func approach(index:int) -> void:
	var box: Dictionary = game.items[index]
	var forward := Vector3.BACK.rotated(Vector3.UP,box.yaw)
	p.position = box.door+Vector3.UP*.03+forward*1.3
	p._aim = Vector2(box.yaw,-.08)
	await frames(13)
	check(game.find_target(p)==index,"reachable locker interaction")

func _run() -> void:
	shots = "--shots" in OS.get_cmdline_user_args()
	app = preload("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await begin()
	await snap("bridge")
	var spawn_pos := p.position
	var spawn_aim := p._aim
	for spot: Array in [[Vector3(-27,0.03,0),PI/2,"cargo"],[Vector3(27,0.03,0),-PI/2,"engine"],[Vector3(-1.5,0.03,18),2.78,"pumps"]]:
		p.position = spot[0]
		p._aim = Vector2(spot[1],-.04)
		await frames(18)
		await snap(spot[2])
	p.position = spawn_pos
	p._aim = spawn_aim
	await frames(8)
	game.command("slot1")
	await frames(3)
	check(p.hand==1 and not p.lit and not p._torch.visible and p._wrench.visible,"wrench replaces flashlight")
	game.command("fire")
	check(p.swing>0 and p.stamina<100,"wrench swing")
	game.command("slot2")
	check(p.hand==1,"locked slot unavailable")
	game.brood._stage(Phase.HUNT)
	await frames(8)
	check(p.hand==2 and p._rivet_vm.visible and not p._torch.visible and not p.lit,"riveter in one hand")
	await snap("weapon")
	game.command("light")
	await frames(8)
	check(p.lit and p.hand==0 and not p._rivet_vm.visible,"light stows weapon")
	var ammo := p.ammo
	game.command("echo")
	game.command("fire")
	check(ammo==p.ammo and p.flash_cd>0,"lamp cannot fire weapon")
	var h = game.haunt
	check(h.mark(p),"Mourner found a path")
	var key := p.marked
	if key<0:
		quit(1)
		return
	await frames(9)
	await snap("warning")
	p.marked = -1
	p.warning = 0
	await approach(key)
	game.command("slot1")
	await frames(15)
	await snap("wrench")
	game.command("slot0")
	await frames(12)
	await snap("locker")
	p.marked = key
	p.warning = 2.
	h.checked[key] = false
	game.command("slot3")
	game.elapsed += 1.
	game.command("fire")
	check(p.probing() and h.listened.get(key,true)==false,"probe reads safe locker")
	await frames(4)
	await snap("probe")
	game.command("slot0")
	game.command("use")
	await frames(12)
	check(p.shelter==key and not p.lit and h.vent.current,"shelter and vent camera")
	game.command("slot2")
	game.command("fire")
	check(p.hand==0 and not p.lit and p.ammo==ammo,"hidden player cannot shoot")
	p.grace = 0
	game.catch_operator(p.pid)
	check(p.hp_state==0 and game.brood._nearest(p.position)==null,"normal enemies lose target")
	p.warning = -2.56
	await frames(5)
	await snap("inside")
	p.warning = -6.1
	await frames(3)
	check(p.marked<0 and p.hp_state==0,"waiting dismisses visitor")
	game.elapsed += .6
	game.command("use")
	await frames(6)
	check(p.shelter<0 and p.camera.current,"exit restores player camera")
	game.elapsed += .6
	# Slot 4 keeps the locker listening function after the Arc Cutter is acquired.
	p.has_cutter = true
	game.has_cutter_squad = true
	p.weapon = 0
	p.equip(Operator.Slot.CUTTER)
	await frames(4)
	check(not p.probing() and p.hand==Operator.Slot.CUTTER and p._cutter_vm.visible and not p._probe.visible and not p._torch.visible,"cutter replaces probe in slot four")
	h.checked.erase(key)
	h.listened.erase(key)
	await approach(key)
	check(game.prompt().begins_with("LISTEN"),"cutter prompt offers locker check")
	await frames(4)
	await snap("cutter")
	var belt_ammo := p.ammo
	game.command("fire")
	await frames(3)
	check(h.listened.has(key) and not h.listened[key] and p.ammo==belt_ammo,"cutter listens without spending ammo")
	p.has_cutter = false
	game.has_cutter_squad = false
	p.weapon = 0
	p.equip(Operator.Slot.CUTTER)
	await frames(3)
	h.checked.erase(key)
	# Choose an RNG seed giving the rare first-entry branch.
	for n in 500:
		h.rng.seed = n
		if h.rng.randf()<h.MAW_CHANCE:
			h.rng.seed = n
			break
	game.command("slot3")
	game.elapsed += 1.
	game.command("fire")
	check(h.listened[key],"probe hears the maw before entry")
	game.command("use")
	await frames(22)
	check(game.startle.face==Startle.Face.MAW and p.doomed>0,"locker maw jumpscare")
	await snap("maw")
	await frames(100)
	check(app.stage=="result","locker attack ends solo shift")
	app.handle("leave")
	await frames(5)
	await begin()
	game.brood._stage(Phase.HUNT)
	check(game.haunt.mark(p),"second warning")
	p.warning = .02
	await frames(25)
	check(p.doomed>0 and game.startle.face==Startle.Face.MOURNER,"missing the shelter is fatal")
	await snap("mourner")
	app.handle("leave")
	app._ambience.stop()
	await create_timer(.25).timeout
	print("Ash checks, failures=",failed)
	quit(1 if failed else 0)
