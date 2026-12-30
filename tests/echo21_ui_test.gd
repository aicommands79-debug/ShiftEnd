extends SceneTree
## ECHO21 diegetic station task tests.
## Run with: godot --headless --path . --script tests/echo21_ui_test.gd

const Tasks := preload("res://ui/echo21_tasks.gd")
const HUD := preload("res://ui/echo_hud.gd")
const Walker := preload("res://scripts/echo_walker.gd")

const EXPECT := {
	"pump":"valve", "breath":"valve", "filter":"trace", "tissue":"sort",
	"wave":"wave", "voice":"wave", "hangar_trap":"wave", "code":"sequence", "hangar_lure":"sequence",
	"core":"wiring", "hangar_power":"wiring",
}
const CLIPS: Array[String] = [
	"ghost_sacrifice", "approach", "arrival", "human_departure", "warp",
	"lab_reveal", "tunnel", "hangar_reveal", "boss_fall", "launch",
]

var hud_finished := false
var fails := 0
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var layer := Tasks.new()
	root.add_child(layer)
	await process_frame
	if "--ui-shots" in OS.get_cmdline_user_args():
		await _screens(layer)
		layer.queue_free()
		await process_frame
		quit(1 if fails else 0)
		return
	_open_and_solve_every_station(layer)
	_cancel_and_replace(layer)
	_fail_and_retry(layer)
	_solve_with_inputs(layer)
	await _pointer_inputs(layer)
	await _hud_controls()
	_check(hud_finished,"HUD checks completed without a script interruption")
	layer.queue_free()
	await _test_cinematics()
	print("Echo21 tasks: %d checks, %d failures" % [checks, fails])
	quit(1 if fails else 0)

func _test_cinematics() -> void:
	var cinematic_script := load("res://ui/echo21_cinematics.gd") as Script
	_check(cinematic_script != null, "cinematic script parses")
	if cinematic_script == null:
		return
	var cinema: Variant = cinematic_script.new()
	root.add_child(cinema)
	await process_frame
	_check(not cinema.is_playing(), "fresh cinematic is idle")
	cinema.play("unknown_clip")
	_check(not cinema.is_playing(), "unknown cinematic is rejected")
	for id: String in CLIPS:
		cinema.play(id)
		_check(cinema.is_playing(), "%s starts" % id)
		if id == "launch":
			cinema.skip()
			_check(cinema.is_playing(), "launch cannot be skipped before three seconds")
		var finished_id: String = await cinema.finished
		_check(finished_id == id, "%s emits its own finished ID" % id)
		_check(not cinema.is_playing(), "%s completes" % id)
		_check(cinema.visible == (id == "launch"), "%s visibility after finish" % id)

	cinema.play("approach")
	cinema.skip()
	_check(not cinema.is_playing(), "ordinary cinematic can be skipped")
	var skipped_id: String = await cinema.finished
	_check(skipped_id == "approach", "skip emits the active clip ID")
	var free_after_finish := func(_id: String) -> void:
		cinema.queue_free()
	cinema.finished.connect(free_after_finish, CONNECT_ONE_SHOT)
	cinema.play("arrival")
	var finished_id: String = await cinema.finished
	_check(finished_id == "arrival", "finished emits before deferred destruction")
	await process_frame
	_check(not is_instance_valid(cinema), "queue_free from finished signal is safe")

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures_note(message)

func failures_note(message: String) -> void:
	fails += 1
	push_error(message)

func _key(code: int) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.pressed = true
	return ev

func _click(pos: Vector2) -> InputEventMouseButton:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = pos
	return ev

func _resolve(layer, steps := 40) -> void:
	for i in steps:
		layer._process(0.05)

