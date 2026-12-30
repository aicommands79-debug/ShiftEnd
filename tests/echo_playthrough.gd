extends SceneTree
## Godot --headless --path . --script tests/echo_playthrough.gd
## Walk the entrance and the final chase. Fast-forward intervening travel along
## the walkable grid, but use the actual interaction rays, bindings and menus.

const Session := preload("res://scripts/session.gd")
const Echo := preload("res://scripts/echo.gd")
var app: Session
var game: Echo
var failed := false
var visited := {}

func _initialize() -> void:
	if DisplayServer.get_name() != "headless":
		push_error("Run headless to keep player saves untouched.")
		quit(1)
		return
	_play.call_deferred()

func _key(code: Key, down: bool) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = code
	key.keycode = code
	key.pressed = down
	Input.parse_input_event(key)
	Input.flush_buffered_events()

func _tap(code: Key) -> void:
	_key(code,true)
	_key(code,false)

func _check(ok: bool, message: String) -> bool:
	if not ok and not failed:
		failed = true
		push_error(message)
		if is_instance_valid(game):
			print("Stage ",game.story.stage," at ",game.me.position," panel ",game.hud.panel,
				" choices ",game.hud.choices," target ",game.target," goal ",game.story.targets())
			game.cleanup()
		quit(1)
	return ok

func _select(id: String) -> bool:
	var index := game.hud.choices.find(id)
	if not _check(index >= 0, "No button for " + id): return false
	if game.hud.choices.size() == 1:
		_tap(KEY_E)
	else:
		_tap(KEY_1 + index)
	return true

func _visit(id: String, responses: Array, walk_up := false) -> bool:
	if not _check(game.hud.panel == "" and game.world.stations.has(id), "Cannot visit " + id): return false
	var station: Dictionary = game.world.stations[id]
	var aim: Vector3 = station.pos
	if not walk_up:
		var path := game.world.route(game.me.position,aim+station.face*1.55)
		if not _check(not path.is_empty(), "No path to " + id): return false
		for p: Vector3 in path:
			if not _check(game.world.walkable(p), "Obstructed path to " + id): return false
		game.me.position = path[-1] + Vector3.UP*.012
	var dir := (aim - game.me.camera.global_position).normalized()
	game.me.rotation.y = atan2(-dir.x,-dir.z)
	game.me.camera.rotation.x = asin(dir.y)
	game._sense()
	if not _check(game.target == id and not game.hud.prompt.text.is_empty(), "Blocked interaction " + id): return false
	visited[id] = true
	_tap(KEY_E)
	for action: String in responses:
		if not _select(action): return false
	return true

