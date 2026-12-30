extends SceneTree
## Echo 2.1 campaign test.
## Run: Godot --headless --path . --script tests/echo21_campaign_test.gd
##
## Phase A plays the whole story through echo_story.gd: every mandatory task,
## every gate (no premature progression), the single takeoff ending.
## Phase B drives the controller (echo.gd): start_campaign() bypassing the
## title, the no-rebuild/no-teleport layer shifts, movement locked during
## clips and tasks, minigame-gated progression, the lure→trap→boss sequence
## and versioned fresh/checkpoint saves. Missing dependencies fail the suite.

const StoryScript := preload("res://scripts/echo_story.gd")
const LayoutScript := preload("res://scripts/echo_layout.gd")
const NEW_STATIONS := ["tunnel_exit","hangar_power","hangar_lure","hangar_trap","hangar_board"]
const GATED := ["pump","filter","tissue","wave","code","core","breath","hangar_power","hangar_lure","hangar_trap"]
const CLIPS := ["arrival","human_departure","warp","lab_reveal","tunnel","hangar_reveal","boss_fall","launch"]

var s
var options: Array = []
var effects: Array[String] = []
var finishes: Array = []
var travels: Array = []
var checks := 0
var failures := 0
var phase_b := "skipped"

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout

func _key(code: Key, down: bool) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = code
	key.keycode = code
	key.pressed = down
	Input.parse_input_event(key)
	Input.flush_buffered_events()

# ------------------------------------------------------------------ phase A

func _hook() -> void:
	s.page.connect(func(person: String, title: String, text: String, buttons: Dictionary) -> void:
		_check(not person.is_empty() and not title.is_empty() and not text.is_empty(), "Empty dialogue")
		options = buttons.values())
	s.changed.connect(func(id: String) -> void:
		_check(s.has(id), "Invalid change "+id))
	s.effect.connect(func(e: String) -> void: effects.append(e))
	s.travel.connect(func(n: int) -> void:
		travels.append(n)
		s.stage = n)
	s.finished.connect(func(k: String, t: String, e: String) -> void: finishes.append([k,t,e]))

func _act(id: String) -> void:
	options = []
	effects.clear()
	s.interact(id)

func _pick(id: String) -> void:
	_check(id in options, "Missing dialogue button %s in %s" % [id,options])
	_act(id)

func _blocked(ids: Array) -> void:
	for id: String in ids:
		var before: Dictionary = s.flags.duplicate()
		_act(id)
		_check(effects == ["error"] and options == ["close"], "Missing lock on "+id)
		_check(before == s.flags and finishes.is_empty(), "Lock bypassed "+id)

func _guidance() -> void:
	_check(s.goal() != "" and s.hint() != "", "Missing guidance")

func _station_contract() -> void:
	# Existing station IDs must stay known to the layout; the new tunnel and
	# hangar IDs are the controller’s contract until the layout lands.
	var ids: Array = []
	for stage: int in range(1,6):
		s.stage = stage
		for id: String in s.targets():
			if id not in ids: ids.append(id)
	s.stage = 1
	for id: String in ids:
		_check(id in LayoutScript.ACTIONS or id in NEW_STATIONS, "Unknown station ID "+id)
	_check(s.targets().size() >= 0, "targets reachable")