## Every station opens to its mapped interaction, never arrives pre-solved,
## and only the test helper can complete it — then completed(id) fires once.
func _open_and_solve_every_station(layer) -> void:
	for id: String in EXPECT:
		while layer.is_open():
			layer.close_task()
		var done_id := [""]
		var cb := func(cid: String) -> void: done_id[0] = cid
		layer.completed.connect(cb)
		_check(layer.open_task(id), "open_task accepted " + id)
		_check(layer.is_open(), "is_open after open " + id)
		_check(layer.game_kind() == EXPECT[id], "station mapping " + id)
		var g = layer._game
		_check(g != null and not g.done, "fresh task pre-solved " + id)
		_check(String(g.progress_text()) != "", "missing progress text " + id)
		_check(layer.solve_for_test(), "solve_for_test ran " + id)
		_resolve(layer)
		_check(done_id[0] == id, "completed signal carries " + id + ", got " + done_id[0])
		_check(not layer.is_open(), "task closed after solve " + id)
		layer.completed.disconnect(cb)

func _cancel_and_replace(layer) -> void:
	var hits := [0]
	var cb := func() -> void: hits[0] += 1
	layer.cancelled.connect(cb)
	var controller := Node.new()
	root.add_child(controller)
	controller.set_process(true)
	controller.set_physics_process(true)
	layer.setup(controller)
	_check(layer.open_task("pump"), "open pump for cancel")
	_check(not controller.is_processing() and not controller.is_physics_processing(), "open task freezes controller movement")
	layer.close_task()
	_check(controller.is_processing() and controller.is_physics_processing(), "close restores controller processing")
	_check(hits[0] == 1 and not layer.is_open(), "close_task emits cancelled")
	layer.open_task("wave")
	layer._unhandled_key_input(_key(KEY_ESCAPE))
	_check(hits[0] == 2 and not layer.is_open(), "ESC emits cancelled")
	_check(not layer.open_task("nonexistent"), "unknown station rejected")
	layer.open_task("core")
	_check(layer.open_task("core") and hits[0] == 2, "same id reopen keeps the task")
	layer.open_task("pump")
	_check(hits[0] == 3, "different id replaces with a cancel")
	_check(layer.is_open() and layer.game_kind() == "valve", "replaced task is open")
	layer.close_task()
	layer.cancelled.disconnect(cb)
	controller.queue_free()

## Every interaction punishes a wrong move with a retriable fail state and
## refuses to complete from a single input.
func _fail_and_retry(layer) -> void:
	# Wiring: a wrong bridge drops every connection, selection clears.
	layer.open_task("core")
	var g = layer._game
	var left0: int = g.left_glyphs[0]
	var wrong_right := -1
	for i in g.right_glyphs.size():
		if g.right_glyphs[i] != left0:
			wrong_right = i
			break
	g._gui_input(_click(g._node_pos(0, 0)))
	_check(g.selected == 0 and not g.done, "wiring one click only selects")
	g._gui_input(_click(g._node_pos(1, wrong_right)))
	_check(g.fails == 1 and g.linked.is_empty() and g.selected == -1, "wiring wrong pair resets")
	_check(not g.done and layer.is_open(), "wiring fail stays open for retry")
	g.key_input(_key(KEY_ENTER))
	_check(g.selected == g.row or g.selected == 0, "wiring keyboard select")

	# Sequence: presses during playback are ignored; a wrong pad replays.
	layer.open_task("code")
	g = layer._game
	for i in 300:
		if g.phase == 1:
			break
		g._process(0.05)
	_check(g.phase == 1, "sequence reaches the input phase")
	var before: int = g.step
	g.key_input(_key(KEY_1 + int((g.seq[0] + 1) % 4)))
	_check(g.fails == 1 and g.step == 0 and g.phase == 0, "sequence wrong pad replays")
	_check(before == 0 and not g.done, "sequence never one-clicks")

	# Valve: locking before the gauge is armed fails and kicks the needle.
	layer.open_task("pump")
	g = layer._game
	_check(not g.armed, "valve starts unarmed")
	g._try_lock()
	_check(g.fails == 1 and not g.armed, "valve premature lock fails")

	# Trace: verifying a broken line leaks instead of completing.
	layer.open_task("filter")
	g = layer._game
	g._verify()
	_check(g.fails == 1 and g.flow_t < 0.0, "trace broken line leaks")
	_check(not g.done, "trace never completes on a broken line")

	# Sorting: a wrong tray is rejected and the sample stays.
	layer.open_task("tissue")
	g = layer._game
	var glyph0: int = g.queue[0]
	var bad_tray := 1 if [0, 1].has(glyph0) else 0
	g._confirm()
	_check(g.fails == 0 and g.placed == 0, "sort confirm without a tray does nothing")
	g.choice = bad_tray
	g._confirm()
	_check(g.fails == 1 and g.placed == 0 and g.queue[0] == glyph0, "sort wrong tray rejected")

	# Wave: locking before the sync meter fills fails and drains the meter.
	layer.open_task("wave")
	g = layer._game
	g._try_lock()
	_check(g.fails == 1 and g.meter == 0.0 and not g.armed, "wave premature lock drains the meter")
	layer.close_task()

