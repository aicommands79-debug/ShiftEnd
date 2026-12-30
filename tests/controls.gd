extends SceneTree
## Real movement through the hub and west bulkhead using injected key events.
const Session := preload("res://scripts/session.gd")
var failed: int = 0

func _initialize() -> void:
	_walk.call_deferred()

func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func _require(condition: bool, label: String) -> void:
	if not condition:
		failed += 1
		push_error(label)
	else:
		print("PASS ",label)

func _walk() -> void:
	var app := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Session
	root.add_child(app)
	await process_frame
	app.handle("solo")
	await create_timer(.33).timeout
	var game := app.shift
	var p := game.me
	_key(KEY_W,true)
	await create_timer(1.11).timeout
	_key(KEY_W,false)
	await create_timer(.17).timeout
	_require(p.position.z<-.4 and game.target==18,"walk to CCTV console")
	_key(KEY_E,true)
	_key(KEY_E,false)
	await create_timer(.18).timeout
	_require(game.brood.phase==game.Phase.PUMP and game.feed==-1 and p.weapon==-1,"E plays recorder before enabling cameras")
	_key(KEY_E,true)
	_key(KEY_E,false)
	await create_timer(.18).timeout
	_require(game.feed==0,"E opens CCTV")
	_key(KEY_D,true)
	_key(KEY_D,false)
	_require(game.feed==1,"D switches camera")
	_key(KEY_E,true)
	_key(KEY_E,false)
	await create_timer(.19).timeout
	_require(game.feed==-1 and p.camera.current,"E closes CCTV")
	_key(KEY_S,true)
	await create_timer(.46).timeout
	_key(KEY_S,false)
	await create_timer(.12).timeout
	_key(KEY_SHIFT,true)
	_key(KEY_A,true)
	for frame: int in 215:
		if p.position.x < -15.5:
			break
		await physics_frame
	_key(KEY_A,false)
	_key(KEY_SHIFT,false)
	await create_timer(.20).timeout
	_require(p.position.x< -15 and p.stamina<95 and p.is_on_floor(),"sprint through open west bulkhead")
	_key(KEY_CTRL,true)
	_key(KEY_F,true)
	_key(KEY_F,false)
	await create_timer(.20).timeout
	_require(p.crouching and not p.lit,"crouch and toggle flashlight")
	var turn := InputEventMouseMotion.new()
	turn.screen_relative = Vector2(-PI/p.sensitivity,0)
	turn.relative = turn.screen_relative
	Input.parse_input_event(turn)
	await create_timer(.22).timeout
	_require(game.target==0,"turn and aim at storage fuse")
	_key(KEY_E,true)
	_key(KEY_E,false)
	await create_timer(.18).timeout
	_require(game.bank==1 and game.fuses==1,"collect fuse using E")
	var start_ammo := p.ammo
	_key(KEY_G,true)
	_key(KEY_G,false)
	await create_timer(.18).timeout
	_require(p.ammo == start_ammo and p.flash_cd>3.5 and p.lit, "G flashes while unarmed")
	var charge := p.charge
	_key(KEY_SPACE,true)
	_key(KEY_SPACE,false)
	await create_timer(.12).timeout
	_require(p.charge>charge-.4 and p.flash_cd<3.9,"flash cooldown blocks repeat")
	_key(KEY_CTRL,false)
	app.handle("leave")
	await process_frame
	print("Control failures=",failed)
	quit(1 if failed else 0)