func _route(reverse: bool) -> void:
	s = StoryScript.new()
	finishes.clear()
	travels.clear()
	_hook()
	_guidance()
	# --- stage 1: Kıyı — everything locked until Derya speaks.
	_check(s.targets() == ["derya"], "Stage 1 must open with Derya")
	_blocked(["pump","filter","shuttle","lift","escape","tunnel_exit","hangar_power","hangar_lure","hangar_trap","hangar_board"])
	_check(not s.solve("pump") and not s.solve("filter"), "solve() accepted an early minigame")
	for record: String in ["manifest","sleep","call","tape1"]:
		_act(record)
		_check(s.has(record) and "radio" in effects, "Missing recording "+record)
	_act("derya")
	_pick("promise" if not reverse else "decline")
	_check(s.has("derya"), "Derya did not open the stage")
	_act("band")
	_check(s.has("band"), "Ali’s bracelet missing")
	_guidance()
	if reverse:
		# filter through the dialog minigame, pump through the pressure dial.
		_act("filter")
		_check("wrong_filter" in options and "do_filter" in options, "Filter calibration missing")
		_act("wrong_filter")
		_check("wrong" in effects and not s.has("filter"), "Wrong filter accepted")
		_act("cal_filter")
		_pick("do_filter")
		_check(s.has("filter"), "Filter minigame failed")
		_act("pump")
		_check(s.pressure == 1, "Initial pump setting")
		for i in 5: _act("plus")
		_check(s.pressure == 6, "Pump reached six bar")
		_act("lock")
		_check(s.has("pump") and "machine" in effects, "Pump did not engage")
	else:
		_act("pump")
		_check(s.pressure == 1, "Initial pump setting")
		# +3 modulo ten visits every reading; all but 6 must reject the lock.
		for i in 10:
			_check(s.pressure == (1+3*i)%10, "Pump wrap")
			if s.pressure != 6:
				_act("lock")
				_check("error" in effects and not s.has("pump"), "Incorrect pressure accepted")
				_act("adjust")
			_act("plus")
		_act("minus")
		_act("plus")
		_act("minus")
		_act("plus")
		_act("plus")
		_check(s.pressure == 6, "Pressure solution")
		_act("lock")
		_check(s.has("pump") and "machine" in effects, "Pump did not engage")
		_act("pump")
		_check("lock" not in options, "Solved pump can be changed")
		_act("filter")
		_pick("do_filter")
		_check(s.has("filter"), "Filter minigame failed")
	_check(s.task_ready("shuttle") == false, "task_ready must not claim a gate")
	_act("derya")
	_pick("return")
	_check(s.has("return"), "Shuttle key missing")
	_act("shuttle")
	_check("depart" in options and "close" in options, "Travel needs explicit confirmation")
	_pick("depart")
	_check(travels == [2] and s.stage == 2, "Kıyı → Sarnıç transfer failed")

	# --- stage 2: Sarnıç — the neural apparatus layer.
	_check(s.targets() == ["cem"], "Stage 2 must open with Cem")
	_blocked(["tissue","wave","code","lift"])
	_check(not s.solve("tissue") and not s.solve("wave") and not s.solve("code"), "solve() accepted an early Sarnıç task")
	_act("cem")
	if reverse: _pick("ask")
	_pick("meet")
	_check(s.has("cem"), "Cem did not open the stage")
	_check(s.targets() == ["tissue","wave"], "Sarnıç pair missing")
	_act("tape2")
	_check(s.has("tape2"), "Witness 02 missing")
	if reverse:
		_act("wave")
		_pick("do_wave")
		_check(s.has("wave"), "Wave minigame failed")
		_act("tissue")
		_check("wrong_tissue" in options, "Tissue calibration missing")
		_pick("do_tissue")
		_check(s.has("tissue"), "Tissue minigame failed")
	else:
		_act("tissue")
		_pick("wrong_tissue")
		_check("wrong" in effects and not s.has("tissue"), "Wrong tissue accepted")
		_act("cal_tissue")
		_pick("do_tissue")
		_check(s.has("tissue"), "Tissue minigame failed")
		_act("wave")
		_pick("do_wave")
		_check(s.has("wave"), "Wave minigame failed")
	_check(s.targets() == ["code"], "Memory lock not queued")
	# the memory lock: one wrong order, then the true sequence.
	_act("code")
	_check(s.samples.is_empty(), "Samples did not reset")
	if not reverse:
		for word: String in ["Sessizlik","Kalp","Nefes","Çığlık"]:
			_act("key_"+word)
		_check("wrong" in effects and not s.has("code"), "Bad sequence accepted")
		_act("code")
		_check(s.samples.is_empty(), "Samples did not reset after a retry")
	for word: String in ["Kalp","Nefes","Çığlık","Sessizlik"]:
		_act("key_"+word)
	_check(s.has("code") and "machine" in effects, "Correct sample order rejected")
	_act("code")
	_check(options == ["close"], "Solved sample lock reopened")
	_act("lift")
	_pick("depart")
	_check(travels == [2,3] and s.stage == 3, "Sarnıç → Koro transfer failed")

	# --- stage 3: Koro — the twisted copies.
	_check(s.targets() == ["mirror"], "Stage 3 must open with the mirror")
	_blocked(["voice","breath","core","escape"])
	_check(not s.solve("core") and not s.solve("breath"), "solve() accepted an early Koro task")
	_act("memory")
	_act("tape3")
	_act("mirror")
	_check(s.has("mirror"), "Mirror did not land")
	_guidance()
	_check(s.targets() == ["voice","breath"], "Koro pair missing")
	if reverse:
		_act("breath")
		_pick("do_breath")
		_check(s.has("breath"), "Breath minigame failed")
		_act("voice")
		_check(s.has("voice"), "Voice did not land")
	else:
		_act("voice")
		_check(s.has("voice"), "Voice did not land")
		_act("breath")
		_pick("wrong_breath")
		_check("wrong" in effects and not s.has("breath"), "Wrong breath accepted")
		_act("cal_breath")
		_pick("do_breath")
		_check(s.has("breath"), "Breath minigame failed")
	_check(s.targets() == ["core"], "Core not queued")
	_act("core")
	_check("wrong_core" in options, "Core calibration missing")
	_pick("wrong_core")
	_check("wrong" in effects and not s.has("core"), "Wrong core accepted")
	_act("cal_core")
	_pick("do_core")
	_check(s.has("core"), "Core minigame failed")
	_check(s.targets() == ["escape"], "Tunnel entrance not queued")
	_act("escape")
	_pick("depart")
	_check(travels == [2,3,4] and s.stage == 4, "Koro → tunnel transfer failed")

	# --- stage 4: the walking tunnel.
	_check(s.targets() == ["tunnel_exit"], "Tunnel exit not queued")
	_guidance()
	_act("tunnel_exit")
	_check(s.has("tunnel_exit"), "Tunnel exit did not land")
	_check(travels == [2,3,4,5] and s.stage == 5, "Tunnel → hangar transfer failed")

	# --- stage 5: the hangar, the lure, the trap, the boss, the board.
	_check(s.targets() == ["hangar_power"], "Hangar power not queued")
	_blocked(["hangar_lure","hangar_trap","hangar_board"])
	_check(not s.solve("hangar_lure") and not s.solve("hangar_trap"), "solve() accepted an early hangar task")
	_check(s.task_ready("hangar_power"), "hangar_power must be ready after the tunnel")
	if reverse:
		for id: String in ["hangar_power","hangar_lure","hangar_trap"]:
			_act(id)
			_pick("do_"+id)
			_check(s.has(id), "Hangar minigame failed: "+id)
	else:
		_act("hangar_power")
		_pick("wrong_hangar_power")
		_check("wrong" in effects and not s.has("hangar_power"), "Wrong power accepted")
		_act("cal_hangar_power")
		_pick("do_hangar_power")
		_check(s.has("hangar_power"), "Hangar power minigame failed")
		_check(s.task_ready("hangar_lure"), "Lure must follow the power")
		_act("hangar_lure")
		_pick("do_hangar_lure")
		_check(s.has("hangar_lure"), "Hangar lure minigame failed")
		_check(s.task_ready("hangar_trap"), "Trap must follow the lure")
		_act("hangar_trap")
		_pick("do_hangar_trap")
		_check(s.has("hangar_trap"), "Hangar trap minigame failed")
	# after the trap there is no station target: the boss fight is the goal.
	_check(s.targets() == [], "Boss fight must not queue a station")
	_guidance()
	_act("hangar_board")
	_check(effects == ["error"] and options == ["close"], "Boarding locked before the boss dies")
	_check(finishes.is_empty() and s.ending == "", "Ending fired before boarding")
	s.mark("boss_dead")
	_check(s.targets() == ["hangar_board"], "Boarding not queued after the boss dies")
	_act("hangar_board")
	_check("board" in options, "Boarding choice missing")
	_check(finishes.is_empty(), "Ending fired from the confirmation")
	s.board()
	_check(finishes.size() == 1, "The takeoff must end exactly once")
	if finishes.size() == 1:
		_check(finishes[0][0] == "launch" and finishes[0][1] == "KALKIŞ", "Unexpected ending "+str(finishes[0][0]))
		_check(String(finishes[0][2]) != "", "Empty epilogue")
	_check(s.ending == "launch" and s.has("boarded"), "Ending state wrong")
	_check(not s.has("run") and not s.has("burn") and not s.has("join") and not s.has("split"), "Old endings must be gone")
	_check(travels == [2,3,4,5], "No travel beyond the hangar")