## Exercise each mechanic's actual multi-step success controls.
func _solve_with_inputs(layer) -> void:
	layer.open_task("core")
	var g = layer._game
	for left: int in g.count:
		g._gui_input(_click(g._node_pos(0, left)))
		g._gui_input(_click(g._node_pos(1, g._right_of(g.left_glyphs[left]))))
	_check(g.linked.size() == g.count and not g.done, "wiring requires matching every endpoint")
	g.settle = 0.01
	g._process(0.02)
	_resolve(layer)
	_check(not layer.is_open(), "completed wiring resolves after all pairs")

	layer.open_task("pump")
	g = layer._game
	for stage: int in g.stages:
		g.p = g.target
		g.stability = g.hold
		g.armed = true
		g.key_input(_key(KEY_ENTER))
	_check(g.done, "pressure task requires locking each dial stage")
	_resolve(layer)
	_check(not layer.is_open(), "pressure stages resolve")

	layer.open_task("code")
	g = layer._game
	for frame: int in 300:
		if g.phase == 1:
			break
		g._process(0.05)
	for symbol: int in g.seq:
		g.key_input(_key(KEY_1 + symbol))
	_check(g.done, "memory task requires repeating the complete observed sequence")
	_resolve(layer)
	_check(not layer.is_open(), "memory sequence resolves")

	layer.open_task("wave")
	g = layer._game
	g.freq = g.t_freq
	g.phase = g.t_phase
	g._process(2.0)
	_check(g.armed and not g.done, "wave sync requires a sustained match before locking")
	g.key_input(_key(KEY_ENTER))
	_check(g.done, "wave lock completes only after stable synchronization")
	_resolve(layer)
	_check(not layer.is_open(), "wave calibration resolves")

	layer.open_task("tissue")
	g = layer._game
	while not g.queue.is_empty() and not g.done:
		var glyph: int = g.queue[0]
		var tray: Rect2 = g.TRAY_A if g.ACCEPT[0].has(glyph) else g.TRAY_B
		g._gui_input(_click(tray.get_center()))
		g._gui_input(_click(tray.get_center()))
	_check(g.done and g.placed == g.total, "sorting requires assigning each sample to a tray")
	_resolve(layer)
	_check(not layer.is_open(), "sorted samples resolve")

	layer.open_task("filter")
	g = layer._game
	for cell: Vector2i in g.path:
		var tile_index: int = g._idx(cell)
		while int(g.tiles[tile_index]["rot"]) != 0:
			g._gui_input(_click(g._cell_center(cell)))
	_check(g._flow(), "route tracing requires rotating connected pipe tiles")
	g._gui_input(_click(g.VERIFY.get_center()))
	_check(g.flow_t == 0.0 and not g.done, "route requires explicit flow verification")
	g._process(0.81)
	_resolve(layer)
	_check(not layer.is_open(), "verified route resolves")

