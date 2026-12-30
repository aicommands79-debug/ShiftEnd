extends SceneTree
## Godot --headless --fixed-fps 60 --script res://tests/echo_touch.gd -- --touch
const Session := preload("res://scripts/session.gd")
const E := preload("res://scripts/echo.gd")
var app: Session
var game: E
var failed := 0

func _initialize() -> void:
	main.call_deferred()

func check(ok: bool,label: String) -> void:
	if not ok:
		failed += 1
		push_error(label)

func finger(index: int,p: Vector2,down := true) -> void:
	var e := InputEventScreenTouch.new()
	e.position = p
	e.index = index
	e.pressed = down
	root.push_input(e,true)

func drag(index: int,p: Vector2,relative: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.position = p
	e.relative = relative
	e.index = index
	root.push_input(e,true)

func tap(key: String) -> void:
	var p: Vector2 = game.hud.PAD[key].get_center()
	finger(3,p)
	finger(3,p,false)

func main() -> void:
	if not "--touch" in OS.get_cmdline_user_args() or DisplayServer.get_name()!="headless":
		quit(1)
		return
	app = preload("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.handle("echo")
	game = app.echo_game
	game.choose("new")
	await physics_frame
	for _i in 6:
		if not game.is_busy(): break
		game.skip_clip()
		await create_timer(.25).timeout
	var before: Vector3 = game.me.position
	finger(1,Vector2(210,560))
	drag(1,Vector2(210,420),Vector2(0,-140))
	finger(2,Vector2(816,332))
	drag(2,Vector2(865,300),Vector2(49,-32))
	for i in 6: await physics_frame
	check(game.me.position.distance_to(before)>.2 and game.me.sprint,"Touch sprint")
	check(game.me.rotation.y<0 and game.me.camera.rotation.x>0,"Concurrent look")
	tap("lamp")
	tap("low")
	await physics_frame
	await physics_frame
	check(not game.me.lamp_on and game.me.low and not game.me.sprint,"Crouch and light")
	tap("flash")
	tap("decoy")
	check(game.me.flash>9. and game.me.decoy>7.,"Defenses")
	tap("map")
	check(game.hud.panel=="chart" and not game.me.touch_run and game.me.touch_axis==Vector2.ZERO,"Chart resets controls")
	app._back()
	tap("pause")
	check(game.hud.panel=="pause","Pause")
	app._back()
	game.me.reset(Vector3(.42,0,15),-.71)
	await physics_frame
	await physics_frame
	tap("use")
	check(game.hud.panel=="dialogue" and game.hud.choices.has("promise"),"NPC touch")
	game.choose("promise")
	game.choose("close")
	var cfg := ConfigFile.new()
	cfg.set_value("story","checkpoint",game._savepoint)
	var copy := ConfigFile.new()
	check(copy.parse(cfg.encode_to_text())==OK,"Serialized checkpoint")
	game._savepoint = copy.get_value("story","checkpoint",{})
	game._travel(3)
	for _i in 4:
		if not game.is_busy(): break
		game.skip_clip()
		await create_timer(.25).timeout
	game.me.reset(Vector3(-126,0,29.18),0.)
	game._last_z = game.me.position.z
	game.choose("close")
	finger(1,Vector2(210,560))
	drag(1,Vector2(210,420),Vector2(0,-140))
	for frame in 650:
		if game.me.position.z<17: break
		await physics_frame
	print("Bridge loops ",game._bridge_loops," pos ",game.me.position," crouch ",game.me.touch_low)
	check(game._bridge_loops==2 and game.me.position.z<17,"Corridor repeats exactly twice, then opens")
	finger(1,Vector2(210,420),false)
	game.choose("home")
	await process_frame
	await process_frame
	check(app.stage=="home","Leave Part 2")
	app.stage = "result"
	app.menu.result(true,"Extraction")
	app.menu._choose("echo")
	check(app.stage=="echo" and app.echo_game!=null,"First campaign result opens Part 2")
	app.echo_game.choose("home")
	await process_frame
	await process_frame
	print("Echo touch/bridge failures=",failed)
	quit(1 if failed else 0)