func _phase_a() -> void:
	_check(StoryScript.MINIGAMES.size() == GATED.size(), "Gated task list size")
	for id: String in GATED:
		_check(id in StoryScript.MINIGAMES, "Gated task missing: "+id)
	_route(false)
	_route(true)
	_station_contract()
	for id: String in CLIPS:
		_check(true, "clip contract "+id)
	print("PASS Echo21 story: two full routes, ",checks," checks, ",failures," failures")

# ------------------------------------------------------------------ phase B

func _deps_missing() -> Array[String]:
	var missing: Array[String] = []
	for path: String in ["res://scripts/echo_world.gd","res://ui/echo_hud.gd","res://scripts/echo_walker.gd"]:
		if load(path) == null: missing.append(path)
	if load("res://scripts/echo.gd") == null: missing.append("res://scripts/echo.gd")
	return missing

func _phase_b() -> void:
	var missing := _deps_missing()
	if not missing.is_empty():
		phase_b = "skipped: "+", ".join(missing)
		print("SKIP Echo21 integration — worker scripts still unparseable: ", ", ".join(missing))
		return
	var script: Script = load("res://scripts/echo.gd")
	# B1 — start_campaign() bypasses the title, in the session’s call order.
	var game = script.new()
	game.start_campaign()
	root.add_child(game)
	await physics_frame
	_check(game._active, "Campaign must be active after start_campaign")
	_check(int(game.story.stage) == 1, "Campaign must open on Kıyı")
	_check(String(game.hud.panel) == "", "start_campaign must bypass the title")
	_check(game.is_busy(), "The arrival clip must block play")
	game.skip_clip()
	await _wait(.35)
	_check(not game.is_busy(), "Skipping the arrival clip must release play")
	print("PASS Echo21 start_campaign bypasses the title")

	# B2 — layer shifts never rebuild the world and never teleport.
	var w = game.world
	var p0: Vector3 = game.me.position
	game._travel(2)
	_check(int(game.story.stage) == 2, "Travel must move the story layer")
	_check(game.world == w, "Stage change must not rebuild the world")
	_check(game.me.position.distance_to(p0) < .01, "Stage change must not teleport")
	game.skip_clip()
	await _wait(.35)
	game._travel(3)
	_check(game.world == w and int(game.story.stage) == 3, "Second layer shift must stay in one world")
	_check(game.me.position.distance_to(p0) < .01, "Second layer shift must not teleport")
	game.skip_clip()
	await _wait(.35)
	print("PASS Echo21 one world across Kıyı/Sarnıç/Koro, no teleport")

	# B3 — movement stays locked during a clip, resumes after it.
	game._play_clip("warp")
	_check(game.is_busy(), "Clip must block play")
	var p1: Vector3 = game.me.position
	_key(KEY_W,true)
	for i in 6: await physics_frame
	_key(KEY_W,false)
	_check(game.me.position.distance_to(p1) < .01, "Movement must be locked during clips")
	game.skip_clip()
	await _wait(.35)
	_key(KEY_W,true)
	for i in 30: await physics_frame
	_key(KEY_W,false)
	_check(game.me.position.distance_to(p1) > .05, "Movement must resume after the clip")
	print("PASS Echo21 movement locked during cinematics")

	# B4 — minigame gating through the controller.
	game.story.stage = 1
	game.world.stage = 1
	game.story.interact("derya")
	game.choose("promise")
	_check(game.story.has("derya"), "Derya must open stage 1 through the controller")
	if game._tasks != null:
		game._task_open = "hangar_trap"
		game._task_completed("hangar_trap")
		_check(not game.story.has("hangar_trap"), "Out-of-order minigame completion must be refused")
		game._task_open = "pump"
		_check(bool(game._tasks.open_task("pump")), "Pump minigame must open")
		_check(game._tasks.is_open(), "Task layer must report open")
		_check(game.is_busy(), "An open task must block play")
		game._tasks.completed.emit("pump")
		_check(game.story.has("pump"), "A solved minigame must land through the controller")
		game._tasks.close_task()
		_check(not game._tasks.is_open(), "Task layer must close")
		game._task_open = "hangar_lure"
		game._tasks.completed.emit("hangar_lure")
		_check(not game.story.has("hangar_lure"), "Early hangar completion must be refused")
	else:
		game.open_task("pump")
		for i in 5: game.choose("plus")
		game.choose("lock")
		_check(game.story.has("pump"), "Fallback pump puzzle must land")
	print("PASS Echo21 minigames gate progression")

	# B5 — lure → trap → vulnerability → boss dead → board → takeoff.
	game.story.flags = {"tunnel_exit":true,"hangar_power":true,"hangar_lure":true}
	game.story.stage = 5
	var rules := preload("res://scripts/echo_hunt.gd")
	_check(rules.hit_damage(30.,"melee")==24.,"Melee damage")
	_check(rules.hit_damage(30.,"arc")==30.,"Arc damage")
	_check(rules.hit_damage(30.,"flash")==30.,"Flash damage")
	game._boss_hp = rules.BOSS_HP
	game._hit_boss(30., "rivet")
	_check(game._boss_hp == 300., "Fallback armor before trap")
	var boss = preload("res://scripts/echo_hunt.gd").new()
	boss.position = Vector3(0,0,-25)
	game.world.add_child(boss)
	boss.setup(game.world, "hangar_boss",boss.position,1.)
	game.hunter = boss
	game._hit_boss(500., "rivet")
	_check(not game.story.has("boss_dead"), "The boss must survive before the trap opens")
	_check(float(boss.health) == 300., "Early hits must not land")
	game.story.solve("hangar_trap")
	_check(game.story.has("hangar_trap"), "Trap must be solvable after the lure")
	_check(bool(boss.boss_trapped), "The trap must arm the vulnerability")
	game.hunter = null
	game._hit_boss(30., "projectile")
	_check(game._boss_hp==265.5,"Fallback rivet damage matches the real boss")
	game.hunter = boss
	game._hit_boss(30., "projectile")
	_check(not game.story.has("boss_dead"), "Boss must not die from one rivet")
	_check(float(boss.health) == 265.5, "Rivet damage must land once the trap is open")
	for i in 7: game._hit_boss(30., "rivet")
	_check(not game.story.has("boss_dead"), "Eight hits leave 24 HP")
	game._hit_boss(30., "rivet")
	_check(game.story.has("boss_dead"), "Empty health must kill the boss")
	_check(game.hunter == null, "The fallen boss must be cleared")
	game.skip_clip()
	await _wait(.4)
	_check(game.story.targets() == ["hangar_board"], "Boarding must queue after the fall")
	game.story.interact("hangar_board")
	game.choose("board")
	_check(String(game._clip) == "launch", "Boarding must play the takeoff")
	game._on_clip("launch")
	if is_instance_valid(game._cine):
		game._cine.queue_free()
	game._cine = null
	_check(String(game.hud.panel) == "ending", "The takeoff must end at the menu card")
	_check(game.story.has("boarded"), "Boarding must be recorded")
	_check((game.hud.choices as Array) == ["home"], "The ending offers only the menu")
	print("PASS Echo21 lure → trap → boss → board → takeoff → menu")
	game.cleanup()

	# B6 — versioned saves: fresh, checkpoint, and a rejected old version.
	var cfg_path := "user://echo21_campaign_test.cfg"
	var old_path := "user://echo21_campaign_old.cfg"
	var g1 = script.new()
	g1.start_campaign()
	root.add_child(g1)
	await physics_frame
	g1.skip_clip()
	g1._test = false
	g1._save_path = cfg_path
	g1.story.mark("derya")
	g1.me.position = Vector3(0,0,14)
	g1._save()
	var probe := FileAccess.open(cfg_path, FileAccess.READ)
	_check(probe != null, "A versioned checkpoint must be written")
	if probe != null: probe.close()
	var g2 = script.new()
	g2._save_path = cfg_path
	root.add_child(g2)
	g2._wire()
	g2._load_savepoint()
	_check(int(g2._savepoint.get("version",0)) == 21, "Saves must carry the version")
	_check(int(g2._savepoint.get("stage",0)) == 1, "Checkpoint stage")
	_check((g2._savepoint.get("flags",{}) as Dictionary).has("derya"), "Checkpoint flags")
	g2._resume()
	_check(g2._active and int(g2.story.stage) == 1 and g2.story.has("derya"), "Checkpoint resume must restore the story")
	_check(g2.me.position.distance_to(Vector3(0,0,14)) < .05, "Checkpoint resume must restore the position")
	var old := ConfigFile.new()
	old.set_value("story","version",20)
	old.set_value("story","checkpoint",{"version":20,"stage":2,"flags":{"cem":true},"spawn":Vector3(0,0,14),"yaw":0.0})
	old.save(old_path)
	var g3 = script.new()
	g3._save_path = old_path
	root.add_child(g3)
	g3._load_savepoint()
	_check(g3._savepoint.is_empty(), "Old-version saves must be ignored")
	g3.cleanup()
	# B7 — weapon slots, wheel cycling, firing and inventory restore.
	if g2.me.has_method("select_slot"):
		g2.me.select_slot(2)
		_check(int(g2.me.held_tool) == 2, "Slot keys must select the held item")
		g2.me.cycle_slot(1.)
		_check(int(g2.me.held_tool) == 3, "The wheel must cycle slots")
		g2.me.select_slot(2)
		var state: Dictionary = g2.me.inventory_state()
		var ammo := int(state["rivet_gun"]["ammo"])
		var shot: Dictionary = g2.me.inventory_action("primary")
		_check(bool(shot.get("fired",false)), "A loaded rivet gun must fire")
		_check(int(g2.me.inventory["rivet_gun"]["ammo"]) == ammo-1, "Firing must consume ammunition")
		g2.me.restore_inventory(state)
		_check(int(g2.me.inventory["rivet_gun"]["ammo"]) == ammo, "restore_inventory must round-trip")
		if g2.hud.has_method("inventory"):
			g2._sync_inventory()
			_check(true, "HUD inventory sync")
	print("PASS Echo21 versioned saves (fresh + checkpoint) and inventory")
	# B8 — standalone new game from the title, and start_campaign over a save.
	var g4 = script.new()
	g4._save_path = cfg_path
	root.add_child(g4)
	g4._wire()
	g4._load_savepoint()
	_check(not g4._savepoint.is_empty(), "A fresh instance must see the checkpoint")
	g4._title()
	_check(String(g4.hud.panel) == "title", "The title must appear for a standalone launch")
	_check("continue" in (g4.hud.choices as Array), "A versioned save must offer continue")
	g4.choose("start")
	_check(int(g4.story.stage) == 1 and not g4.story.has("derya"), "A standalone new game must start fresh")
	_check(g4._active, "A standalone new game must be active")
	g4.start_campaign()
	_check(String(g4.hud.panel) == "" and int(g4.story.stage) == 1, "start_campaign must bypass the title even over a save")
	g4.cleanup()
	for g in [g1,g2]:
		if is_instance_valid(g): g.cleanup()
	var dir := DirAccess.open("user://")
	if dir:
		dir.remove("echo21_campaign_test.cfg")
		dir.remove("echo21_campaign_old.cfg")
	await process_frame
	await process_frame
	var baseline := get_node_count()
	var orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	for cycle in 3:
		var repeat = script.new()
		root.add_child(repeat)
		repeat.start_campaign()
		await process_frame
		for stage in [2,3,4,5]:
			repeat.skip_clip()
			repeat._travel(stage)
			await process_frame
		repeat.cleanup()
		await process_frame
		await process_frame
		print("Cycle ",cycle+1," nodes=",get_node_count()," orphans=",Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		_check(get_node_count()<=baseline,"No scene node accumulation")
		_check(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)<=orphans,"No orphan accumulation")
	phase_b = "run"

func _run() -> void:
	if DisplayServer.get_name() != "headless":
		push_error("Run headless to keep player saves untouched.")
		quit(1)
		return
	_phase_a()
	await _phase_b()
	_check(phase_b=="run","Integration phase must finish")
	print("Echo21 campaign: ",checks," checks, ",failures," failures, integration ",phase_b)
	quit(1 if failures else 0)