func _finger(pos: Vector2,down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = pos
	e.pressed = down
	root.push_input(e,true)

func _tap(pos: Vector2) -> void:
	_finger(pos,true)
	_finger(pos,false)

func _drag(start: Vector2,finish: Vector2) -> void:
	_finger(start,true)
	var motion := InputEventScreenDrag.new()
	motion.index = 0
	motion.position = finish
	motion.relative = finish-start
	root.push_input(motion,true)
	_finger(finish,false)

func _pointer_inputs(layer: Tasks) -> void:
	layer.setup()
	for id: String in EXPECT:
		layer.open_task(id)
		await process_frame
		var g = layer._game
		_check(g.size==Vector2(1440,810),"%s covers the design canvas at %s" % [id,str(g.size)])
		match layer.game_kind():
			"wiring":
				for i in g.count:
					var left: Vector2 = g._node_pos(0,i)
					var right: Vector2 = g._node_pos(1,g._right_of(g.left_glyphs[i]))
					var playfield := Rect2(64,176,1312,554)
					_check(playfield.grow(-48.).has_point(left) and playfield.grow(-48.).has_point(right),"wiring endpoints remain inside playfield")
					_tap(left)
					_tap(right)
				g._process(.6)
			"sort":
				for i in g.total:
					if g.queue.is_empty(): break
					var tray: Rect2 = g.TRAY_A if g.ACCEPT[0].has(g.queue[0]) else g.TRAY_B
					_tap(tray.get_center())
					_check(g.choice!=-1 and g.placed==i,"one touch chooses exactly one tray")
					_tap(tray.get_center())
			"valve":
				for i in g.stages:
					for n in 140:
						var dx: float = clampf((g.target-g.p)/.0016,-240.,240.)
						_drag(g.CENTER,g.CENTER+Vector2(dx,0))
						g._process(.02)
						if g.armed: break
					_check(g.armed,"touch adjustments hold valve steady")
					_tap(g.LOCK.get_center())
			"sequence":
				for n in 120:
					g._process(.05)
					if g.phase==1: break
				for symbol: int in g.seq: _tap(g._pad_rect(symbol).get_center())
			"wave":
				for n in 90: g._process(.05)
				_check(not g.armed and g.meter==0.,"wave cannot auto-solve " + id)
				var from: Vector2 = g.SCOPE.get_center()
				for n in 100:
					var dx: float = (g.t_freq-g.freq)/.006
					var dy: float = angle_difference(g.phase,g.t_phase)/.02
					_drag(from,from+Vector2(dx,dy))
					g._process(.02)
					if g.armed: break
				_tap(g.LOCK.get_center())
			"trace":
				_check(not g._flow(),"initial pipe layout cannot pass")
				for cell: Vector2i in g.path:
					var rotations := (4-int(g.tiles[g._idx(cell)].rot))%4
					for i in rotations: _tap(g._cell_center(cell))
				_tap(g.VERIFY.get_center())
				g._process(.85)
		_check(g.done,"actual touchscreen input completes "+id)
		_resolve(layer)
		_check(not layer.is_open(),"touch completion returns control "+id)
		if layer.is_open(): layer.close_task()
	layer.open_task("core")
	await process_frame
	_tap(Vector2(1230,752))
	_check(not layer.is_open(),"touch can cancel task")

class SampleDeck extends Node3D:
	var _visits := {}
	var rooms := {}
	var stations := {"derya":{"cell":Vector2i(9,0),"pos":Vector3(126,0,0)}}
	func _init() -> void:
		for x in range(-6,10):
			for y in range(-3,4):
				rooms[Vector2i(x,y)] = [x,y,"KABUL" if x==9 else "BÖLME"]
	func at(p: Vector3) -> Vector2i:
		return Vector2i(roundi(p.x/14.),roundi(p.z/14.))
	func connected(a: Vector2i,b: Vector2i) -> bool:
		return rooms.has(a) and rooms.has(b)
	func targets() -> Array: return ["derya"]
	func goal() -> String: return "Kabul salonunda Derya ile konuş"
	func hint() -> String: return "Havalandırma kesildi. Yeşil işaretler yaşam desteği ünitesine çıkıyor."
	func has(_id: String) -> bool: return false

class SampleStory extends RefCounted:
	func targets() -> Array: return ["derya"]
	func goal() -> String: return "Kabul salonunda Derya ile konuş"
	func hint() -> String: return "Havalandırma kesildi. Yeşil işaretler yaşam desteği ünitesine çıkıyor."
	func has(_id: String) -> bool: return false

func _hud_controls(capture:=false) -> void:
	var player := Walker.new()
	root.add_child(player)
	var deck := SampleDeck.new()
	var story := SampleStory.new()
	root.add_child(deck)
	for touch: bool in [false,true]:
		var hud := HUD.new()
		deck.add_child(hud)
		hud.setup(touch)
		player.inventory_changed.connect(hud.inventory)
		hud.stage_label.text = "01   /   SIĞINAK 09    +    KIYI"
		hud.task.text = story.goal()
		hud.room_label.text = "KABUL"
		hud.readout(0.,70.,60.,false,false,0.,0.,.2,0.,0.)
		hud.prompt.text = "ETKİLEŞ    /    Derya" if touch else "[ E ]    Derya ile konuş"
		player.reset_inventory()
		if touch:
			for key: String in hud.PAD:
				var button: Rect2 = hud.PAD[key]
				_check(Rect2(0,0,1440,810).encloses(button),key+" fits the touchscreen")
				for other: String in hud.PAD:
					if key<other: _check(not button.intersects(hud.PAD[other]),key+" and "+other+" do not overlap")
		for index in 4:
			player.select_slot(index)
			_check(player.held_mesh.visible and player._models.filter(func(m): return m.visible).size()==1,"one equipped tool")
			_check(hud._slot_ui[index]["border"].color==hud.MINT,"inventory signal updates selected slot")
			if capture: await _shot(("touch" if touch else "desk")+str(index))
		for x in range(-5,5): deck._visits[Vector2i(x,0)] = true
		hud.stage = 3
		hud.chart(story,deck,Vector3.ZERO,.8)
		await process_frame
		_check(hud._known_cells(deck,story,Vector3.ZERO).has(Vector2i(-5,0)),"shelter discoveries survive district changes")
		_check(not hud._known_cells(deck,story,Vector3.ZERO).has(Vector2i(9,0)),"objective marker does not reveal unvisited map")
		if capture: await _shot("map")
		hud.close()
		hud.stage = 5
		deck._visits.clear()
		_check(not hud._known_cells(deck,story,Vector3.ZERO).has(Vector2i(-5,0)),"cleared visits hide previous district")
		hud.dialogue("DERYA    /    ACİL TIP","Kaskını çıkarma.","Bu odanın ışıkları hâlâ yanıyor. Süremiz az.\n\nKardeşim Ali’yi Sarnıç’a götürdüler. Koğuşta mavi bir bileklik bıraktı. Bulursan ona götürür müsün?",{"Söz veriyorum.":"promise","Önce havayı düzeltelim.":"decline"})
		if capture: await _shot("dialogue")
		if not touch: _check(root.gui_get_focus_owner()!=null,"desktop dialogue has focus")
		hud.queue_free()
		await process_frame
	player.queue_free()
	deck.queue_free()
	await process_frame
	hud_finished = true

func _screens(layer: Tasks) -> void:
	await _hud_controls(true)
	for id: String in EXPECT:
		layer.open_task(id)
		await _shot(id)
		layer.close_task()

func _shot(id: String) -> void:
	for i in 3: await RenderingServer.frame_post_draw
	var path := OS.get_environment("TEMP").path_join("Echo21-UI-"+id+".png")
	_check(root.get_texture().get_image().save_png(path)==OK,"saved "+path)