func _play() -> void:
	app = (load("res://scenes/main.tscn") as PackedScene).instantiate() as Session
	root.add_child(app)
	await process_frame
	app.handle("echo")
	game = app.echo_game
	if not _check(game != null and game.hud.panel == "title" and game._test, "Campaign launch"): return
	if not _select("new"): return
	await physics_frame
	_tap(KEY_TAB)
	if not _check(game.hud.panel == "chart", "Tab opens the map"): return
	var start := game.me.position
	_key(KEY_W,true)
	for frame in 5: await physics_frame
	_key(KEY_W,false)
	if not _check(game.me.position == start, "Map must pause movement"): return
	_tap(KEY_TAB)
	_tap(KEY_ESCAPE)
	if not _check(game.hud.panel == "pause", "Escape opens pause"): return
	if not _select("settings"): return
	if not _check(app.menu.page == "settings", "Part 2 settings"): return
	_tap(KEY_ESCAPE)
	if not _check(game.hud.panel == "pause" and app.menu.page == "", "Return from settings"): return
	_tap(KEY_ESCAPE)
	_tap(KEY_F)
	if not _check(not game.me.lamp_on and game.hud.panel == "", "Lamp toggle"): return
	_tap(KEY_F)
	if not _visit("manifest",["close"]): return
	# Start from the real arrival point, facing north, then walk into reception.
	game.me.position = start
	game.me.rotation.y = 0.
	game.me.camera.rotation.x = 0.
	_key(KEY_W,true)
	_key(KEY_CTRL,true)
	for frame in 10: await physics_frame
	if not _check(game.me.low and game.me.position.z < start.z, "Crouch movement"): return
	_key(KEY_CTRL,false)
	for frame in 290:
		if game.me.position.z <= 13.8: break
		await physics_frame
	_key(KEY_W,false)
	if not _visit("derya",["promise","close"],true): return
	if not _check(game.story.has("promise") and game.story.has("derya"), "Conversation with Derya"): return
	if not _visit("firstaid",[]): return
	if not _check(not game.story.has("firstaid"), "Full health consumed a kit"): return
	if not _visit("sleep",["close"]): return
	if not _visit("band",["close"]): return
	if not _visit("pump",["lock","adjust","plus","plus","plus","plus","plus","lock","close"]): return
	if not _check(game.story.has("pump") and game.hunter.kind == "dinleyici", "Start Listener"): return
	_tap(KEY_Q)
	if not _check(game.me.decoy > 7 and game.hunter.lured > 4, "Decoy lures Listener"): return
	if not _visit("filter",["close"]): return
	if not _visit("derya",["return"]): return
	if not _visit("call",["close"]): return
	if not _visit("tape1",["close"]): return
	if not _visit("shuttle",["depart","close"]): return
	await physics_frame
	if not _check(game.story.stage == 2 and game.hunter == null, "Shuttle to Sarnıç"): return
	print("PASS Kıyı map, movement, Derya, pump and decoy")

	if not _visit("cem",["ask","meet"]): return
	if not _visit("tissue",["close"]): return
	if not _check(game.hunter.kind == "suret", "Start Double"): return
	var corridor := game.world.route(game.me.position,Vector3(0,0,10.5))
	if not _check(not corridor.is_empty(), "No approach to Double"): return
	game.me.position = corridor[-1] + Vector3.UP*.012
	game.me.rotation.y = 0.
	game.me.camera.rotation.x = 0.
	await physics_frame
	await physics_frame
	if not _check(game.hunter.frozen, "Double should freeze in sight"): return
	_tap(KEY_SPACE)
	if not _check(game.hunter.stun > 3.9, "Flash should stop visible Double"): return
	game.me.rotation.y = PI
	await physics_frame
	if not _check(not game.hunter.frozen, "Double still frozen when unseen"): return
	if not _visit("glass",["expose_hurt"]): return
	if not _check(game.me.life == 65 and not game.world.stations.glass.model.visible, "Impostor damage"): return
	if not _visit("firstaid2",[]): return
	game._sense()
	if not _check(game.me.life == 100 and game.target != "firstaid2", "Single-use healing"): return
	if not _visit("ali",["knock","close"]): return
	if not _visit("wave",["close"]): return
	if not _visit("tape2",["close"]): return
	if not _visit("code",["key_Kalp","key_Nefes","key_Çığlık","key_Sessizlik","close"]): return
	if not _visit("cem",["truth","close"]): return
	if not _visit("lift",["depart","close"]): return
	await physics_frame
	if not _check(game.story.stage == 3 and game.story.has("ali") and game.story.has("truth"), "Travel with rescue flags"): return
	print("PASS Sarnıç false Derya, first aid, Ali, memory lock and Cem")

	if not _visit("memory",["close"]): return
	if not _visit("mirror",["close"]): return
	if not _check(game.hunter.kind == "suret", "Mirror pursuit"): return
	_tap(KEY_SPACE)
	if not _check(game.me.flash > 9, "Flash fired"): return
	await physics_frame
	await physics_frame
	var cooldown := game.me.flash
	_tap(KEY_SPACE)
	if not _check(game.me.flash == cooldown, "Flash cooldown"): return
	if not _visit("tape3",["close"]): return
	if not _visit("lastaid",[]): return
	if not _visit("voice",["close"]): return
	if not _visit("breath",["close"]): return
	var checkpoint := game._savepoint.duplicate(true)
	if not _visit("core",["burn"]): return
	if not _check(game.hunter.kind == "koro" and game._savepoint == checkpoint, "Chase checkpoint"): return
	# Stand still for the first attack, then recover and change the decision.
	for frame in 330:
		if game.hud.panel == "death": break
		await physics_frame
	if not _check(game.hud.panel == "death" and game.me.life == 0, "Koro did not catch stationary player"): return
	if not _select("continue"): return
	await physics_frame
	if not _check(game.story.flags == checkpoint.flags and game.me.life == 100 and
			game.me.position.distance_to(checkpoint.spawn) < .05 and not game.story.has("run"), "Checkpoint restoration"): return
	if not _visit("core",["split"]): return
	if not _check(game.me.flash == 0 and game.me.stamina == 100 and game.story.has("split"), "Chase reset"): return
	var origin := game.me.position
	_key(KEY_SHIFT,true)
	_key(KEY_W,true)
	for frame in 750:
		if game.target == "escape" or game.hud.panel == "death": break
		await physics_frame
	_key(KEY_W,false)
	_key(KEY_SHIFT,false)
	if not _check(game.target == "escape" and game.me.position.z-origin.z > 54 and game.me.stamina < 30,
			"Straight sprint failed to reach the capsule"): return
	print("PASS Koro checkpoint and sprint ",snappedf(game.me.position.z-origin.z,.1)," m, stamina ",snappedf(game.me.stamina,.1))
	_tap(KEY_E)
	if not _check(game.story.ending == "III" and game.hud.panel == "ending", "Third ending"): return
	if not _select("home"): return
	await process_frame
	await process_frame
	if not _check(app.echo_game == null and app.stage == "home" and app.menu.page == "home", "Return to main menu"): return
	print("PASS Echo playthrough ending III, ",visited.size()+1," distinct interactions, returned to main menu")
	quit()
